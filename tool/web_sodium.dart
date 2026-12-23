// Builds sodium.js for the crypto worker (Halkyon's ADR 0046, D16, D17):
// libsodium.js's sumo build for browsers, from its source with its own
// recipe, into build/web_sodium/sodium.js.
//
//   dart run tool/web_sodium.dart [--output <folder>] [--rebuild]
//
// Linux on x86-64, with git, make, autoconf, automake, libtool and Python 3.
// Emscripten, Node.js, bun and terser are downloaded once into
// ~/.cache/halkyon-web/, each checked against its SHA-256; libsodium.js is
// cloned there at its pinned commit. A sodium.js that doesn't come out as
// the file the sodium package pins (its SHA-512) is refused; one that does
// is kept in the cache and reused while the pin holds, unless --rebuild.
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'src/downloads.dart';
import 'src/web_sodium.dart';

Future<void> main(List<String> arguments) async {
  final options =
      (ArgParser()
            ..addOption('output', defaultsTo: p.join('build', 'web_sodium'))
            ..addFlag('rebuild', negatable: false))
          .parse(arguments);
  try {
    await _build(
      Directory(options.option('output')!),
      rebuild: options.flag('rebuild'),
    );
  } on ToolFailure catch (failure) {
    stderr.writeln('✗ Web sodium: ${failure.reason}.');
    exit(1);
  }
}

Future<void> _build(Directory output, {required bool rebuild}) async {
  final cache = webToolsCache();
  final kept = keptBuild(cache, 'sodium.js', sodiumJsSha512);
  if (!rebuild &&
      reuseKeptBuild(
        kept,
        sodiumJsSha512,
        (bytes) => '${sha512.convert(bytes)}',
        File(p.join(output.path, 'sodium.js')),
      )) {
    stdout.writeln(
      '✓ ${output.path}: sodium.js, as built before (${kept.path})',
    );
    return;
  }
  if (!Platform.isLinux || !Platform.version.contains('x64')) {
    throw const ToolFailure('the pinned toolchain is for Linux on x86-64');
  }
  for (final tool in [
    'git',
    'make',
    'autoconf',
    'automake',
    'libtoolize',
    'python3',
  ]) {
    if ((await Process.run('which', [tool])).exitCode != 0) {
      throw ToolFailure('$tool is missing');
    }
  }

  final emscriptenRoot = p.join(
    await unpackedDownload(cache, emscripten),
    'install',
  );
  final nodeRoot = onlyFolder(await unpackedDownload(cache, node));
  final nodeExecutable = p.join(nodeRoot, 'bin', 'node');
  final bunExecutable = p.join(
    onlyFolder(await unpackedDownload(cache, bun)),
    'bun',
  );
  await Process.run('chmod', ['+x', bunExecutable]);
  final terser = await _terser(cache);
  final source = await _source(cache);

  // A fresh copy for each build: the recipe configures libsodium in place.
  final build = Directory(p.join(cache.path, 'sodium-build'));
  if (build.existsSync()) {
    build.deleteSync(recursive: true);
  }
  await runQuietly('cp', ['-a', source, build.path]);
  for (final made in [sodiumModules.sumo, sodiumModules.wrappers]) {
    File(p.join(build.path, made)).deleteSync();
  }
  final config = File(p.join(cache.path, 'emscripten-5.0.7.config'))
    ..writeAsStringSync(
      emscriptenConfig(root: emscriptenRoot, nodeExecutable: nodeExecutable),
    );
  final environment = {
    'PATH': [
      p.join(emscriptenRoot, 'emscripten'),
      p.join(nodeRoot, 'bin'),
      Platform.environment['PATH'],
    ].join(':'),
    'EM_CONFIG': config.path,
    'EM_CACHE': p.join(cache.path, 'emscripten-5.0.7-cache'),
  };

  stdout.writeln(
    'sodium.js, from libsodium.js at ${libsodiumJsSource.commit} '
    '(a few minutes)',
  );
  await runQuietly(
    'make',
    ['BUN=$bunExecutable', sodiumModules.sumo, sodiumModules.wrappers],
    environment: environment,
    directory: build.path,
  );
  Future<String> tersified(String file) async {
    final result = await Process.run(
      nodeExecutable,
      terserArguments(terser, file),
      stdoutEncoding: utf8,
    );
    if (result.exitCode != 0) {
      stderr.write(result.stderr);
      throw ToolFailure('terser exited with ${result.exitCode}');
    }
    return result.stdout as String;
  }

  final browser = File(p.join(build.path, 'sodium.browser.js'))
    ..writeAsStringSync(
      browserSource(
        await tersified(p.join(build.path, sodiumModules.sumo)),
        await tersified(p.join(build.path, sodiumModules.wrappers)),
      ),
    );
  final sodium = utf8.encode(await tersified(browser.path));
  final digest = '${sha512.convert(sodium)}';
  if (digest != sodiumJsSha512) {
    throw ToolFailure(
      'sodium.js came out as $digest, not as the file sodium '
      '$sodiumPackageVersion pins',
    );
  }
  output.createSync(recursive: true);
  final built = File(p.join(output.path, 'sodium.js'))
    ..writeAsBytesSync(sodium);
  keepBuild(built, kept);
  build.deleteSync(recursive: true);
  stdout.writeln(
    '✓ ${output.path}: sodium.js (as sodium $sodiumPackageVersion pins it)',
  );
}

/// terser's command line, its packages laid out once in [cache] as
/// `node_modules`.
Future<String> _terser(Directory cache) async {
  final modules = Directory(
    p.join(cache.path, 'terser-pinned-5.49.0', 'node_modules'),
  );
  if (!modules.existsSync()) {
    final partial = Directory('${modules.path}.partial');
    if (partial.existsSync()) {
      partial.deleteSync(recursive: true);
    }
    for (final package in terserPackages) {
      final unpacked = await unpackedDownload(cache, package.download);
      final into = p.join(partial.path, package.name);
      Directory(p.dirname(into)).createSync(recursive: true);
      await runQuietly('cp', ['-a', p.join(unpacked, 'package'), into]);
    }
    partial.renameSync(modules.path);
  }
  return p.join(modules.path, 'terser', 'bin', 'terser');
}

/// libsodium.js at its pinned commit with libsodium as its submodule,
/// cloned once into [cache].
Future<String> _source(Directory cache) async {
  final folder = p.join(cache.path, 'libsodium.js-${libsodiumJsSource.commit}');
  if (!Directory(folder).existsSync()) {
    final partial = '$folder.partial';
    if (Directory(partial).existsSync()) {
      Directory(partial).deleteSync(recursive: true);
    }
    stdout.writeln('  libsodium.js, cloned once');
    await runQuietly('git', [
      'clone',
      '--quiet',
      '--filter=blob:none',
      libsodiumJsSource.url,
      partial,
    ]);
    await runQuietly('git', [
      'checkout',
      '--quiet',
      libsodiumJsSource.commit,
    ], directory: partial);
    await runQuietly('git', [
      'submodule',
      'update',
      '--init',
      '--quiet',
      'libsodium',
    ], directory: partial);
    Directory(partial).renameSync(folder);
  }
  Future<String> head(String directory) async =>
      '${(await Process.run('git', ['rev-parse', 'HEAD'], workingDirectory: directory)).stdout}'
          .trim();
  if (await head(folder) != libsodiumJsSource.commit ||
      await head(p.join(folder, 'libsodium')) !=
          libsodiumJsSource.libsodiumCommit) {
    throw const ToolFailure(
      "libsodium.js or its libsodium isn't at the pinned commit",
    );
  }
  return folder;
}
