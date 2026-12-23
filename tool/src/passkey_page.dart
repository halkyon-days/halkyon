// The passkey page's build (Halkyon's ADR 0077, D6), shared by
// tool/passkey_page.dart and held to the servers' images by the root's tests.

/// Where the tool compiles the page's script to, before copying it beside each
/// host ([passkeyPageHostScripts]): the root's `build/`, never committed.
const passkeyPageScript = 'build/passkey_page/page.js';

/// The script beside each Serverpod host, which serves it from its folder
/// (base_server's `passkeyPageScriptPath`; ADR 0084, D15).
const passkeyPageHostScripts = [
  'apps/enhydra/halkyone_enhydra_server/web/passkey/page.js',
  'apps/halkyon/halkyone_halkyon_server/web/passkey/page.js',
  'apps/myrmex/halkyone_myrmex_server/web/passkey/page.js',
  'apps/taygete/halkyone_taygete_server/web/passkey/page.js',
];

/// `dart` arguments compiling the page's script, as the web workers'
/// (dart2js at `-O2`, keeping the type checks; no source maps).
const passkeyPageCompile = [
  'compile',
  'js',
  'packages/halkyone_passkey_page/web/main.dart',
  '-o',
  passkeyPageScript,
  '-O2',
  '--no-source-maps',
];
