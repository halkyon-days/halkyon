/// The reading companion's manifests (Halkyon's ADR 0047): one source,
/// written for each browser as the build makes it (D1).
library;

/// What a build of the companion is made with.
class CompanionBuild({
  /// The app's version as its pubspec gives it (`0.24.0+30`); the build
  /// number is left out, as a manifest's version is numbers and dots.
  required final String version,

  /// The build's instance (`SERVER_URL`), reached as installed (D12).
  required final Uri instance,

  /// The public key fixing the Chromium ID (D11), base64 DER, as the
  /// manifest's `key` takes it ([chromiumPublicKey], as `tool/companion.dart`
  /// builds it); without one, Chromium names the extension by its folder's
  /// path.
  final String? chromiumKey,
});

/// Firefox's ID (D11).
const firefoxId = 'companion@halkyon.li';

/// The public key fixing the Chromium ID (D11), base64 DER, made on
/// 20 Nov 2026; its private half is kept in Proton Pass (vault *Infra ·
/// Signing*), for the Chrome Web Store. It gives the ID
/// `fgdgbnpfnlbaihlkcbhleecpegbhccje`, kept though no sign-in comes back
/// to it any more, so the extension is the same one there later (Halkyon's
/// ADR 0055, D9).
const chromiumPublicKey =
    'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAsgDbJaZFx6E+sotFzVVugx934Q6n'
    'j3IWzuN2i4UTPyF6n2EZQUGkEkwjYe8Dl8Ye43E6BNzE822q6yQjDkb/OEKqUj3gN/TUzBg'
    'MGfKrnceCmATsHkzc68YMozGCxU1TXSxtSOzETy005M06QB9NwJXnhXrx+fXEceaccl0EQz'
    'eWIWSAXRAmBmGLw9j0JGK6qk6fmQO2WosDXIXJrlEsdxywnixvM4ZL3TOg2q1bzZhLu+Ods'
    'ijjc2bYk/i0ftMLIhEP7Y67S89SEDpGJfXL1Rar5StttPAYBX2WRjvwWaQ3OozjsjKW17r2'
    'IhmtffXMTKoDd6fup0z00HxAOY9fmQIDAQAB';

/// What the companion asks for as any instance is chosen (D12): only from
/// the instance's own sidebar, within the click. Plain HTTP only on this
/// machine, as the app opens an instance (`Instance.isSecure`).
const optionalHostPermissions = [
  'https://*/*',
  'http://localhost/*',
  'http://127.0.0.1/*',
];

/// The manifest for Chrome and the browsers built on Chromium.
Map<String, Object?> chromiumManifest(CompanionBuild build) => {
  ..._common(build),
  'minimum_chrome_version': '119',
  'permissions': ['sidePanel', ..._permissions],
  'side_panel': {'default_path': 'index.html'},
  'background': {'service_worker': 'background.js'},
  'key': ?build.chromiumKey,
};

/// The manifest for Firefox.
Map<String, Object?> firefoxManifest(CompanionBuild build) => {
  ..._common(build),
  'permissions': _permissions,
  'sidebar_action': {
    'default_panel': 'index.html',
    'default_title': 'Halkyon',
    'open_at_install': false,
  },
  'background': {
    'scripts': ['background.js'],
  },
  'browser_specific_settings': {
    'gecko': {'id': firefoxId, 'strict_min_version': '131.0'},
  },
};

/// The host permission reaching [instance]: its scheme and host, without a
/// port, which Firefox would take as not matching and so not lift CORS for
/// (ADR 0047, step 2a's spike); a port is matched by any pattern without.
String hostPermissionOf(Uri instance) {
  if (instance.scheme != 'https' && instance.scheme != 'http') {
    throw ArgumentError.value(instance, 'instance', 'Not an http(s) address');
  }
  return '${instance.scheme}://${instance.host.toLowerCase()}/*';
}

/// What both browsers' builds ask for, none of which the browser asks the
/// person about at install: keeping what the sidebar stores, the
/// right-click menu on selected text and the session storage handing it to
/// the sidebar (step 4a). Never `tabs`: no page is read unasked (D4).
const _permissions = ['unlimitedStorage', 'contextMenus', 'storage'];

Map<String, Object?> _common(CompanionBuild build) => {
  'manifest_version': 3,
  'name': 'Halkyon',
  'version': _manifestVersion(build.version),
  'action': {'default_title': 'Halkyon'},
  'host_permissions': [hostPermissionOf(build.instance)],
  'optional_host_permissions': optionalHostPermissions,
  // The sidebar is the bundled page: Flutter's engine loads as WebAssembly,
  // nothing from elsewhere (the builds pass --no-web-resources-cdn).
  'content_security_policy': {
    'extension_pages':
        "script-src 'self' 'wasm-unsafe-eval'; object-src 'self'",
  },
};

final _threeNumbers = RegExp(r'^(\d+)\.(\d+)\.(\d+)(\+\d+)?$');

String _manifestVersion(String version) {
  final match = _threeNumbers.firstMatch(version);
  if (match == null) {
    throw ArgumentError.value(version, 'version', 'Not three numbers');
  }
  return '${match[1]}.${match[2]}.${match[3]}';
}
