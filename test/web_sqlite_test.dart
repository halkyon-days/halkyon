import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../tool/src/web_sqlite.dart';

/// The browser's SQLite, built from source as sqlite3.dart builds its
/// release (ADR 0046, D13).
void main() {
  test("is built at the tag of the lock's sqlite3, and expected to come out "
      'as its release', () {
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final packages = lock['packages'] as YamlMap;
    final version = (packages['sqlite3'] as YamlMap)['version'];

    expect(sqlite3Source.tag, 'sqlite3-$version');
    expect(sqlite3Release.url, contains('/sqlite3-$version/sqlite3.wasm'));
  });

  test('every download is pinned by its SHA-256, over HTTPS', () {
    for (final download in [...webSqliteDownloads, sqlite3Release]) {
      expect(download.url, startsWith('https://'), reason: download.name);
      expect(
        download.sha256,
        matches(RegExp(r'^[0-9a-f]{64}$')),
        reason: download.name,
      );
    }
    expect(sqlite3Source.commit, matches(RegExp(r'^[0-9a-f]{40}$')));
  });

  test('CMake builds offline, with the pinned clang, C library and SQLite, '
      'and no SQLite3MultipleCiphers', () {
    final arguments = cmakeConfigure(
      recipe: '/r/sqlite3_wasm_build/src',
      build: '/b',
      tools: const WebSqliteTools(
        clang: '/t/wasi-sdk-30/bin/clang',
        sysroot: '/t/wasi-sdk-27/share/wasi-sysroot',
        binaryen: '/t/binaryen/bin',
        amalgamation: '/t/sqlite-amalgamation',
        emptyFolder: '/t/empty',
      ),
    );

    expect(arguments, [
      '-Wno-dev',
      '-S',
      '/r/sqlite3_wasm_build/src',
      '-B',
      '/b',
      '-Dclang=/t/wasi-sdk-30/bin/clang',
      '-Dwasi_sysroot=/t/wasi-sdk-27/share/wasi-sysroot',
      '-DFETCHCONTENT_SOURCE_DIR_SQLITE3=/t/sqlite-amalgamation',
      '-DFETCHCONTENT_SOURCE_DIR_SQLITE3MC=/t/empty',
      '-DFETCHCONTENT_FULLY_DISCONNECTED=ON',
    ]);
  });

  test('the worker is compiled as sqlite_async says, without BigInt', () {
    expect(workerCompile(source: 'w.dart', output: 'o/db_worker.js'), [
      'compile',
      'js',
      'w.dart',
      '-o',
      'o/db_worker.js',
      '-O4',
      '-Dsqlite3.dartbigints=false',
    ]);
  });
}
