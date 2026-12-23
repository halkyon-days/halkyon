// Builds the browser's SQLite for the web apps (ADR 0046, D13):
// `sqlite3.wasm` from sqlite3.dart's recipe and `db_worker.js` from
// halkyone_app's worker, into build/web_sqlite/.
//
//   dart run tool/web_sqlite.dart [--output <folder>] [--rebuild]
//
// Linux on x86-64, with git, CMake (3.24 or later) and make. The toolchain
// and SQLite are downloaded once into ~/.cache/halkyon-web/, each checked
// against its SHA-256; a sqlite3.wasm that doesn't come out as sqlite3.dart's
// release is refused, and one that does is kept in the cache and reused
// while the pin holds, unless --rebuild.
import 'dart:io';

import 'package:args/args.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'src/downloads.dart';
import 'src/web_sqlite.dart';

Future<void> main(List<String> arguments) async {
  final options =
      (ArgParser()
            ..addOption('output', defaultsTo: p.join('build', 'web_sqlite'))
            ..addFlag('rebuild', negatable: false))
          .parse(arguments);
  final output = Directory(options.option('output')!)
    ..createSync(recursive: true);
  if (!Platform.isLinux || !Platform.version.contains('x64')) {
    _fail('the pinned toolchain is for Linux on x86-64');
  }
  final cache = webToolsCache();
  final kept = keptBuild(cache, 'sqlite3.wasm', sqlite3Release.sha256);
  if (!options.flag('rebuild') &&
      reuseKeptBuild(
        kept,
        sqlite3Release.sha256,
        (bytes) => '${sha256.convert(bytes)}',
        File(p.join(output.path, 'sqlite3.wasm')),
      )) {
    stdout.writeln('sqlite3.wasm, as built before (${kept.path})');
  } else {
    await _buildSqlite(cache, output, kept);
  }

  stdout.writeln('db_worker.js, from halkyone_app');
  await _run(
    Platform.resolvedExecutable,
    workerCompile(
      source: p.join('packages', 'halkyone_app', 'web', 'db_worker.dart'),
      output: p.join(output.path, 'db_worker.js'),
    ),
  );
  // dart2js's list of the sources it read, by their paths on this machine:
  // nothing to serve.
  File(p.join(output.path, 'db_worker.js.deps')).deleteSync();
  stdout.writeln(
    '✓ ${output.path}: sqlite3.wasm (as the release) and '
    'db_worker.js',
  );
}

/// sqlite3.wasm built into [output] from sqlite3.dart's recipe with the
/// pinned toolchain, checked against its release and kept as [kept].
Future<void> _buildSqlite(Directory cache, Directory output, File kept) async {
  for (final tool in ['git', 'cmake', 'make']) {
    if ((await Process.run('which', [tool])).exitCode != 0) {
      _fail('$tool is missing');
    }
  }

  final compiler = await _unpacked(cache, wasiSdkCompiler);
  final library = await _unpacked(cache, wasiSdkLibrary);
  final optimiser = await _unpacked(cache, binaryen);
  final amalgamation = await _unpacked(cache, sqliteAmalgamation);
  final source = await _source(cache);

  final recipe = p.join(source, 'sqlite3_wasm_build', 'src');
  final cmakeLists = File(p.join(recipe, 'CMakeLists.txt')).readAsStringSync();
  if (!cmakeLists.contains(sqliteAmalgamation.url)) {
    _fail(
      "the recipe at ${sqlite3Source.tag} doesn't name "
      '${sqliteAmalgamation.url}: pin the SQLite it names',
    );
  }
  final empty = Directory(p.join(cache.path, 'empty'))..createSync();
  final build = Directory(p.join(cache.path, 'build'));
  if (build.existsSync()) {
    build.deleteSync(recursive: true);
  }
  final tools = WebSqliteTools(
    clang: p.join(_only(compiler), 'bin', 'clang'),
    sysroot: p.join(_only(library), 'share', 'wasi-sysroot'),
    binaryen: p.join(_only(optimiser), 'bin'),
    amalgamation: _only(amalgamation),
    emptyFolder: empty.path,
  );
  final environment = {
    'PATH': '${tools.binaryen}:${Platform.environment['PATH']}',
  };

  stdout.writeln('sqlite3.wasm, from ${sqlite3Source.tag}');
  await _run(
    'cmake',
    cmakeConfigure(recipe: recipe, build: build.path, tools: tools),
    environment: environment,
    // The recipe's symbol list is written by a script it runs from the
    // repository's root.
    directory: p.join(source, 'sqlite3_wasm_build'),
  );
  await _run('cmake', [
    '--build',
    build.path,
    '-t',
    sqlite3Target,
  ], environment: environment);
  final wasm = File(p.join(build.path, '$sqlite3Target.wasm'));
  final digest = '${sha256.convert(wasm.readAsBytesSync())}';
  if (digest != sqlite3Release.sha256) {
    _fail(
      "sqlite3.wasm came out as $digest, not as sqlite3.dart's release "
      '(${sqlite3Release.sha256}, ${sqlite3Release.url})',
    );
  }
  wasm.copySync(p.join(output.path, 'sqlite3.wasm'));
  keepBuild(wasm, kept);
}

/// [download] unpacked in [cache] (`unpackedDownload`).
Future<String> _unpacked(Directory cache, PinnedDownload download) async {
  try {
    return await unpackedDownload(cache, download);
  } on ToolFailure catch (failure) {
    _fail(failure.reason);
  }
}

/// sqlite3.dart at [sqlite3Source]'s commit, cloned once into [cache].
Future<String> _source(Directory cache) async {
  final folder = p.join(cache.path, 'sqlite3.dart-${sqlite3Source.commit}');
  if (!Directory(folder).existsSync()) {
    final partial = '$folder.partial';
    if (Directory(partial).existsSync()) {
      Directory(partial).deleteSync(recursive: true);
    }
    stdout.writeln('  sqlite3.dart ${sqlite3Source.tag}, cloned once');
    await _run('git', [
      'clone',
      '--quiet',
      '--depth',
      '1',
      '--branch',
      sqlite3Source.tag,
      sqlite3Source.url,
      partial,
    ]);
    Directory(partial).renameSync(folder);
  }
  final head = await Process.run('git', [
    'rev-parse',
    'HEAD',
  ], workingDirectory: folder);
  if ('${head.stdout}'.trim() != sqlite3Source.commit) {
    _fail(
      '${sqlite3Source.tag} is ${'${head.stdout}'.trim()}, not '
      '${sqlite3Source.commit}: the tag moved',
    );
  }
  return folder;
}

String _only(String folder) => onlyFolder(folder);

/// Runs [executable], its output shown only should it fail, which ends the
/// tool.
Future<void> _run(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
  String? directory,
}) async {
  final result = await Process.run(
    executable,
    arguments,
    environment: environment,
    workingDirectory: directory,
  );
  if (result.exitCode != 0) {
    stderr
      ..writeln('  \$ $executable ${arguments.join(' ')}')
      ..write(result.stdout)
      ..write(result.stderr);
    _fail('$executable exited with ${result.exitCode}');
  }
}

Never _fail(String why) {
  stderr.writeln('✗ Web SQLite: $why.');
  exit(1);
}
