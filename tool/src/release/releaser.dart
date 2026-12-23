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
import 'build_info.dart';
import 'failure.dart';
import 'github.dart';
import 'images.dart';
import 'instance_kit.dart';
import 'log.dart';
import 'notes.dart';
import 'relevance.dart';
import 'tags.dart';
import 'version.dart';
import 'whats_new.dart';

export 'failure.dart';

/// Releases [app] from the repository at [root] (ADR 0086, D12): works out
/// the next version from the commits touching it since its last release
/// ([chosen] instead, if given), writes it into the app's pubspec in a signed
/// commit with a signed tag, pushes the commit to main (through a branch, as
/// main's ruleset asks: D13), has GitHub's release workflow build it, checks
/// the attestation of every file it built, signs the APK with the app's key
/// and the checksums with the tag's signer, and only then pushes the tag and
/// publishes the release on GitHub and in the F-Droid repository; the snap
/// goes to the Snap Store once the developer approves its upload. Run on a
/// developer's laptop, never in CI: the app's key never leaves it. A run that
/// stopped after its release commit and tag carries on with them when started
/// again, with the workflow's run of them where it built them already. With [dryRun] it does everything that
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

  /// The environment of the tools: a JDK first on the PATH.
  final _environment = Map.of(Platform.environment);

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
    final found = githubRemote(await _git(['remote', '-v']), app.repository);
    if (found == null) {
      _refuse('No remote pushes to github.com/${app.repository}.');
    }
    final remote = found ?? 'origin';
    if (dryRun) {
      _note('$remote/main as last fetched: the dry run fetches nothing.');
    } else {
      await _git(['fetch', '--quiet', remote, 'main']);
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
          '$remote/main',
          'HEAD',
        ]),
        aheadOfOriginMain: int.parse(
          await _git(['rev-list', '--count', '$remote/main..HEAD']),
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
          await _git(['rev-parse', '$remote/main'])) {
        _refuse('main differs from $remote/main: pull or push first.');
      }
      previous = await _previousTag('HEAD');
      final String kind;
      if (previous == null) {
        // No tag of the app in the history: its first release, of the version
        // the pubspec holds, or with a bump named, its first on GitHub after
        // that version, released before from the history GitHub hasn't (ADR
        // 0086, D17).
        (version, build, kind) = switch (chosen) {
          null => (current, currentBuild, 'the first release'),
          final bump => (
            current.bumped(bump),
            currentBuild + 1,
            'a ${bump.name} release after $current, the first on GitHub',
          ),
        };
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
        _refuse(
          existingTagRefusal(
            app,
            tag,
            firstHere: previous == null && chosen == null,
          ),
        );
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
        first: previous == null && chosen == null,
      );
    }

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
      '$remote/main',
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
    final token = _secret(
      'GitHub token for ${app.repository} (Contents and Actions, read and '
      'write): ',
      variable: 'HALKYON_GITHUB_TOKEN',
    );
    final github = GitHubApi(app.repository, token);
    final ({int id, String url}) run;
    try {
      await github.checkAccess();
      if (await github.hasRelease(tag)) {
        throw ReleaseFailure(
          'A release of $tag exists already on GitHub. If only publishing '
          'it in the F-Droid repository failed: '
          '${app.fdroid?.script} $out/$apk',
        );
      }
      // CI checked the newest commit with code in it: release commits change
      // only the version.
      final ci = await github.ciState(checked);
      if (ci != CheckState.passed) {
        throw ReleaseFailure(
          "CI hasn't passed on ${checked.substring(0, 7)} (${ci.name}).",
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
        final versionChanged = version != current || build != currentBuild;
        if (versionChanged || textsChanged) {
          if (versionChanged) {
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
      final commit = await _git(['rev-parse', 'HEAD']);

      final outDirectory = Directory(p.join(root.path, out));
      if (outDirectory.existsSync()) {
        outDirectory.deleteSync(recursive: true);
      }
      outDirectory.createSync(recursive: true);

      _step('Pushing the release commit to main');
      await _pushToMain(remote, tag, commit, github);

      _step('Building $tag on GitHub');
      run = await _releaseRun(github, commit);
      stdout.writeln('  ${run.url}');
      await _waitForBuilds(github, run);

      _step('Downloading what it built');
      final built = p.join(out, 'built');
      for (final name in [
        'release-${app.id}',
        if (app.snap != null) 'snap-${app.id}',
      ]) {
        final url =
            artifactDownload(await github.artifacts(run.id), name) ??
            (throw ReleaseFailure('${run.url} kept no $name (expired?).'));
        final zip = File(p.join(root.path, out, '$name.zip'));
        await github.download(url, zip);
        await _run('unzip', ['-q', '-o', zip.path, '-d', built]);
        zip.deleteSync();
      }
      final info = File(p.join(root.path, built, buildInfoFile));
      final made = info.existsSync()
          ? ReleaseBuild.parse(info.readAsStringSync())
          : null;
      if (made == null) {
        throw ReleaseFailure('${run.url} wrote no build of its own.');
      }
      final problems = made.problemsFor(
        app: app.id,
        version: version,
        build: build,
        commit: commit,
      );
      if (problems.isNotEmpty) {
        throw ReleaseFailure(problems.join(' '));
      }
      final expected = {
        ...made.files,
        buildInfoFile,
        if (app.snap != null) snapFile,
      };
      final present = {
        for (final file in Directory(
          p.join(root.path, built),
        ).listSync().whereType<File>())
          p.basename(file.path),
      };
      if (present.length != expected.length || !present.containsAll(expected)) {
        throw ReleaseFailure(
          '${run.url} kept ${(present.toList()..sort()).join(', ')}, not '
          '${(expected.toList()..sort()).join(', ')}.',
        );
      }

      // Every file as the release workflow built it on GitHub's runners, at
      // the commit main held when it started, which is the release commit:
      // pushed just before, and checked out by the workflow by its hash.
      _step('Checking the attestations');
      for (final file in expected.toList()..sort()) {
        await _run(
          tools.gh,
          [
            'attestation',
            'verify',
            p.join(built, file),
            '--repo',
            app.repository,
            '--signer-workflow',
            '${app.repository}/.github/workflows/$releaseWorkflow',
            '--source-ref',
            'refs/heads/main',
            '--source-digest',
            commit,
            '--deny-self-hosted-runners',
          ],
          environment: {'GH_TOKEN': token},
        );
      }

      _step("Signing the APK with the app's key");
      final unsigned = p.join(
        built,
        unsignedApkFile(app.artifactName, version),
      );
      final aligned = p.join(out, 'aligned.apk');
      await _run(tools.zipalign, ['-f', '-p', '4', unsigned, aligned]);
      await _run(
        tools.apksigner,
        [
          'sign',
          '--ks',
          keystore,
          '--ks-key-alias',
          keyAlias,
          '--ks-pass',
          'env:HALKYON_ANDROID_KEYSTORE_PASSWORD',
          '--key-pass',
          'env:HALKYON_ANDROID_KEYSTORE_PASSWORD',
          '--out',
          p.join(out, apk),
          aligned,
        ],
        environment: {'HALKYON_ANDROID_KEYSTORE_PASSWORD': password},
      );
      File(p.join(root.path, aligned)).deleteSync();
      // Dropped, so nothing later can pass it on.
      password = '';

      _step('Checking the APK');
      await _checkApk(tools, p.join(out, apk), certificate, version, build);

      _step('Signing the checksums');
      final files = [
        apk,
        if (app.snap != null) snapFile,
        for (final file in made.files)
          if (file != unsignedApkFile(app.artifactName, version)) file,
      ];
      for (final file in files.skip(1)) {
        File(p.join(root.path, built, file))
            .copySync(p.join(root.path, out, file));
      }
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
      await _run('git', ['push', '--no-verify', remote, tag]);

      _step('Publishing the release on GitHub');
      final commits = previous == null
          ? const <Commit>[]
          : _counting(await _commits('$previous..$tag'), relevant);
      final release = await github.createRelease(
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
          webBuild: made.webBuild,
          images: [
            for (final MapEntry(key: reference, value: digest)
                in made.images.entries)
              '$reference@$digest',
          ],
          instanceKit: files.contains(kitFile) ? kitFile : null,
          extension: files.contains(extension) ? extension : null,
        ),
      );
      for (final file in [...files, 'SHA256SUMS', 'SHA256SUMS.asc']) {
        await github.upload(release, p.join(root.path, out, file), file);
      }
      stdout.writeln(
        '  https://github.com/${app.repository}/releases/tag/$tag',
      );
    } finally {
      github.close();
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

    // Last, by the workflow's job that waits for the developer's approval
    // (ADR 0086, D7): the releases above stand either way.
    if (app.snap?.storeChannel case final channel? when channel.isNotEmpty) {
      _step('The snap waits for your approval');
      stdout.writeln(
        '  Approve the job snap-store of ${run.url} (the environment '
        "snap-store) to upload $snapFile to the Snap Store's $channel "
        'channel, then release its revision on snapcraft.io.',
      );
    }

    stdout.writeln('✓ Released $tag.');
  }

  /// Pushes [commit], HEAD, the release commit, to main, unless main holds it
  /// already: first to the branch `release/<tag>`, where CI passes it at once
  /// (ADR 0086, D13), as main's ruleset takes only commits whose check passed,
  /// then to main, and the branch goes. Without the pre-push hook: main's
  /// ruleset holds the signatures and the check on GitHub's side, and the hook
  /// would take the commit, then on a branch of the remote, for one to check
  /// in full.
  Future<void> _pushToMain(
    String remote,
    String tag,
    String commit,
    GitHubApi github,
  ) async {
    if (await _succeeds([
      'merge-base',
      '--is-ancestor',
      'HEAD',
      '$remote/main',
    ])) {
      _note('main holds it already');
      return;
    }
    final branch = 'release/$tag';
    await _run('git', [
      'push',
      '--no-verify',
      '--force',
      remote,
      'HEAD:refs/heads/$branch',
    ]);
    final deadline = DateTime.now().add(const Duration(minutes: 30));
    while (true) {
      final state = await _retried(() => github.ciState(commit));
      if (state == CheckState.passed) {
        break;
      }
      if (state == CheckState.failed) {
        throw ReleaseFailure(
          'CI failed on $branch: https://github.com/${app.repository}/'
          'commit/$commit/checks',
        );
      }
      if (DateTime.now().isAfter(deadline)) {
        throw ReleaseFailure(
          "CI hasn't passed on $branch in 30 minutes: "
          'https://github.com/${app.repository}/commit/$commit/checks',
        );
      }
      await Future<void>.delayed(const Duration(seconds: 15));
    }
    await _run('git', ['push', '--no-verify', remote, 'HEAD:refs/heads/main']);
    await _run('git', ['push', '--no-verify', remote, '--delete', branch]);
  }

  /// The release workflow's run building [commit]: one that built it already
  /// (a release carried on), its artifacts kept, else one started now.
  Future<({int id, String url})> _releaseRun(
    GitHubApi github,
    String commit,
  ) async {
    final title = releaseRunTitle(app.id, commit);
    final before = findRun(await github.runs(commit), title);
    if (before != null &&
        jobsState(await github.jobs(before.id), releaseBuildJobs) is JobsDone &&
        artifactDownload(
              await github.artifacts(before.id),
              'release-${app.id}',
            ) !=
            null) {
      _note('built already');
      return before;
    }
    await github.dispatch(app: app.id, commit: commit);
    for (var attempt = 0; attempt < 40; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (findRun(await github.runs(commit), title, newerThan: before?.id ?? 0)
          case final run?) {
        return run;
      }
    }
    throw const ReleaseFailure(
      'GitHub started no run of the release workflow in two minutes.',
    );
  }

  /// Waits until [run]'s builds ([releaseBuildJobs]) succeeded; fails once
  /// either ended otherwise, or after three hours.
  Future<void> _waitForBuilds(
    GitHubApi github,
    ({int id, String url}) run,
  ) async {
    final started = DateTime.now();
    var said = started;
    while (true) {
      switch (jobsState(
        await _retried(() => github.jobs(run.id)),
        releaseBuildJobs,
      )) {
        case JobsDone():
          return;
        case JobsFailed(:final job, :final conclusion):
          throw ReleaseFailure(
            "The release workflow's job $job ended: $conclusion. ${run.url}",
          );
        case JobsRunning():
          final now = DateTime.now();
          if (now.difference(started) > const Duration(hours: 3)) {
            throw ReleaseFailure(
              'Still building after three hours: ${run.url}',
            );
          }
          if (now.difference(said) >= const Duration(minutes: 5)) {
            stdout.writeln(
              '  still building (${now.difference(started).inMinutes} min)',
            );
            said = now;
          }
          await Future<void>.delayed(const Duration(seconds: 30));
      }
    }
  }

  /// [ask], asked again after a refusal or a network's failure, five times
  /// in all, half a minute apart: a long wait outlasts a moment of GitHub's.
  Future<T> _retried<T>(Future<T> Function() ask) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await ask();
      } on Object catch (error) {
        if (attempt == 5 ||
            (error is! ReleaseFailure &&
                error is! IOException &&
                error is! http.ClientException)) {
          rethrow;
        }
        _note('GitHub: $error; asking again');
        await Future<void>.delayed(const Duration(seconds: 30));
      }
    }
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
      'ask for a GitHub token (Contents and Actions, read and write) and '
      'check that it may write to ${app.repository}, that no release of $tag '
      'exists there, and that CI passed on ${checked.substring(0, 7)}',
    );
    if (!resumed) {
      would(
        "commit${previous == null ? '' : ' $version+$build in ${app.pubspec} '
                  'with'} what's new in $version "
        '(${app.whatsNewDirectory}/$version.*.txt, drafted where missing and '
        'edited first), signed: chore(release): $tag',
      );
      would(
        'tag $tag, signed ("${app.name} $version"), by a key in '
        'instance/allowed-signers',
      );
    }
    would(
      'push the release commit to release/$tag, wait for CI to pass it, push '
      'it to main and delete the branch (ADR 0086, D13)',
    );
    final pushed = [
      for (final image in images) imageReference(app, image, version),
    ];
    final built = [
      'the APK without a key (${app.dartDefines.join(' ')})',
      ?webArchive,
      if (pushed.isNotEmpty) "${pushed.join(', ')} pushed to GitHub's registry",
      ?instanceKit,
      ?extension,
      if (snap != null) snapFile,
    ];
    would(
      "start GitHub's release workflow for it (.github/workflows/"
      '$releaseWorkflow) and wait for its jobs '
      '${releaseBuildJobs.join(' and ')}: ${built.join(', ')}',
    );
    would(
      'download them into $out/built and check every attestation: built by '
      'the release workflow of ${app.repository}, from main at the release '
      "commit, on GitHub's runners",
    );
    would(
      "sign the APK with the app's key as $out/$apk and check that it is "
      "signed by the app's key alone, is ${app.applicationId} $version build "
      "$build, isn't debuggable and names ${app.serverUrl}",
    );
    would("sign $out/SHA256SUMS with the tag's signer");
    would('push $tag');
    would(
      'publish the release on github.com/${app.repository} with $apk, '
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
      would(
        "leave $snapFile for the Snap Store's $channel channel to the "
        "workflow's job snap-store, once you approve it",
      );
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

  /// The tools a release needs on the laptop, found: gh, to check the
  /// attestations; Android's build tools and a JDK, to sign and check the APK;
  /// and the F-Droid repository's. GitHub builds everything else (ADR 0086,
  /// D12).
  Future<_Tools> _tools() async {
    for (final tool in ['gh', 'gpg', 'unzip']) {
      if (_which(tool) == null) {
        _refuse(
          '$tool is missing'
          '${tool == 'gh' ? ', which checks the attestations (brew install gh)' : ''}.',
        );
      }
    }
    final home = Platform.environment['HOME'] ?? '';
    final sdk =
        Platform.environment['ANDROID_HOME'] ??
        Platform.environment['ANDROID_SDK_ROOT'] ??
        p.join(home, Platform.isMacOS ? 'Library/Android/sdk' : 'Android/Sdk');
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
    final java =
        _which('java') ??
        (Platform.isMacOS
            ? '/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/java'
            : '/snap/android-studio/current/jbr/bin/java');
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
    return (
      apksigner: p.join(newest, 'apksigner'),
      aapt2: p.join(newest, 'aapt2'),
      zipalign: p.join(newest, 'zipalign'),
      keytool: p.join(jdk, 'keytool'),
      gh: _which('gh') ?? 'gh',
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

  /// What git writes for [arguments], trimmed; fails the release if it fails.
  Future<String> _git(List<String> arguments) async =>
      (await _output('git', arguments)).trim();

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
typedef _Tools = ({
  String apksigner,
  String aapt2,
  String zipalign,
  String keytool,
  String gh,
});
