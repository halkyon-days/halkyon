/// What GitHub's release workflow builds of an app's release commit (ADR
/// 0086, D12, D14), in its checkout: the APK without a key, the web app, the
/// server images, the instance kit and the editors' extension, with
/// `build.json` beside them (`ReleaseBuilder.run`); the snap in a job of
/// its own (`ReleaseBuilder.runSnap`). The release tool on the developer's
/// laptop checks their attestations, signs the APK and the checksums, and
/// publishes them.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'app_release.dart';
import 'build_info.dart';
import 'failure.dart';
import 'images.dart';
import 'instance_kit.dart';
import 'version.dart';
import 'web_build.dart';

/// Builds [app]'s release from the checkout at [root], its HEAD the release
/// commit, into [out]: pushing its images unless [push] is false (a trial).
final class ReleaseBuilder({
  required final AppRelease app,
  required final Directory root,
  required final Directory out,
  final bool push = true,
}) {
  /// The version and build number the checkout's pubspec declares.
  (Version, int) _declared() {
    final pubspec = File(p.join(root.path, app.pubspec)).readAsStringSync();
    return declaredVersion(pubspec) ??
        (throw ReleaseFailure(
          "${app.pubspec}'s version isn't <major>.<minor>.<patch>+<build>.",
        ));
  }

  /// Builds everything but the snap and writes [buildInfoFile]; returns what
  /// it wrote there.
  Future<ReleaseBuild> run() async {
    final (version, build) = _declared();
    final commit = await _git(['rev-parse', 'HEAD']);
    _prepareOut();
    final files = <String>[];
    final package = p.join(root.path, app.flutterPackage);

    _step('Building the APK of ${app.name} $version+$build, without a key');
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
        '--target-platform=android-arm64,android-x64',
        ...app.dartDefines,
      ],
      workingDirectory: package,
      // Every app's build.gradle.kts then signs it with no key at all.
      environment: {'HALKYON_ANDROID_UNSIGNED': '1'},
    );
    final apk = unsignedApkFile(app.artifactName, version);
    File(p.join(package, 'build/app/outputs/flutter-apk/app-release.apk'))
        .copySync(p.join(out.path, apk));
    files.add(apk);

    String? webBuild;
    if (app.web != null) {
      _step('Building the web app');
      final archive = app.webArchiveFile(version);
      webBuild = await _buildWeb(package, p.join(out.path, archive));
      files.add(archive);
    }

    final images = await _buildImages(version);
    if (images.isNotEmpty) {
      File(p.join(out.path, imagesListFile))
          .writeAsStringSync(imagesList(images));
      files.add(imagesListFile);
    }

    final members = instanceKitMembers(
      const LineSplitter().convert(
        await _git([
          'ls-tree',
          '-r',
          '--name-only',
          'HEAD',
          '--',
          instanceKitDirectory,
        ]),
      ),
    );
    if (members.isNotEmpty) {
      _step('Packing the kit');
      final kit = instanceKitFile(version);
      await packInstanceKit(
        checkout: root.path,
        members: members,
        mtime: int.parse(await _git(['log', '-1', '--format=%ct', 'HEAD'])),
        archive: p.join(out.path, kit),
      );
      files.add(kit);
    }

    if (app.editorExtension case final editors?) {
      final package = File(
        p.join(root.path, editors.directory, 'package.json'),
      );
      if (package.existsSync()) {
        _step("Packing the editors' extension");
        final extensionVersion = switch (jsonDecode(
          package.readAsStringSync(),
        )) {
          {'version': final String version} => version,
          _ => throw ReleaseFailure('${package.path} names no version.'),
        };
        final file = editors.fileFor(extensionVersion);
        await _run('dart', ['run', editors.tool]);
        Directory(p.join(root.path, editors.builtIn))
            .listSync()
            .whereType<File>()
            .singleWhere((built) => built.path.endsWith('.vsix'))
            .copySync(p.join(out.path, file));
        files.add(file);
      }
    }

    final built = ReleaseBuild(
      app: app.id,
      version: version,
      build: build,
      commit: commit,
      files: files,
      webBuild: webBuild,
      images: images,
    );
    File(p.join(out.path, buildInfoFile)).writeAsStringSync(built.toJson());
    _step('Built, into ${out.path}');
    for (final file in [...files, buildInfoFile]) {
      final digest = await sha256
          .bind(File(p.join(out.path, file)).openRead())
          .first;
      stdout.writeln('  $digest  $file');
    }
    return built;
  }

  /// Builds the app's snap on this machine (snapcraft's `--destructive-mode`,
  /// as root: a fresh runner of the recipes' base) into [out], checks its
  /// version, and returns its file; null for an app without a snap. In the
  /// workflow, its name and the Store channel go to the step's outputs.
  Future<String?> runSnap() async {
    final snap = app.snap;
    if (snap == null) {
      _step('${app.name} has no snap');
      return null;
    }
    final (version, _) = _declared();
    _prepareOut();
    _step('Building the snap of ${app.name} $version');
    // The app's recipe in place of the root's snap/, but for local/, which
    // the recipes share (SnapRelease): snapcraft builds snap/snapcraft.yaml.
    final snapDirectory = Directory(p.join(root.path, 'snap'));
    for (final entity in snapDirectory.listSync()) {
      if (p.basename(entity.path) != 'local') {
        entity.deleteSync(recursive: true);
      }
    }
    final recipe = Directory(p.join(root.path, snap.directory));
    for (final entity in recipe.listSync(recursive: true)) {
      if (entity is File) {
        final target = File(
          p.join(
            snapDirectory.path,
            p.relative(entity.path, from: recipe.path),
          ),
        );
        target.parent.createSync(recursive: true);
        entity.copySync(target.path);
      }
    }
    // The recipe's app part clones the checkout's committed HEAD, which git,
    // run as root, takes only from a folder it is told to trust.
    await _run('sudo', [
      'git',
      'config',
      '--system',
      '--add',
      'safe.directory',
      '*',
    ]);
    final file = app.snapFile(version);
    await _run('sudo', ['snapcraft', 'pack', '--destructive-mode']);
    final packed = File(p.join(root.path, file));
    if (!packed.existsSync()) {
      throw ReleaseFailure('snapcraft made no $file.');
    }
    packed.copySync(p.join(out.path, file));
    await _run('sudo', ['rm', '-f', packed.path]);
    final snapYaml = await _output('unsquashfs', [
      '-cat',
      p.join(out.path, file),
      'meta/snap.yaml',
    ]);
    if (!snapYaml
        .split('\n')
        .any(
          (line) => {"version: '$version'", 'version: $version'}.contains(line),
        )) {
      throw ReleaseFailure("The snap isn't version $version.");
    }
    if (Platform.environment['GITHUB_OUTPUT'] case final output?
        when output.isNotEmpty) {
      File(output).writeAsStringSync(
        'file=$file\nchannel=${snap.storeChannel ?? ''}\n',
        mode: FileMode.append,
      );
    }
    _step('Built ${p.join(out.path, file)}');
    return file;
  }

  /// [out], made empty.
  void _prepareOut() {
    if (out.existsSync()) {
      out.deleteSync(recursive: true);
    }
    out.createSync(recursive: true);
  }

  /// Builds [app]'s server images, then the shared ones ([imagesToPush]),
  /// tagged as [version], and pushes them unless [push] is false; the
  /// registry's login is the workflow's. Returns each pushed image's
  /// reference and the digest the registry gave it, none in a trial.
  Future<Map<String, String>> _buildImages(Version version) async {
    final digests = <String, String>{};
    for (final image in imagesToPush(app)) {
      final reference = imageReference(app, image, version);
      _step('Building the image $reference');
      await _run('docker', [
        'build',
        '--platform',
        'linux/amd64',
        '--pull',
        '--file',
        p.join(root.path, image.dockerfile),
        if (image.target case final target?) ...['--target', target],
        '--tag',
        reference,
        root.path,
      ]);
      if (!push) {
        continue;
      }
      await _run('docker', ['push', reference]);
      final repository = imageRepository(app, image);
      final digest = pushedDigest(
        await _output('docker', [
          'image',
          'inspect',
          '--format',
          '{{json .RepoDigests}}',
          reference,
        ]),
        repository,
      );
      if (digest == null) {
        throw ReleaseFailure('$reference was pushed, but has no digest.');
      }
      digests[reference] = digest;
      stdout.writeln('  $reference@$digest');
    }
    return digests;
  }

  /// Builds the web app from the Flutter [package] (Halkyon's ADR 0046, D7,
  /// D8, D18): `sodium.js`, SQLite's WebAssembly and the workers by the
  /// repository's tools, the page by Flutter, without a CDN or source maps;
  /// the workers beside the page, the Dart sources Flutter copies from `web/`
  /// left out; every file listed in `build.sha256`; packed as [archive].
  /// Returns the build's hash.
  Future<String> _buildWeb(String package, String archive) async {
    for (final tool in ['web_sodium', 'web_sqlite']) {
      await _run('dart', ['run', 'tool/$tool.dart']);
    }
    await _run('dart', [
      'run',
      'tool/web_workers.dart',
      for (final worker in app.web!.workers) '--worker=$worker',
    ]);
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
        p.join(root.path, 'build', folder),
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

  void _step(String name) => stdout.writeln('▸ $name');

  /// What git writes for [arguments], trimmed; fails the build if it fails.
  Future<String> _git(List<String> arguments) async =>
      (await _output('git', arguments)).trim();

  /// What [executable] writes for [arguments]; fails the build if it fails.
  Future<String> _output(String executable, List<String> arguments) async {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: root.path,
    );
    if (result.exitCode != 0) {
      throw ReleaseFailure(
        '$executable ${arguments.first} failed:\n${result.stderr}',
      );
    }
    return '${result.stdout}';
  }

  /// Runs [executable], its output shown as it comes, with [environment]
  /// added; fails the build if it fails.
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
      environment: environment,
      mode: ProcessStartMode.inheritStdio,
    );
    if (await process.exitCode != 0) {
      throw ReleaseFailure('$executable ${arguments.first} failed.');
    }
  }
}
