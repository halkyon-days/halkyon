// What tool/web_sqlite.dart builds the browser's SQLite from (ADR 0046,
// D13): sqlite3.dart's own CMake recipe, with the toolchain its release is
// built with, so that our build comes out byte for byte as that release.

import 'downloads.dart';

export 'downloads.dart' show PinnedDownload;

/// sqlite3.dart's repository at the tag of the lock's `sqlite3` version:
/// the recipe (`sqlite3_wasm_build/src`), checked out by its commit.
const sqlite3Source = (
  url: 'https://github.com/simolus3/sqlite3.dart.git',
  tag: 'sqlite3-3.6.0',
  commit: 'da34d4d8fde7323310f868da26704aa31247aa4f',
);

/// wasi-sdk 30: clang 21 and its linker, and the compiler's builtins. Its
/// own clang is the one the recipe needs (wasi-sdk 27's clang 20 lacks
/// `__builtin_wasm_ref_is_null_extern`).
const wasiSdkCompiler = PinnedDownload(
  'wasi-sdk 30',
  'https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-30/'
      'wasi-sdk-30.0-x86_64-linux.tar.gz',
  '0507679dff16814b74516cd969a9b16d2ced1347388024bc7966264648c78bfb',
);

/// wasi-sdk 27: the C library sqlite3.dart's release is linked against.
/// wasi-sdk 30's own imports `random_get`, which the package doesn't
/// provide, so the module wouldn't load.
const wasiSdkLibrary = PinnedDownload(
  'wasi-sdk 27',
  'https://github.com/WebAssembly/wasi-sdk/releases/download/wasi-sdk-27/'
      'wasi-sdk-27.0-x86_64-linux.tar.gz',
  'b7d4d944c88503e4f21d84af07ac293e3440b1b6210bfd7fe78e0afd92c23bc2',
);

/// binaryen 124: `wasm-ctor-eval` and `wasm-opt`, as the recipe calls them.
const binaryen = PinnedDownload(
  'binaryen 124',
  'https://github.com/WebAssembly/binaryen/releases/download/version_124/'
      'binaryen-version_124-x86_64-linux.tar.gz',
  '0290c3779fedf592b8da0ded3032ff55c41a2b7bfa2d6bf7b7bac6f0e6e28963',
);

/// SQLite's amalgamation, the one the recipe at [sqlite3Source] names
/// (its `FetchContent_Declare(sqlite3 …)`), handed to CMake so that it
/// downloads nothing itself.
const sqliteAmalgamation = PinnedDownload(
  'SQLite 3.53.4',
  'https://sqlite.org/2026/sqlite-amalgamation-3530400.zip',
  '1e71ddf93849c6a6ecf58b827c0692073d2dd7ee40196158068f7b29f422e87d',
);

/// What the build downloads.
const webSqliteDownloads = [
  wasiSdkCompiler,
  wasiSdkLibrary,
  binaryen,
  sqliteAmalgamation,
];

/// sqlite3.dart's release of the same tag, never downloaded: its SHA-256 is
/// what our `sqlite3.wasm` must have.
const sqlite3Release = PinnedDownload(
  'sqlite3.wasm of sqlite3-3.6.0',
  'https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.6.0/'
      'sqlite3.wasm',
  '13d3f11d05b39ba0618a7115fb41640a5d48b6300f5d3f325f554b42bd6688a4',
);

/// Where the unpacked downloads are.
final class const WebSqliteTools({
  /// wasi-sdk 30's clang.
  required final String clang,

  /// wasi-sdk 27's `share/wasi-sysroot`.
  required final String sysroot,

  /// binaryen's `bin`, put first on the PATH.
  required final String binaryen,

  /// The amalgamation's folder.
  required final String amalgamation,

  /// An empty folder, standing in for SQLite3MultipleCiphers, which the
  /// recipe declares but `sqlite3.wasm` doesn't use.
  required final String emptyFolder,
});

/// CMake's arguments to set up the build of the recipe in [recipe] (its
/// `sqlite3_wasm_build/src`) in [build]: nothing fetched, everything given.
List<String> cmakeConfigure({
  required String recipe,
  required String build,
  required WebSqliteTools tools,
}) => [
  '-Wno-dev',
  '-S',
  recipe,
  '-B',
  build,
  '-Dclang=${tools.clang}',
  '-Dwasi_sysroot=${tools.sysroot}',
  '-DFETCHCONTENT_SOURCE_DIR_SQLITE3=${tools.amalgamation}',
  '-DFETCHCONTENT_SOURCE_DIR_SQLITE3MC=${tools.emptyFolder}',
  '-DFETCHCONTENT_FULLY_DISCONNECTED=ON',
];

/// The recipe's target for `sqlite3.wasm`, written to its build folder as
/// `sqlite3_opt.wasm`.
const sqlite3Target = 'sqlite3_opt';

/// `dart`'s arguments compiling the worker [source] to [output], as
/// sqlite_async's worker says: without BigInt, which only makes it larger.
List<String> workerCompile({required String source, required String output}) =>
    [
      'compile',
      'js',
      source,
      '-o',
      output,
      '-O4',
      '-Dsqlite3.dartbigints=false',
    ];
