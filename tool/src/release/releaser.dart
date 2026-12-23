/// The release itself: every check and step of releasing one app, in order,
/// or with `--dry-run` everything that only reads.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'app_release.dart';
import 'forgejo.dart';
import 'images.dart';
import 'instance_kit.dart';
import 'log.dart';
import 'notes.dart';
import 'relevance.dart';
import 'tags.dart';
import 'version.dart';
import 'web_build.dart';
import 'whats_new.dart';

/// Why a release stopped, as the tool says it.
final class const ReleaseFailure(final String message) implements Exception {
  @override
  String toString() => message;
}

/// Releases [app] from the repository at [root]: works out the next version
/// from the commits touching it since its last release ([chosen] instead, if
/// given), writes it into the app's pubspec in a signed commit with a signed
/// tag, builds the APK (from a checkout of the tag, signed with the app's key)
/// and the snap, checks both, signs their checksums, pushes, and publishes on
/// code.halkyon.app, in the F-Droid repository and, once a channel is set, in
/// the Snap Store. Run on a developer's laptop, never in CI: the app's key
/// never leaves it. Nothing is pushed or published before both builds passed
/// their checks; a run that stopped after its release commit and tag carries
/// on with them when started again. With [dryRun] it does everything that
/// only reads, says what it would refuse, and lists the steps it would take
/// and the notes it would publish, changing nothing and asking for no secret.
final class Releaser({
  required final AppRelease app,
  required final Directory root,
  final Bump? chosen,
  final bool dryRun = false,
}) {
  /// What the dry run would have refused, said at its end.
  final _refused = <String>[];

  /// The environment of the build tools: a JDK first on the PATH.
  final _environment = Map.of(Platform.environment);

  /// Where Docker's daemon is, as its current context named it
  /// ([_tools]); the images are built and pushed with a configuration of
  /// their own, which knows no context.
  String? _dockerHost;

  /// Runs the release, or the dry run.
  Future<void> run() async {
    if (app.problems() case final problems when problems.isNotEmpty) {
      throw ReleaseFailure(problems.join('\n  '));
    }

    _step('Checking the repository');
    // But for texts of what's new not committed yet: a run stopped while
    // they were edited leaves them for the next (checked below).
    if (const LineSplitter()
        .convert(await _git(['status', '--porcelain']))
        .any(
          (line) =>
              line.trim().isNotEmpty &&
              !line.startsWith('?? ${app.whatsNewDirectory}/'),
        )) {
      _refuse('The working tree has changes.');
    }
    final branch = await _gitOrNull([
      'symbolic-ref',
      '--quiet',
      '--short',
      'HEAD',
    ]);
    if (branch != 'main') {
      _refuse('Not on main.');
    }
    if (dryRun) {
      _note('origin/main as last fetched: the dry run fetches nothing.');
    } else {
      await _git(['fetch', '--quiet', 'origin', 'main']);
    }
    final pubspec = File(p.join(root.path, app.pubspec)).readAsStringSync();
    final (current, currentBuild) =
        declaredVersion(pubspec) ??
        (throw ReleaseFailure(
          "${app.pubspec}'s version isn't <major>.<minor>.<patch>+<build>.",
        ));

    final relevant = readRelevantPaths(app, root);
    final resumed = await _gitOrNull([
      'describe',
      '--exact-match',
      '--tags',
      '--match',
      '${app.tagPrefix}[0-9]*',
      'HEAD',
    ]);
    final String tag;
    final Version version;
    final int build;
    final String? previous;
    // What's new in the release, by language.
    final Map<String, String> whatsNew;
    if (resumed != null) {
      final refusal = resumeRefusal(
        app: app,
        resumedTag: resumed,
        declared: current,
        originMainIsAncestor: await _succeeds([
          'merge-base',
          '--is-ancestor',
          'origin/main',
          'HEAD',
        ]),
        aheadOfOriginMain: int.parse(
          await _git(['rev-list', '--count', 'origin/main..HEAD']),
        ),
        chosen: chosen,
      );
      if (refusal != null) {
        throw ReleaseFailure(refusal);
      }
      (tag, version, build) = (resumed, current, currentBuild);
      previous = await _previousTag('$tag^');
      stdout.writeln('  Carrying on with $tag (build $build).');
      // Committed with the tag, unless it came before them.
      whatsNew = {
        for (final language in whatsNewLanguages)
          if (File(p.join(root.path, whatsNewFile(app, version, language)))
              case final file when file.existsSync())
            language: file.readAsStringSync(),
      };
    } else {
      if (await _git(['rev-parse', 'HEAD']) !=
          await _git(['rev-parse', 'origin/main'])) {
        _refuse('main differs from origin/main: pull or push first.');
      }
      previous = await _previousTag('HEAD');
      final String kind;
      if (previous == null) {
        if (chosen != null) {
          _refuse('The first release is the version the pubspec holds.');
        }
        (version, build, kind) = (current, currentBuild, 'the first release');
      } else {
        if (versionOfTag(app, previous) != current) {
          _refuse(
            '${app.pubspec} says $current, but the last release is '
            '$previous.',
          );
        }
        final since = await _commits('$previous..HEAD');
        final counting = _counting(since, relevant);
        if (dryRun) {
          _explain(since, relevant, previous);
        }
        final bump = chosen ?? bumpFor(current, counting);
        if (bump == null) {
          stdout.writeln(
            'Nothing to release: no feat, fix or perf commit touching '
            '${app.name} since $previous.',
          );
          return;
        }
        (version, build, kind) = (
          current.bumped(bump),
          currentBuild + 1,
          'a ${bump.name} release',
        );
      }
      tag = tagOf(app, version);
      if (await _succeeds([
        'rev-parse',
        '--quiet',
        '--verify',
        'refs/tags/$tag',
      ])) {
        _refuse('The tag $tag exists already.');
      }
      stdout.writeln(
        '  Release $tag (build $build), $kind'
        '${previous == null ? '' : ', since $previous'}.',
      );
      if (!dryRun) {
        if (previous != null) {
          for (final commit in _counting(
            await _commits('$previous..HEAD'),
            relevant,
          )) {
            if (RegExp(r'^[a-z]+(\([^)]*\))?!?:').hasMatch(commit.subject) &&
                !commit.subject.startsWith('chore(release):')) {
              stdout.writeln('    ${commit.subject}');
            }
          }
        }
        stdout.write('Go on? [y/N] ');
        if (!{'y', 'Y'}.contains(stdin.readLineSync()?.trim())) {
          throw const ReleaseFailure('Stopped; nothing changed.');
        }
      }
      whatsNew = await _whatsNew(
        version,
        previous == null
            ? const []
            : _counting(
                await _commits('$previous..HEAD'),
                relevant,
              ).reversed.toList(),
        first: previous == null,
      );
    }

    await _checkFlutter();

    _step('Checking the tools');
    final tools = await _tools();
    final certificate = _pin(app.android.certificateFile).toLowerCase();
    final keystore = _keystore();
    if (!File(keystore).existsSync()) {
      _refuse('No keystore at $keystore (${app.android.keystoreVariable}).');
    }
    final keyAlias =
        Platform.environment[app.android.aliasVariable] ??
        app.android.defaultAlias;
    final fdroidFingerprint = switch (app.fdroid) {
      final fdroid? => _pin(fdroid.indexCertificateFile).toUpperCase(),
      null => null,
    };
    final checked = (await _git([
      'log',
      '-1',
      '--format=%H',
      '--invert-grep',
      '--grep=^chore(release):',
      'origin/main',
    ])).trim();
    final out = p.join('build', 'release', tag);
    final apk = app.apkFile(version);
    final snapFile = app.snapFile(version);
    final webArchive = app.web == null ? null : app.webArchiveFile(version);
    final kitFile = instanceKitFile(version);
    final extension = await _extensionFile(resumed ?? 'HEAD');

    if (dryRun) {
      // The kit as the tag would hold it: the commit tagged, HEAD unless a
      // tag is resumed.
      final hasKit = (await _kitMembers(resumed ?? 'HEAD')).isNotEmpty;
      _dryRunSteps(
        tag: tag,
        version: version,
        build: build,
        previous: previous,
        resumed: resumed != null,
        keystore: keystore,
        keyAlias: keyAlias,
        checked: checked,
        out: out,
        apk: apk,
        snapFile: snapFile,
        webArchive: webArchive,
        instanceKit: hasKit ? kitFile : null,
        extension: extension,
      );
      final commits = previous == null
          ? const <Commit>[]
          : _counting(await _commits('$previous..HEAD'), relevant);
      _step("What's new it would show");
      for (final language in whatsNewLanguages) {
        final name = whatsNewFile(app, version, language);
        final kept = File(p.join(root.path, name)).existsSync();
        stdout
          ..writeln()
          ..writeln('  $name${kept ? '' : ' (drafted, to be edited)'}')
          ..writeln(
            (whatsNew[language] ?? '')
                .trimRight()
                .split('\n')
                .map((line) => '    $line')
                .join('\n'),
          );
      }
      stdout
        ..writeln()
        ..writeln('▸ The notes it would publish')
        ..writeln()
        ..writeln(
          releaseNotes(
            app: app,
            version: version,
            previousTag: previous,
            commits: commits.reversed.toList(),
            certificate: certificate,
            fdroidFingerprint: fdroidFingerprint,
            signer: "<the tag's signer>",
            whatsNew: whatsNew['en'],
            instanceKit: hasKit ? kitFile : null,
            extension: extension,
          ),
        )
        ..writeln();
      if (_refused.isEmpty) {
        stdout.writeln('✓ Nothing in the way: a release would go ahead.');
      } else {
        stdout.writeln('✗ A release would refuse:');
        for (final refusal in _refused) {
          stdout.writeln('  - $refusal');
        }
      }
      return;
    }

    _step('Asking for the secrets');
    var password = _secret(
      'Password of $keystore: ',
      variable: '${app.android.keystoreVariable}_PASSWORD',
    );
    final keyCertificate = await _keyCertificate(
      tools.keytool,
      keystore,
      keyAlias,
      password,
    );
    if (keyCertificate == null) {
      throw ReleaseFailure('Wrong password, or no key $keyAlias in $keystore.');
    }
    if (keyCertificate != certificate) {
      throw ReleaseFailure(
        "The key $keyAlias in $keystore isn't the one in "
        '${app.android.certificateFile}.',
      );
    }
    final fdroidEnvironment = <String, String>{};
    if (app.fdroid case final fdroid?) {
      fdroidEnvironment['HALKYON_FDROID_KEYSTORE_PASSWORD'] = _secret(
        "Password of the F-Droid repository's key: ",
        variable: 'HALKYON_FDROID_KEYSTORE_PASSWORD',
      );
      await _run(fdroid.script, ['--check'], environment: fdroidEnvironment);
    }
    final scopes = forgejoTokenScopes(app).join(', ');
    final forgejo = _Forgejo(
      app.forgejo,
      app.repository,
      _secret(
        'Forgejo token for ${app.forgejo} ($scopes): ',
        variable: 'HALKYON_FORGEJO_TOKEN',
      ),
      scopes,
    );
    try {
      await forgejo.checkAccess();
      if (imagesToPush(app).isNotEmpty) {
        // The registry's login takes the account's name: asked now, not
        // after the builds.
        await forgejo.user();
      }
      if (await forgejo.hasRelease(tag)) {
        throw ReleaseFailure(
          'A release of $tag exists already on ${app.forgejo}. If only '
          'publishing it in the F-Droid repository failed: '
          '${app.fdroid?.script} $out/$apk',
        );
      }
      // CI checked the newest commit with code in it: release commits change
      // only the version.
      final ci = await forgejo.ciState(checked);
      if (ci != 'success') {
        throw ReleaseFailure(
          "CI isn't green on ${checked.substring(0, 7)} ($ci).",
        );
      }

      if (resumed == null) {
        final texts = [
          for (final language in whatsNewLanguages)
            whatsNewFile(app, version, language),
        ];
        final textsChanged = (await _git([
          'status',
          '--porcelain',
          '--',
          ...texts,
        ])).trim().isNotEmpty;
        if (previous != null || textsChanged) {
          if (previous != null) {
            _step('Writing $version+$build into the pubspec');
            File(p.join(root.path, app.pubspec)).writeAsStringSync(
              pubspec.replaceFirst(
                RegExp(r'^version: .*$', multiLine: true),
                'version: $version+$build',
              ),
            );
          }
          await _git(['add', '--', ...texts]);
          await _git([
            'commit',
            '--quiet',
            '-S',
            '-m',
            'chore(release): $tag',
            '-m',
            'Build $build.',
            '--',
            app.pubspec,
            ...texts,
          ]);
        }
        await _git(['tag', '-s', tag, '-m', '${app.name} $version']);
      }
      final signer = await _tagSigner(tag);

      final source = p.join(out, 'source');
      final outDirectory = Directory(p.join(root.path, out));
      if (outDirectory.existsSync()) {
        outDirectory.deleteSync(recursive: true);
      }
      await _git(['worktree', 'prune']);
      outDirectory.createSync(recursive: true);

      // The APK is built from a checkout of the tag, so nothing in the
      // working tree (build caches, files git ignores) can get into it.
      _step('Building the APK from $tag');
      String? webBuild;
      var imageDigests = const <String, String>{};
      String? instanceKit;
      await _git(['worktree', 'add', '--quiet', '--detach', source, tag]);
      try {
        final package = p.join(root.path, source, app.flutterPackage);
        await _run('flutter', [
          'pub',
          'get',
          '--enforce-lockfile',
        ], workingDirectory: package);
        await _run(
          'flutter',
          [
            'build',
            'apk',
            '--release',
            // 64-bit alone: the apps' Go core is built for arm64 and x86-64
            // alone (ADR 0071, A33), as libc's copy holds no other (A5).
            '--target-platform=android-arm64,android-x64',
            ...app.dartDefines,
          ],
          workingDirectory: package,
          environment: {
            'HALKYON_ANDROID_KEYSTORE': keystore,
            'HALKYON_ANDROID_KEY_ALIAS': keyAlias,
            'HALKYON_ANDROID_KEYSTORE_PASSWORD': password,
          },
        );
        // The Gradle daemon would otherwise live on with the password in its
        // environment.
        await Process.run(
          './gradlew',
          ['--stop'],
          workingDirectory: p.join(package, 'android'),
          environment: _environment,
        );
        File(p.join(package, 'build/app/outputs/flutter-apk/app-release.apk'))
            .copySync(p.join(root.path, out, apk));
        if (webArchive != null) {
          _step('Building the web app from $tag');
          webBuild = await _buildWeb(
            p.join(root.path, source),
            package,
            p.join(root.path, out, webArchive),
          );
        }
        if (imagesToPush(app).isNotEmpty) {
          _step('Building and pushing the server images from $tag');
          imageDigests = await _pushImages(
            p.join(root.path, source),
            version,
            forgejo,
          );
        }
        // The kit (ADR 0057, D2a), from the same checkout; a tag from before
        // it has none, and its release goes on without.
        final kitMembers = await _kitMembers(tag);
        if (kitMembers.isEmpty) {
          _step('No $instanceKitDirectory/ in $tag: no kit to pack');
        } else {
          _step('Packing the kit from $tag');
          await packInstanceKit(
            checkout: p.join(root.path, source),
            members: kitMembers,
            mtime: int.parse(await _git(['log', '-1', '--format=%ct', tag])),
            archive: p.join(root.path, out, kitFile),
          );
          instanceKit = kitFile;
        }
        // The extension, from the same checkout, its packages got with the
        // app's; a tag from before it has none.
        if ((app.editorExtension, extension) case (
          final editors?,
          final file?,
        )) {
          _step("Packing the editors' extension from $tag");
          final checkout = p.join(root.path, source);
          await _run('dart', ['run', editors.tool], workingDirectory: checkout);
          Directory(p.join(checkout, editors.builtIn))
              .listSync()
              .whereType<File>()
              .singleWhere((built) => built.path.endsWith('.vsix'))
              .copySync(p.join(root.path, out, file));
        }
      } finally {
        await _gitOrNull(['worktree', 'remove', '--force', source]);
      }
      // Dropped, so nothing later can pass it on.
      password = '';

      _step('Checking the APK');
      await _checkApk(tools, p.join(out, apk), certificate, version, build);

      if (app.snap case final snap?) {
        // The snap builds the repository's committed HEAD, which is the tag.
        // Its app part is cleaned so that it is built anew from this commit;
        // the Flutter part stays.
        _step('Building the snap from $tag (in LXD)');
        final project = await _snapProject(snap, tag);
        await _run('snapcraft', [
          'clean',
          snap.part,
        ], workingDirectory: project);
        // Packed without --output, into the project, and moved from there:
        // snapcraft builds in LXD with the project mounted elsewhere and
        // refuses any --output naming a folder of this machine, the root's
        // own build/ (found releasing Learn 0.23.0) as a clone's (Todo 0.1.0,
        // both 3 Nov 2026).
        await _run('snapcraft', ['pack'], workingDirectory: project);
        File(p.join(project, snapFile))
          ..copySync(p.join(root.path, out, snapFile))
          ..deleteSync();
        await _checkSnap(p.join(out, snapFile), version);
      }

      _step('Signing the checksums');
      if (imageDigests.isNotEmpty) {
        File(p.join(root.path, out, imagesListFile))
            .writeAsStringSync(imagesList(imageDigests));
      }
      final files = [
        apk,
        if (app.snap != null) snapFile,
        ?webArchive,
        if (imageDigests.isNotEmpty) imagesListFile,
        ?instanceKit,
        ?extension,
      ];
      final sums = StringBuffer();
      for (final file in files) {
        final digest = await sha256
            .bind(File(p.join(root.path, out, file)).openRead())
            .first;
        sums.writeln('$digest  $file');
      }
      File(p.join(root.path, out, 'SHA256SUMS')).writeAsStringSync('$sums');
      await _run('gpg', [
        '--local-user',
        signer,
        '--armor',
        '--detach-sign',
        '--output',
        p.join(out, 'SHA256SUMS.asc'),
        p.join(out, 'SHA256SUMS'),
      ]);

      _step('Pushing $tag');
      // The release commit goes through the pre-push check like any other;
      // the tag, on the same commit, then needs none.
      if (!await _succeeds([
        'merge-base',
        '--is-ancestor',
        'HEAD',
        'origin/main',
      ])) {
        await _run('git', ['push', 'origin', 'main']);
      }
      await _run('git', ['push', '--no-verify', 'origin', tag]);

      _step('Publishing the release on ${app.forgejo}');
      final commits = previous == null
          ? const <Commit>[]
          : _counting(await _commits('$previous..$tag'), relevant);
      final release = await forgejo.createRelease(
        tag: tag,
        name: '${app.name} $version',
        body: releaseNotes(
          app: app,
          version: version,
          previousTag: previous,
          commits: commits.reversed.toList(),
          certificate: certificate,
          fdroidFingerprint: fdroidFingerprint,
          signer: signer,
          whatsNew: whatsNew['en'],
          webBuild: webBuild,
          images: [
            for (final MapEntry(key: reference, value: digest)
                in imageDigests.entries)
              '$reference@$digest',
          ],
          instanceKit: instanceKit,
          extension: extension,
        ),
      );
      for (final file in [...files, 'SHA256SUMS', 'SHA256SUMS.asc']) {
        await forgejo.upload(release, p.join(root.path, out, file), file);
      }
      stdout.writeln('  ${app.forgejo}/${app.repository}/releases/tag/$tag');
    } finally {
      forgejo.close();
    }

    if (app.fdroid case final fdroid?) {
      _step('Publishing the APK in the F-Droid repository');
      // What's new as F-Droid's changelog of the build, in each language;
      // the script copies it into the repository's metadata.
      final metadata = p.join(root.path, out, 'fdroid-metadata');
      for (final MapEntry(key: language, value: text) in whatsNew.entries) {
        File(p.join(metadata, fdroidChangelogFile(app, build, language)))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync('${whatsNewList(text)}\n');
      }
      await _run(
        fdroid.script,
        [p.join(out, apk)],
        environment: {
          ...fdroidEnvironment,
          'HALKYON_FDROID_METADATA': metadata,
        },
      );
    }

    // Last, as the Store may hold a revision for review; the releases above
    // stand either way.
    if (app.snap?.storeChannel case final storeChannel?
        when storeChannel.isNotEmpty) {
      _step("Uploading the snap to the Snap Store's $storeChannel channel");
      final upload = await Process.start(
        'snapcraft',
        ['upload', '--release=$storeChannel', p.join(out, snapFile)],
        mode: ProcessStartMode.inheritStdio,
        workingDirectory: root.path,
      );
      if (await upload.exitCode != 0) {
        throw ReleaseFailure(
          'The upload failed; once fixed: snapcraft upload '
          '--release=$storeChannel ${p.join(out, snapFile)}',
        );
      }
    }

    stdout.writeln('✓ Released $tag.');
  }

  /// The newest of the app's tags reachable from [from], its history's
  /// included; null before its first release.
  Future<String?> _previousTag(String from) => _gitOrNull([
    'describe',
    '--tags',
    '--abbrev=0',
    for (final pattern in tagPatterns(app)) ...['--match', pattern],
    from,
  ]);

  /// The commits in [range], newest first, with the files each changed.
  Future<List<Commit>> _commits(String range) async => parseLog(
    await _git(['log', '--format=$logFormat', '--name-only', range]),
  );

  /// Those of [commits] touching [relevant]: the ones deciding the version.
  List<Commit> _counting(List<Commit> commits, List<String> relevant) => [
    for (final commit in commits)
      if (touchedPaths(commit.files, relevant).isNotEmpty) commit,
  ];

  /// Says which commits since [previous] count for the version, and why.
  void _explain(List<Commit> since, List<String> relevant, String previous) {
    _step('The commits since $previous');
    stdout.writeln('  Counting: what touches ${relevant.join(', ')}.');
    var others = 0;
    for (final commit in since) {
      final touched = touchedPaths(commit.files, relevant);
      if (touched.isEmpty) {
        others++;
        continue;
      }
      final short = commit.hash.substring(0, 7);
      final breaking = isBreaking(commit) ? ' (breaking)' : '';
      stdout.writeln(
        '  $short ${commit.subject}$breaking\n'
        '          touches ${touched.join(', ')}',
      );
    }
    stdout.writeln(
      '  $others other commit${others == 1 ? '' : 's'} since $previous '
      "(merges, other apps', the repository's own) don't count.",
    );
  }

  /// Lists the steps a release would take from here, in the dry run.
  void _dryRunSteps({
    required String tag,
    required Version version,
    required int build,
    required String? previous,
    required bool resumed,
    required String keystore,
    required String keyAlias,
    required String checked,
    required String out,
    required String apk,
    required String snapFile,
    required String? webArchive,
    required String? instanceKit,
    required String? extension,
  }) {
    final images = imagesToPush(app);
    final snap = app.snap;
    final channel = snap?.storeChannel;
    _step('From here on a release would');
    void would(String step) => stdout.writeln('  - $step');
    would(
      'ask for the password of $keystore and check that its key $keyAlias '
      'is the one ${app.android.certificateFile} pins',
    );
    if (app.fdroid case final fdroid?) {
      would(
        "ask for the F-Droid repository key's password and run "
        '${fdroid.script} --check',
      );
    }
    would(
      'ask for a Forgejo token (${forgejoTokenScopes(app).join(', ')}) and '
      'check that ${app.forgejo} takes it for ${app.repository}'
      "${images.isEmpty ? '' : ' and says whose it is'}, that no release of "
      '$tag exists there, and that CI is green on ${checked.substring(0, 7)}',
    );
    if (!resumed) {
      would(
        "${previous == null ? 'commit' : 'write $version+$build into '
                  '${app.pubspec} and commit it with'} what's new in "
        '$version (${app.whatsNewDirectory}/$version.*.txt, drafted where '
        'missing and edited first), signed: chore(release): $tag',
      );
    }
    if (!resumed) {
      would(
        'tag $tag, signed ("${app.name} $version"), by a key in '
        'instance/allowed-signers',
      );
    }
    would(
      'build the APK from a checkout of $tag '
      '(${app.dartDefines.join(' ')}) and check that it is '
      "signed by the app's key alone, is ${app.applicationId} $version "
      "build $build, isn't debuggable and names ${app.serverUrl}",
    );
    if (app.web case final web?) {
      would(
        'build the web app from the same checkout of $tag (sodium.js, SQLite and the '
        'workers beside it, ${app.dartDefines.join(' ')}), list '
        'its files in build.sha256 and pack it as $webArchive, for '
        '${web.origin}',
      );
    }
    if (snap != null) {
      would(
        'clean the snap part ${snap.part}, pack the snap from '
        '${snap.directory}/ (copied over snap/ in a clone at $tag, '
        "${snap.projectPath('~')}) and check that it is version $version",
      );
    }
    for (final image in images) {
      would(
        'build ${image.dockerfile} from the same checkout of $tag for '
        'linux/amd64 and push it as '
        '${imageReference(app, image, version)}, logged in with the token '
        'in a Docker configuration of its own, removed after',
      );
    }
    if (images.isNotEmpty) {
      would('list the images by digest in $out/$imagesListFile');
    }
    would(
      instanceKit == null
          ? 'pack no kit: $tag would hold no $instanceKitDirectory/'
          : 'pack $instanceKitDirectory/ from the same checkout of $tag, but '
                'for $sharedImagesDirectory/, as $out/$instanceKit '
                "($instanceKitTop/, at the commit's time, owned by 0:0)",
    );
    if (extension != null) {
      would(
        "pack the editors' extension from the same checkout as "
        '$out/$extension',
      );
    }
    would("sign $out/SHA256SUMS with the tag's signer");
    would('push main and $tag');
    would(
      'publish the release on ${app.forgejo}/${app.repository} with $apk, '
      '${snap == null ? '' : '$snapFile, '}'
      '${webArchive == null ? '' : '$webArchive, '}'
      '${images.isEmpty ? '' : '$imagesListFile, '}'
      '${instanceKit == null ? '' : '$instanceKit, '}'
      '${extension == null ? '' : '$extension, '}SHA256SUMS and '
      'SHA256SUMS.asc',
    );
    if (app.fdroid case final fdroid?) {
      would('publish $apk in the F-Droid repository (${fdroid.script})');
    }
    if (channel != null && channel.isNotEmpty) {
      would("upload $snapFile to the Snap Store's $channel channel");
    }
  }

  /// What's new in [version], by language, from the app's files: drafted
  /// from [commits] (oldest first) where missing, then opened in the
  /// editor until each is as a release takes it ([whatsNewProblems]); a
  /// file kept from an earlier run, and as a release takes it, as it is.
  /// The dry run reads them, or the drafts, and writes nothing.
  Future<Map<String, String>> _whatsNew(
    Version version,
    List<Commit> commits, {
    required bool first,
  }) async {
    final drafts = draftWhatsNew(
      commits,
      first: first,
      app: app.id,
      apps: {
        for (final entry in Directory(p.join(root.path, 'apps')).listSync())
          if (entry is Directory) p.basename(entry.path),
      },
    );
    final files = {
      for (final language in whatsNewLanguages)
        language: File(p.join(root.path, whatsNewFile(app, version, language))),
    };
    String text(String language) => files[language]!.existsSync()
        ? files[language]!.readAsStringSync()
        : drafts[language]!;
    if (dryRun) {
      return {
        for (final language in whatsNewLanguages) language: text(language),
      };
    }
    final strays = [
      for (final line in const LineSplitter().convert(
        await _git([
          'ls-files',
          '--others',
          '--exclude-standard',
          '--',
          app.whatsNewDirectory,
        ]),
      ))
        if (!files.values.any(
          (file) => p.equals(file.path, p.join(root.path, line.trim())),
        ))
          line.trim(),
    ];
    if (strays.isNotEmpty) {
      throw ReleaseFailure(
        "Texts of what's new not committed that aren't $version's: "
        '${strays.join(', ')}.',
      );
    }
    var drafted = false;
    for (final MapEntry(key: language, value: file) in files.entries) {
      if (!file.existsSync()) {
        file
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(drafts[language]!);
        drafted = true;
      }
    }
    List<String> problems() => [
      for (final MapEntry(key: language, value: file) in files.entries)
        ...whatsNewProblems(
          whatsNewFile(app, version, language),
          file.readAsStringSync(),
        ),
    ];
    if (drafted || problems().isNotEmpty) {
      _step("What's new in $version, to edit");
      while (true) {
        await _edit([for (final file in files.values) file.path]);
        final found = problems();
        if (found.isEmpty) {
          break;
        }
        for (final problem in found) {
          stdout.writeln('  ✗ $problem');
        }
        stdout.write('Edit again? [Y/n] ');
        if ({'n', 'N'}.contains(stdin.readLineSync()?.trim())) {
          throw ReleaseFailure(
            'Stopped; nothing committed. The texts stay in '
            '${app.whatsNewDirectory} for the next run.',
          );
        }
      }
    }
    return {
      for (final MapEntry(key: language, value: file) in files.entries)
        language: file.readAsStringSync(),
    };
  }

  /// Opens [paths] in the developer's editor (`$VISUAL`, else `$EDITOR`,
  /// which may carry arguments, as `code --wait`) until it closes; without
  /// one, waits until they say they edited them.
  Future<void> _edit(List<String> paths) async {
    final editor = [
      Platform.environment['VISUAL'],
      Platform.environment['EDITOR'],
    ].firstWhere((e) => e != null && e.trim().isNotEmpty, orElse: () => null);
    if (editor == null) {
      for (final path in paths) {
        stdout.writeln('  $path');
      }
      stdout.write('Edit them, then press Enter. ');
      stdin.readLineSync();
      return;
    }
    final process = await Process.start(
      'sh',
      ['-c', '$editor "\$@"', 'editor', ...paths],
      mode: ProcessStartMode.inheritStdio,
      workingDirectory: root.path,
    );
    if (await process.exitCode != 0) {
      throw ReleaseFailure(
        'The editor ($editor) failed; the texts stay in '
        '${app.whatsNewDirectory}.',
      );
    }
  }

  /// Fails unless the Flutter here is the one CI pins.
  Future<void> _checkFlutter() async {
    final workflow = File(p.join(root.path, '.github/workflows/ci.yaml'))
        .readAsStringSync();
    final pinned = RegExp(
      r'^\s*FLUTTER_VERSION:\s*(\S+)',
      multiLine: true,
    ).firstMatch(workflow)?.group(1);
    final machine = await _output('flutter', ['--version', '--machine']);
    final running = RegExp(r'"frameworkVersion":\s*"([^"]*)"')
        .firstMatch(machine)
        ?.group(1);
    if (pinned == null || running != pinned) {
      _refuse('Flutter is $running here, CI pins $pinned.');
    }
  }

  /// The tools a release needs, found: the command-line tools, Android's
  /// build tools and a JDK, and with a Store channel a Snap Store login.
  Future<_Tools> _tools() async {
    for (final tool in [
      if (app.snap != null) ...['snapcraft', 'unsquashfs'],
      'gpg',
      'unzip',
    ]) {
      if (_which(tool) == null) {
        _refuse('$tool is missing.');
      }
    }
    final home = Platform.environment['HOME'] ?? '';
    final sdk =
        Platform.environment['ANDROID_HOME'] ??
        Platform.environment['ANDROID_SDK_ROOT'] ??
        p.join(home, 'Android/Sdk');
    final buildTools = Directory(p.join(sdk, 'build-tools'));
    final versions = buildTools.existsSync()
        ? (buildTools.listSync().whereType<Directory>().toList()..sort(
            (a, b) => _compareVersions(p.basename(a.path), p.basename(b.path)),
          ))
        : <Directory>[];
    if (versions.isEmpty) {
      _refuse('No Android build tools in $sdk (ANDROID_HOME).');
    }
    final newest = versions.isEmpty ? '' : versions.last.path;
    // keytool, and the java apksigner runs on, come with a JDK: the one on
    // the PATH, else the one Android Studio brings.
    final java = _which('java') ?? '/snap/android-studio/current/jbr/bin/java';
    final jdk = p.dirname(java);
    if (!File(p.join(jdk, 'java')).existsSync() ||
        !File(p.join(jdk, 'keytool')).existsSync()) {
      _refuse('No JDK found (java, keytool).');
    }
    _environment['PATH'] = '$jdk:${_environment['PATH'] ?? ''}';
    // What the F-Droid repository's script needs, said before any secret
    // is asked for, and by the dry run.
    if (app.fdroid != null) {
      for (final tool in ['fdroid', 'rsync', 'curl', 'jq']) {
        if (_which(tool) == null) {
          _refuse(
            '$tool is missing, which ${app.fdroid!.script} needs'
            '${tool == 'fdroid' ? ' (pipx install fdroidserver==2.4.5)' : ''}.',
          );
        }
      }
    }
    // The images are built and pushed with Docker (ADR 0057, D1); its
    // daemon reached as the current context says, as the release later
    // runs it with a configuration of its own.
    if (imagesToPush(app).isNotEmpty) {
      if (_which('docker') == null) {
        _refuse('docker is missing, which builds the server images.');
      } else {
        final host = await Process.run('docker', [
          'context',
          'inspect',
          '--format',
          '{{.Endpoints.docker.Host}}',
        ]);
        final endpoint = '${host.stdout}'.trim();
        final info = await Process.run('docker', [
          'info',
          '--format',
          '{{.ServerVersion}}',
        ]);
        if (host.exitCode != 0 || endpoint.isEmpty || info.exitCode != 0) {
          _refuse(
            "Docker's daemon isn't running (Docker Desktop: start it), which "
            'builds the server images.',
          );
        } else {
          _dockerHost = endpoint;
        }
      }
    }
    // Asked only where snapcraft is there: without, the release was
    // refused above, and the dry run goes on to say what else it would.
    if (app.snap?.storeChannel case final channel?
        when channel.isNotEmpty && _which('snapcraft') != null) {
      final whoami = await Process.run('snapcraft', ['whoami']);
      if (!RegExp(
        r'^username:\s*\S',
        multiLine: true,
      ).hasMatch('${whoami.stdout}')) {
        _refuse('Not logged in to the Snap Store: snapcraft login');
      } else {
        final names = await Process.run('snapcraft', ['names']);
        final name = app.snap!.name;
        if (names.exitCode != 0) {
          _refuse(
            "The Snap Store doesn't list the names registered: "
            "${'${names.stderr}'.trim()}",
          );
        } else if (!registeredSnapNames('${names.stdout}').contains(name)) {
          _refuse(
            'The Snap Store account has no snap named $name: '
            'snapcraft register $name',
          );
        }
      }
    }
    return (
      apksigner: p.join(newest, 'apksigner'),
      aapt2: p.join(newest, 'aapt2'),
      keytool: p.join(jdk, 'keytool'),
    );
  }

  /// The keystore holding the app's key, as the environment or the default
  /// names it.
  String _keystore() {
    final keystore =
        Platform.environment[app.android.keystoreVariable] ??
        p.join(Platform.environment['HOME'] ?? '', app.android.defaultKeystore);
    return File(keystore).existsSync() ? _resolve(keystore) : keystore;
  }

  /// The SHA-256 [file] pins, as hex digits without separators.
  String _pin(String file) {
    final pinFile = File(p.join(root.path, file));
    if (!pinFile.existsSync()) {
      throw ReleaseFailure('$file is missing.');
    }
    final hex = pinFile
        .readAsLinesSync()
        .where((line) => !line.startsWith('#'))
        .join()
        .replaceAll(RegExp(r'[\s:]'), '');
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hex)) {
      throw ReleaseFailure('$file holds no SHA-256.');
    }
    return hex;
  }

  /// The SHA-256 of [alias]'s certificate in [keystore], or null when the
  /// password is wrong or the key isn't there. The password reaches keytool
  /// through its environment, never its command line.
  Future<String?> _keyCertificate(
    String keytool,
    String keystore,
    String alias,
    String password,
  ) async {
    final result = await Process.run(
      keytool,
      [
        '-list',
        '-v',
        '-keystore',
        keystore,
        '-alias',
        alias,
        '-storepass:env',
        'HALKYON_ANDROID_KEYSTORE_PASSWORD',
      ],
      environment: {
        ..._environment,
        'HALKYON_ANDROID_KEYSTORE_PASSWORD': password,
      },
      includeParentEnvironment: false,
    );
    final match = RegExp(r'SHA256:\s*([0-9A-Fa-f:]+)')
        .firstMatch('${result.stdout}');
    return match?.group(1)?.replaceAll(':', '').toLowerCase();
  }

  /// The primary key fingerprint that signed [tag], which must be one of
  /// instance/allowed-signers (the keys deploys accept), as GnuPG's VALIDSIG
  /// line ends with it.
  Future<String> _tagSigner(String tag) async {
    final result = await Process.run('git', [
      'verify-tag',
      '--raw',
      tag,
    ], workingDirectory: root.path);
    final validsig = RegExp(
      r'^\[GNUPG:\] VALIDSIG .* (\S+)$',
      multiLine: true,
    ).firstMatch('${result.stderr}${result.stdout}');
    final signer = validsig?.group(1);
    final allowed = File(p.join(root.path, 'instance/allowed-signers'))
        .readAsLinesSync()
        .map((line) => line.trim());
    if (signer == null || !allowed.contains(signer)) {
      throw ReleaseFailure(
        "$tag isn't signed by a key in instance/allowed-signers.",
      );
    }
    return signer;
  }

  /// Fails unless the APK at [path] is signed by the app's key alone, is the
  /// app at [version] and [build], isn't debuggable and names the instance.
  Future<void> _checkApk(
    _Tools tools,
    String path,
    String certificate,
    Version version,
    int build,
  ) async {
    final verified = await _output(tools.apksigner, [
      'verify',
      '--print-certs',
      path,
    ]);
    final signers = [
      for (final match in RegExp(
        r'^Signer #\d+ certificate SHA-256 digest: (\S+)$',
        multiLine: true,
      ).allMatches(verified))
        match.group(1)!.toLowerCase(),
    ];
    if (signers.length != 1 || signers.single != certificate) {
      throw ReleaseFailure(
        "The APK isn't signed by the app's key alone, but by: "
        '${signers.join(' ')}',
      );
    }
    final badging = await _output(tools.aapt2, ['dump', 'badging', path]);
    final package =
        "package: name='${app.applicationId}' versionCode='$build' "
        "versionName='$version'";
    if (!badging.split('\n').any((line) => line.startsWith(package))) {
      throw ReleaseFailure(
        "The APK isn't ${app.applicationId} $version, build $build.",
      );
    }
    if (badging
        .split('\n')
        .any((line) => line.startsWith('application-debuggable'))) {
      throw const ReleaseFailure('The APK is debuggable.');
    }
    final library = await Process.run(
      'unzip',
      ['-p', path, 'lib/arm64-v8a/libapp.so'],
      workingDirectory: root.path,
      stdoutEncoding: null,
    );
    final bytes = library.stdout as List<int>;
    if (!latin1.decode(bytes, allowInvalid: true).contains(app.serverUrl)) {
      throw ReleaseFailure("The APK doesn't name ${app.serverUrl}.");
    }
  }

  /// Fails unless snapcraft made the snap at [path], of [version].
  Future<void> _checkSnap(String path, Version version) async {
    if (!File(p.join(root.path, path)).existsSync()) {
      throw ReleaseFailure('snapcraft made no ${p.basename(path)}.');
    }
    final snapYaml = await _output('unsquashfs', [
      '-cat',
      path,
      'meta/snap.yaml',
    ]);
    if (!snapYaml
        .split('\n')
        .any(
          (line) => {"version: '$version'", 'version: $version'}.contains(line),
        )) {
      throw ReleaseFailure("The snap isn't version $version.");
    }
  }

  /// Refuses with [message]: ends the release, or in the dry run says so and
  /// goes on reading.
  void _refuse(String message) {
    if (!dryRun) {
      throw ReleaseFailure(message);
    }
    _refused.add(message);
    stdout.writeln('  ✗ Would refuse: $message');
  }

  void _note(String message) => stdout.writeln('  ($message)');

  void _step(String name) => stdout.writeln('▸ $name');

  /// A secret: from the environment's [variable] where it holds one (as
  /// `tool/with_signing_keys.sh` hands the keystores' passwords over from
  /// Proton Pass), else asked for on the terminal, without echoing it.
  String _secret(String prompt, {required String variable}) {
    // Never handed on: what the release runs (Gradle, snapcraft, the web
    // build's toolchains) gets a secret only where it is passed explicitly.
    _environment.remove(variable);
    if (Platform.environment[variable] case final secret?
        when secret.isNotEmpty) {
      stdout.writeln('$prompt(from $variable)');
      return secret;
    }
    if (!stdin.hasTerminal) {
      throw const ReleaseFailure('Secrets are asked for on a terminal.');
    }
    stdout.write(prompt);
    stdin.echoMode = false;
    try {
      return stdin.readLineSync() ?? '';
    } finally {
      stdin.echoMode = true;
      stdout.writeln();
    }
  }

  /// Builds [app]'s server images, then the shared ones ([imagesToPush]),
  /// from the checkout at [source] and pushes them as [version] (ADR 0057,
  /// D1, D2a), logged in with [forgejo]'s token in a
  /// Docker configuration of their own, in memory where the system has a
  /// runtime folder and removed after, so the token stays in no file;
  /// returns each image's reference and the digest the registry gave it.
  Future<Map<String, String>> _pushImages(
    String source,
    Version version,
    _Forgejo forgejo,
  ) async {
    final runtime = Platform.environment['XDG_RUNTIME_DIR'];
    final config =
        await (runtime == null || runtime.isEmpty
                ? Directory.systemTemp
                : Directory(runtime))
            .createTemp('halkyon-release-docker-');
    final docker = {'DOCKER_CONFIG': config.path, 'DOCKER_HOST': ?_dockerHost};
    try {
      final registry = Uri.parse(app.forgejo).host;
      final login = await Process.start(
        'docker',
        [
          'login',
          registry,
          '--username',
          await forgejo.user(),
          '--password-stdin',
        ],
        environment: {..._environment, ...docker},
        includeParentEnvironment: false,
      );
      login.stdin.write(forgejo.token);
      await login.stdin.close();
      unawaited(login.stdout.drain<void>());
      final refusal = await login.stderr.transform(utf8.decoder).join();
      if (await login.exitCode != 0) {
        throw ReleaseFailure(
          "$registry's registry refused the token (it needs write:package): "
          '${refusal.trim()}',
        );
      }
      final digests = <String, String>{};
      for (final image in imagesToPush(app)) {
        final reference = imageReference(app, image, version);
        await _run('docker', [
          'build',
          '--platform',
          'linux/amd64',
          '--pull',
          '--file',
          p.join(source, image.dockerfile),
          if (image.target case final target?) ...['--target', target],
          '--tag',
          reference,
          source,
        ], environment: docker);
        await _run('docker', ['push', reference], environment: docker);
        final inspected = await Process.run(
          'docker',
          ['image', 'inspect', '--format', '{{json .RepoDigests}}', reference],
          environment: {..._environment, ...docker},
          includeParentEnvironment: false,
        );
        final repository = imageRepository(app, image);
        final digest = pushedDigest('${inspected.stdout}', repository);
        if (digest == null) {
          throw ReleaseFailure('$reference was pushed, but has no digest.');
        }
        digests[reference] = digest;
        stdout.writeln('  $reference@$digest');
      }
      return digests;
    } finally {
      config.deleteSync(recursive: true);
    }
  }

  /// The file the editors' extension is published as from [commit]; null for
  /// an app without one, and a commit from before it.
  Future<String?> _extensionFile(String commit) async {
    final editors = app.editorExtension;
    if (editors == null) {
      return null;
    }
    final package = await _gitOrNull([
      'show',
      '$commit:${editors.directory}/package.json',
    ]);
    return switch (package == null ? null : jsonDecode(package)) {
      {'version': final String version} => editors.fileFor(version),
      _ => null,
    };
  }

  /// What the kit's archive holds of [commit] ([instanceKitMembers]).
  Future<List<String>> _kitMembers(String commit) async => instanceKitMembers(
    const LineSplitter().convert(
      await _git([
        'ls-tree',
        '-r',
        '--name-only',
        commit,
        '--',
        instanceKitDirectory,
      ]),
    ),
  );

  /// Builds the web app in [checkout], a checkout of the tag, from its
  /// Flutter [package] there (Halkyon's ADR 0046, D7, D8, D18): `sodium.js`,
  /// SQLite's WebAssembly and the workers by the repository's tools, the page
  /// by Flutter, without a CDN or source maps; the workers beside the page,
  /// the Dart sources Flutter copies from `web/` left out; every file listed
  /// in `build.sha256`; packed as [archive]. Returns the build's hash.
  Future<String> _buildWeb(
    String checkout,
    String package,
    String archive,
  ) async {
    for (final tool in ['web_sodium', 'web_sqlite']) {
      await _run('dart', [
        'run',
        'tool/$tool.dart',
      ], workingDirectory: checkout);
    }
    await _run('dart', [
      'run',
      'tool/web_workers.dart',
      for (final worker in app.web!.workers) '--worker=$worker',
    ], workingDirectory: checkout);
    await _run('flutter', [
      'build',
      'web',
      '--release',
      '--wasm',
      '--no-web-resources-cdn',
      '--no-source-maps',
      ...app.dartDefines,
    ], workingDirectory: package);
    final web = Directory(p.join(package, 'build', 'web'));
    // The fonts the app loads once text needs them, or never uses (D20).
    final fonts = File(p.join(web.path, fontManifestFile));
    fonts.writeAsStringSync(
      fontManifestWithout(fonts.readAsStringSync(), app.web!.fontsLeftOut),
    );
    for (final folder in ['web_workers', 'web_sqlite']) {
      for (final file in Directory(
        p.join(checkout, 'build', folder),
      ).listSync().whereType<File>()) {
        file.copySync(p.join(web.path, p.basename(file.path)));
      }
    }
    final files = {
      for (final file in web.listSync(recursive: true).whereType<File>())
        p.relative(file.path, from: web.path): file,
    };
    for (final path in leftOutOfBuild(files.keys.toList())) {
      files.remove(path)!.deleteSync();
    }
    final list = buildList({
      for (final MapEntry(key: path, value: file) in files.entries)
        path: '${await sha256.bind(file.openRead()).first}',
    });
    File(p.join(web.path, buildListFile)).writeAsStringSync(list);
    await _run('tar', [
      '--sort=name',
      '--mtime=@0',
      '--owner=0',
      '--group=0',
      '--numeric-owner',
      '--create',
      '--gzip',
      '--file',
      archive,
      '--directory',
      web.path,
      '.',
    ]);
    return buildHash(list);
  }

  /// What git writes for [arguments], trimmed; fails the release if it fails.
  Future<String> _git(List<String> arguments) async =>
      (await _output('git', arguments)).trim();

  /// The folder [snap] is built in: a clone of the
  /// repository at [tag] (its `.git` a folder of its own, so that snapcraft
  /// can clone it in LXD, which a worktree's link to this one wouldn't let
  /// it), kept from the last release, with nothing in it but the tag's files
  /// and the app's snap folder in place of the root's `snap/`, but for its
  /// `local/`, which the recipes share. The recipe's
  /// parts build the clone's committed HEAD, the tag, as the root's do.
  Future<String> _snapProject(SnapRelease snap, String tag) async {
    final project = snap.projectPath(Platform.environment['HOME'] ?? '');
    if (!Directory(p.join(project, '.git')).existsSync()) {
      await _run('git', [
        'clone',
        '--quiet',
        '--no-checkout',
        root.path,
        project,
      ]);
    }
    await _run('git', [
      'fetch',
      '--quiet',
      '--force',
      root.path,
      'refs/tags/$tag:refs/tags/$tag',
    ], workingDirectory: project);
    await _run('git', [
      'checkout',
      '--quiet',
      '--force',
      '--detach',
      tag,
    ], workingDirectory: project);
    await _run('git', ['clean', '-dffxq'], workingDirectory: project);
    // Whatever the tag's snap/ holds but local/, the scripts every recipe
    // shares, goes (Learn's recipe and desktop file, at tags before ADR 0045's
    // step 3, would end up in the app's snap).
    for (final entity in Directory(p.join(project, 'snap')).listSync()) {
      if (p.basename(entity.path) != 'local') {
        entity.deleteSync(recursive: true);
      }
    }
    final recipe = Directory(p.join(project, snap.directory));
    for (final entity in recipe.listSync(recursive: true)) {
      if (entity is File) {
        final target = File(
          p.join(project, 'snap', p.relative(entity.path, from: recipe.path)),
        );
        target.parent.createSync(recursive: true);
        entity.copySync(target.path);
      }
    }
    return project;
  }

  /// What git writes for [arguments], trimmed, or null if it fails.
  Future<String?> _gitOrNull(List<String> arguments) async {
    final result = await Process.run(
      'git',
      arguments,
      workingDirectory: root.path,
    );
    final output = '${result.stdout}'.trim();
    return result.exitCode == 0 && output.isNotEmpty ? output : null;
  }

  /// Whether git succeeds with [arguments].
  Future<bool> _succeeds(List<String> arguments) async =>
      (await Process.run(
        'git',
        arguments,
        workingDirectory: root.path,
      )).exitCode ==
      0;

  /// What [executable] writes for [arguments]; fails the release if it fails.
  Future<String> _output(String executable, List<String> arguments) async {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: root.path,
      environment: _environment,
      includeParentEnvironment: false,
    );
    if (result.exitCode != 0) {
      throw ReleaseFailure(
        '$executable ${arguments.first} failed:\n${result.stderr}',
      );
    }
    return '${result.stdout}';
  }

  /// Runs [executable], its output shown as it comes, [environment] added to
  /// the build tools'; fails the release if it fails.
  Future<void> _run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String> environment = const {},
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory ?? root.path,
      environment: {..._environment, ...environment},
      includeParentEnvironment: false,
      mode: ProcessStartMode.inheritStdio,
    );
    if (await process.exitCode != 0) {
      throw ReleaseFailure('$executable ${arguments.first} failed.');
    }
  }

  /// [executable]'s path on the PATH, or null.
  String? _which(String executable) {
    for (final directory in (Platform.environment['PATH'] ?? '').split(':')) {
      final candidate = File(p.join(directory, executable));
      if (directory.isNotEmpty && candidate.existsSync()) {
        return candidate.path;
      }
    }
    return null;
  }

  /// [path] with its links resolved, or as it is when it doesn't exist.
  String _resolve(String path) {
    try {
      return File(path).resolveSymbolicLinksSync();
    } on FileSystemException {
      return path;
    }
  }

  /// Orders version-named folders (`34.0.0`, `35.0.1`) as versions.
  static int _compareVersions(String a, String b) {
    final left = a.split('.').map((part) => int.tryParse(part) ?? 0).toList();
    final right = b.split('.').map((part) => int.tryParse(part) ?? 0).toList();
    for (var i = 0; i < left.length && i < right.length; i++) {
      if (left[i] != right[i]) {
        return left[i].compareTo(right[i]);
      }
    }
    return left.length.compareTo(right.length);
  }
}

/// The Android and JDK tools a release runs.
typedef _Tools = ({String apksigner, String aapt2, String keytool});

/// Forgejo's API as a release uses it, with a token that never leaves this
/// process: no command line, no file.
final class _Forgejo(
  final String _forgejo,
  final String _repository,
  final String _token,

  /// The scopes the token needs, as the refusals name them.
  final String _scopes,
) {
  final _client = http.Client();

  Uri _api(String path) =>
      Uri.parse('$_forgejo/api/v1/repos/$_repository$path');

  Map<String, String> get _authorization => {'Authorization': 'token $_token'};

  /// The token, for the registry's login alone (ADR 0057, D1), which reads
  /// it from its standard input.
  String get token => _token;

  /// The name of the account the token is of, as the registry's login asks
  /// it.
  Future<String> user() async {
    final response = await _client.get(
      Uri.parse('$_forgejo/api/v1/user'),
      headers: _authorization,
    );
    if (response.statusCode != 200) {
      throw ReleaseFailure(
        "$_forgejo doesn't say whose the token is "
        '(${forgejoRefusal(response.statusCode, response.body)}). It needs '
        '$_scopes.',
      );
    }
    return (jsonDecode(response.body) as Map<String, dynamic>)['login']
        as String;
  }

  /// Fails unless Forgejo takes the token for the repository.
  Future<void> checkAccess() async {
    final response = await _client.get(_api(''), headers: _authorization);
    if (response.statusCode != 200) {
      throw ReleaseFailure(
        "$_forgejo doesn't take the token for $_repository "
        '(${forgejoRefusal(response.statusCode, response.body)}). It needs '
        '$_scopes, for every repository or this one.',
      );
    }
  }

  /// Whether a release of [tag] exists already.
  Future<bool> hasRelease(String tag) async {
    final response = await _client.get(
      _api('/releases/tags/$tag'),
      headers: _authorization,
    );
    return response.statusCode != 404;
  }

  /// The combined CI state of [commit]: `success` once every check passed.
  Future<String> ciState(String commit) async {
    final response = await _client.get(
      _api('/commits/$commit/status'),
      headers: _authorization,
    );
    final json = jsonDecode(response.body);
    return json is Map<String, Object?> && json['state'] is String
        ? json['state']! as String
        : 'unknown (${response.statusCode})';
  }

  /// Makes the release of [tag] and returns its id.
  ///
  /// Forgejo enters a pushed tag in its releases itself, a moment after the
  /// push; asked for the release meanwhile, it collides with that entry
  /// (500, a unique constraint, as train-v0.1.0 did on 31 Oct 2026). Once
  /// the entry is there, it makes the release of it: so it is asked again,
  /// a few seconds later.
  Future<int> createRelease({
    required String tag,
    required String name,
    required String body,
  }) async {
    Future<http.Response> post() => _client.post(
      _api('/releases'),
      headers: {..._authorization, 'Content-Type': 'application/json'},
      body: jsonEncode({'tag_name': tag, 'name': name, 'body': body}),
    );
    var response = await post();
    for (
      var attempt = 1;
      attempt < 5 &&
          response.statusCode == 500 &&
          response.body.contains('unique constraint');
      attempt++
    ) {
      await Future<void>.delayed(const Duration(seconds: 3));
      response = await post();
    }
    final json = jsonDecode(response.body);
    if (response.statusCode != 201 ||
        json is! Map<String, Object?> ||
        json['id'] is! int) {
      throw ReleaseFailure(
        "Forgejo didn't make the release (${response.statusCode}): "
        '${response.body}',
      );
    }
    return json['id']! as int;
  }

  /// Attaches the file at [path] to [release] as [name].
  Future<void> upload(int release, String path, String name) async {
    final request =
        http.MultipartRequest(
            'POST',
            _api('/releases/$release/assets')
                .replace(queryParameters: {'name': name}),
          )
          ..headers.addAll(_authorization)
          ..files.add(await http.MultipartFile.fromPath('attachment', path));
    final response = await _client.send(request);
    if (response.statusCode != 201) {
      throw ReleaseFailure(
        "Forgejo didn't take $name (${response.statusCode}): "
        '${await response.stream.bytesToString()}',
      );
    }
  }

  void close() => _client.close();
}
