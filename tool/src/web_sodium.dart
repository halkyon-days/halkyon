// What tool/web_sodium.dart builds sodium.js from (Halkyon's ADR 0046,
// D16): libsodium.js's own recipe at the commit the lock's sodium package
// takes its sodium.js from, with the toolchain that comes out byte for byte
// as that file, which the package pins by its SHA-512.
import 'downloads.dart';

/// libsodium.js at the commit sodium 4.1.0+1 downloads `sodium.js` from
/// (its `HookConstants.libsodiumVersion.jsRef`), with libsodium 1.0.22 and
/// the fix after it as its submodule.
const libsodiumJsSource = (
  url: 'https://github.com/jedisct1/libsodium.js.git',
  commit: 'a79e5ddbbcfd130e27dcbbda1b5ba072c7a9787d',
  libsodiumCommit: '33cc75ab1565d9dcbe808354191bd572ad6b64d0',
);

/// The sodium package whose pin [sodiumJsSha512] is.
const sodiumPackageVersion = '4.1.0+1';

/// The SHA-512 sodium 4.1.0+1 pins `dist/browsers-sumo/sodium.js` by
/// (`HookConstants.jsSumoDist`): what our build must come out as.
const sodiumJsSha512 =
    'd95956f041be5bcf8a9644027e3f4866138903a38f8fe84fdb0410a0076b0121'
    'e201379b8966281b2105c67b7c85e79df6e8a68eab0eea9a8dea48bfdaf0cd2a';

/// Emscripten 5.0.7, as emsdk installs it: clang, binaryen and emscripten
/// itself. 5.0.6's clang makes another wasm.
const emscripten = PinnedDownload(
  'Emscripten 5.0.7',
  'https://storage.googleapis.com/webassembly/emscripten-releases-builds/'
      'linux/6cd98e86d7749ff98b82b7f2ae78eb4f01942788/wasm-binaries.tar.xz',
  'f96cc4df9263e386d70ad37c731959886cb2a7e983b7a68bdc9ccf32402be1bd',
);

/// Node.js 24.19.0, the one emsdk pairs with Emscripten 5.0.7, from
/// nodejs.org (as its SHASUMS256.txt names it): Emscripten's own tools and
/// terser run on it.
const node = PinnedDownload(
  'Node.js 24.19.0',
  'https://nodejs.org/dist/v24.19.0/node-v24.19.0-linux-x64.tar.xz',
  '14b342e71204f811bde6153be8e04b62aef63c236fef92b55f9c83154b409647',
);

/// bun 1.3.14, the last before the release's build, for the recipe's
/// wrapper script, TypeScript that Node.js can't run as it is.
const bun = PinnedDownload(
  'bun 1.3.14',
  'https://github.com/oven-sh/bun/releases/download/bun-v1.3.14/'
      'bun-linux-x64.zip',
  '951ee2aee855f08595aeec6225226a298d3fea83a3dcd6465c09cbccdf7e848f',
);

/// terser 5.49.0 and what it requires, from npm: each `package/` folder of
/// its tarball becomes `node_modules/<name>`. Every terser from 5.44.1 to
/// 5.49.1 comes out alike on this file; libsodium.js asks for ^5.46.1.
const terserPackages = <({String name, PinnedDownload download})>[
  (
    name: 'terser',
    download: PinnedDownload(
      'terser 5.49.0',
      '$_npm/terser/-/terser-5.49.0.tgz',
      '6cd3c5fe0cba792cd125d08f86edc16d25681c303570ed100685e42c5a2788e4',
    ),
  ),
  (
    name: 'acorn',
    download: PinnedDownload(
      'acorn 8.19.0',
      '$_npm/acorn/-/acorn-8.19.0.tgz',
      'c6fad21ffa1f2ba20338bf1dde1de911c2093c1aaf7b3af17c477661bd3bfaaf',
    ),
  ),
  (
    name: 'commander',
    download: PinnedDownload(
      'commander 2.20.3',
      '$_npm/commander/-/commander-2.20.3.tgz',
      '3c02903de017a98d4dc3fe2bed4900beb0d04cf7b679dca0915fd8c759652b55',
    ),
  ),
  (
    name: 'buffer-from',
    download: PinnedDownload(
      'buffer-from 1.1.2',
      '$_npm/buffer-from/-/buffer-from-1.1.2.tgz',
      '9c2b03d59eca8f463a1927e07273ddaa87785fe3f61626c42b005540e962e343',
    ),
  ),
  (
    name: 'source-map',
    download: PinnedDownload(
      'source-map 0.6.1',
      '$_npm/source-map/-/source-map-0.6.1.tgz',
      'bdbca10d17ff5a5802d5acfc7b2f22f9f9bf587632a95650d3c5f513c7092b86',
    ),
  ),
  (
    name: 'source-map-support',
    download: PinnedDownload(
      'source-map-support 0.5.21',
      '$_npm/source-map-support/-/source-map-support-0.5.21.tgz',
      '5d9b04ef3e6824fdcf91cfcc03ab427fae486bc6859735805593f51b3554f636',
    ),
  ),
  (
    name: '@jridgewell/gen-mapping',
    download: PinnedDownload(
      '@jridgewell/gen-mapping 0.3.13',
      '$_npm/@jridgewell/gen-mapping/-/gen-mapping-0.3.13.tgz',
      'bc16f658c1f6d63e0c8738ab881d03f49f1955d8f853cdcb8f7d315cf62f0082',
    ),
  ),
  (
    name: '@jridgewell/resolve-uri',
    download: PinnedDownload(
      '@jridgewell/resolve-uri 3.1.3',
      '$_npm/@jridgewell/resolve-uri/-/resolve-uri-3.1.3.tgz',
      '09e2fd7a6d33bac00b0f2d8a40701c941fcc25c968be108568650f6a06b8fb22',
    ),
  ),
  (
    name: '@jridgewell/source-map',
    download: PinnedDownload(
      '@jridgewell/source-map 0.3.11',
      '$_npm/@jridgewell/source-map/-/source-map-0.3.11.tgz',
      '002115a6e70a202b154333b911f30575aa0164e865a83fb1c766047a579d3ce5',
    ),
  ),
  (
    name: '@jridgewell/sourcemap-codec',
    download: PinnedDownload(
      '@jridgewell/sourcemap-codec 1.6.0',
      '$_npm/@jridgewell/sourcemap-codec/-/sourcemap-codec-1.6.0.tgz',
      'f30a35f6af8c347d01b8ff2f8662272f7d986cf21b916704d86c249a90b97e25',
    ),
  ),
  (
    name: '@jridgewell/trace-mapping',
    download: PinnedDownload(
      '@jridgewell/trace-mapping 0.3.31',
      '$_npm/@jridgewell/trace-mapping/-/trace-mapping-0.3.31.tgz',
      'c64c71a119630d5abe8246889edf334b2ca9ddad094e20d623332956b1453ccf',
    ),
  ),
];

const _npm = 'https://registry.npmjs.org';

/// Every download the build takes.
final webSodiumDownloads = [
  emscripten,
  node,
  bun,
  for (final package in terserPackages) package.download,
];

/// The recipe's targets built first: the sumo build's Emscripten output
/// with libsodium.js's pre and post, and its wrappers.
const sodiumModules = (
  sumo: 'dist/modules-sumo/libsodium-sumo.js',
  wrappers: 'dist/modules-sumo/libsodium-wrappers.js',
);

/// terser's arguments in the recipe (`TERSIFY`), for [file].
List<String> terserArguments(String terser, String file) => [
  terser,
  '--mangle',
  '--compress',
  'drop_console=true,passes=3',
  '--',
  file,
];

/// What the recipe's browser file is made of [sumo] and [wrappers], each
/// tersified already: the two concatenated with the wrappers' require of
/// the module replaced, as the recipe does (`$(BROWSERS_SUMO_DIR)/sodium.js`),
/// then tersified again. The release's file was made so, its modules
/// packed in place by an earlier `make pack`; so ours is.
String browserSource(String sumo, String wrappers) =>
    '$sumo$wrappers'.replaceAll('require("libsodium-sumo")', 'exports');

/// Emscripten's configuration for its unpacked [root] and [nodeExecutable].
String emscriptenConfig({
  required String root,
  required String nodeExecutable,
}) =>
    '''
NODE_JS = '$nodeExecutable'
LLVM_ROOT = '$root/bin'
BINARYEN_ROOT = '$root'
''';
