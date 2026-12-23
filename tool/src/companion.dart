/// What `tool/companion.dart` does that is worth a test (Halkyon's ADR 0047,
/// step 2e): the page's build and the background script put together with
/// each browser's manifest.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

// The manifests are pure Dart without dependencies, imported by path as the
// apps' release configurations are (src/release/apps.dart).
// ignore: avoid_relative_lib_imports, a dependency of the root's would reach the images (tool/workspace_only.sh keeps the root's), which hold none of Halkyon's app
import '../../apps/halkyon/halkyone_halkyon_companion/lib/companion_manifest.dart';
import 'release/web_build.dart';

/// Halkyon's app package, whose page the companion is.
const halkyonApp = 'apps/halkyon/halkyone_halkyon_flutter';

/// The companion's package, with its background script.
const companionPackage = 'apps/halkyon/halkyone_halkyon_companion';

/// The web app's manifest link, which the extension's page leaves out.
final _manifestLink = RegExp(r'\s*<link rel="manifest"[^>]*>');

/// The page's [index] without the web app's manifest: the extension's
/// `manifest.json` takes its place. A page without the link fails, as one
/// changed would otherwise go out unchecked.
String companionIndex(String index) {
  if (!_manifestLink.hasMatch(index)) {
    throw StateError(
      "index.html links no manifest.json: check the page's head",
    );
  }
  return index.replaceAll(_manifestLink, '');
}

/// What of the page's built [paths] the extension leaves out: what a web
/// release does (`leftOutOfBuild`), the web app's `manifest.json`, and
/// Flutter's service worker, which the page's loader starts nowhere (its
/// `flutter_bootstrap.js` names none) and an extension's page couldn't;
/// besides Wimp, which it takes only when asked to, the renderers' builds
/// the [browser] never loads, and the renderers' symbols, for debugging
/// (decided 20 Nov 2026). What the loader falls back to where WebGL is off
/// stays (21 Nov 2026): Skwasm needs WebGL, so the loader takes the page
/// compiled to JavaScript with CanvasKit there, which draws in software.
List<String> leftOutOfCompanion(
  List<String> paths,
  CompanionBrowser browser,
) => [
  ...leftOutOfBuild(paths),
  for (final path in paths)
    if (const {'manifest.json', 'flutter_service_worker.js'}.contains(path) ||
        path.endsWith('.symbols') ||
        (p.split(path).first == 'canvaskit' &&
            !browser.renderer.contains(path)))
      path,
];

/// The browsers the companion is built for, each named as its folder.
enum CompanionBrowser(
  /// The renderer's files the loader takes in this browser.
  final List<String> renderer,
) {
  /// Chrome and the browsers built on Chromium, which decode images and
  /// have Chromium's break iterator: Flutter's loader takes Skwasm there,
  /// and CanvasKit's Chromium build where WebGL is off.
  chromium([
    'canvaskit/skwasm.js',
    'canvaskit/skwasm.wasm',
    'canvaskit/chromium/canvaskit.js',
    'canvaskit/chromium/canvaskit.wasm',
  ]),

  /// Firefox, without Chromium's break iterator: the loader takes Skwasm's
  /// heavy build, which brings its own (checked 20 Nov 2026: Firefox drew
  /// nothing without it, Chrome its first start), and CanvasKit's plain
  /// build where WebGL is off (Firefox on the runner drew nothing without
  /// it, 21 Nov 2026, as would a Firefox set to protect its privacy).
  firefox([
    'canvaskit/skwasm_heavy.js',
    'canvaskit/skwasm_heavy.wasm',
    'canvaskit/canvaskit.js',
    'canvaskit/canvaskit.wasm',
  ]);

  /// What of the page's build the extension can't start without here: the
  /// page in WebAssembly, its loader, the page in JavaScript for a browser
  /// without WebGL, and the [renderer].
  List<String> get neededToStart => [
    'main.dart.wasm',
    'main.dart.mjs',
    'main.dart.js',
    ...renderer,
  ];
}

/// Halkyon's version, from its app's [pubspec].
String companionVersion(String pubspec) =>
    (loadYaml(pubspec) as YamlMap)['version'] as String;

/// Writes an extension's folder for each browser into [output], in place of
/// any there before: the [page]'s build, the [background] script, and the
/// browser's manifest for [instance] at [version], Chromium's with the
/// companion's public key fixing its ID (D11). Returns the folders by
/// browser.
Map<String, String> assembleCompanion({
  required String page,
  required String background,
  required String output,
  required String version,
  required Uri instance,
}) {
  final build = CompanionBuild(
    version: version,
    instance: instance,
    chromiumKey: chromiumPublicKey,
  );
  final files = [
    for (final file in Directory(page).listSync(recursive: true))
      // as the browsers' lists name them, with / on Windows too
      if (file is File)
        p.posix.joinAll(p.split(p.relative(file.path, from: page))),
  ];
  final missing = {
    for (final browser in CompanionBrowser.values)
      ...browser.neededToStart.where((path) => !files.contains(path)),
  };
  if (missing.isNotEmpty) {
    throw StateError(
      "The page's build has no ${missing.join(', ')}, without which the "
      "extension can't start: check Flutter's web build",
    );
  }
  const encoder = JsonEncoder.withIndent('  ');
  final folders = <String, String>{};
  for (final (browser, manifest) in [
    (CompanionBrowser.chromium, chromiumManifest(build)),
    (CompanionBrowser.firefox, firefoxManifest(build)),
  ]) {
    final leftOut = leftOutOfCompanion(files, browser).toSet();
    final folder = p.join(output, browser.name);
    final directory = Directory(folder);
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
    for (final path in files) {
      if (leftOut.contains(path)) {
        continue;
      }
      final target = File(p.join(folder, path))
        ..parent.createSync(recursive: true);
      if (path == 'index.html') {
        target.writeAsStringSync(
          companionIndex(File(p.join(page, path)).readAsStringSync()),
        );
      } else {
        File(p.join(page, path)).copySync(target.path);
      }
    }
    File(background).copySync(p.join(folder, 'background.js'));
    File(p.join(folder, 'manifest.json'))
        .writeAsStringSync('${encoder.convert(manifest)}\n');
    folders[browser.name] = folder;
  }
  return folders;
}
