/// What a release makes of an app's web build (Halkyon's ADR 0046, D8, D18).
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// The name of the build's list of files, served with it.
const buildListFile = 'build.sha256';

/// The build's list of files: each file's SHA-256 and path, relative to the
/// build's folder and sorted by it, as `sha256sum` writes and checks them
/// (`sha256sum -c build.sha256` in the served folder).
String buildList(Map<String, String> digestsByPath) {
  final paths = digestsByPath.keys.toList()..sort();
  return [for (final path in paths) '${digestsByPath[path]}  $path\n'].join();
}

/// The build's hash (D2): the SHA-256 of its [list], which About shows and
/// the release's notes publish.
String buildHash(String list) => sha256.convert(utf8.encode(list)).toString();

/// What of the built [paths] (relative to the build's folder) a release
/// leaves out: the Dart sources of the web workers, which Flutter copies from
/// `web/` with everything else there (their builds are served instead), and
/// source maps (the database worker's), as the page is built without.
List<String> leftOutOfBuild(List<String> paths) => [
  for (final path in paths)
    if (!path.contains('/') &&
        const {'.dart', '.map'}.contains(p.extension(path)))
      path,
];

/// The path of the font manifest in a Flutter web build, relative to it.
const fontManifestFile = 'assets/FontManifest.json';

/// The build's font [manifest] without the [families] the app loads itself
/// once text needs them, or never uses (D20): the page fetches every font the
/// manifest names before it shows anything. A family missing from it fails the
/// release, as one renamed in the pubspec alone would quietly be fetched at
/// start again.
String fontManifestWithout(String manifest, List<String> families) {
  if (families.isEmpty) {
    return manifest;
  }
  final fonts = (jsonDecode(manifest) as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final named = {for (final font in fonts) font['family']};
  final missing = families.where((family) => !named.contains(family));
  if (missing.isNotEmpty) {
    throw StateError(
      "The font manifest names no ${missing.join(', ')}, which the web app "
      'leaves out.',
    );
  }
  return jsonEncode([
    for (final font in fonts)
      if (!families.contains(font['family'])) font,
  ]);
}
