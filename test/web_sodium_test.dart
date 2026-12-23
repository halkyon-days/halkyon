import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../tool/src/web_sodium.dart';

/// sodium.js, built from source as libsodium.js builds its release
/// (ADR 0046, D16).
void main() {
  test("is the file the lock's sodium pins, at the commit it takes it "
      'from', () {
    final lock = loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap;
    final packages = lock['packages'] as YamlMap;
    expect((packages['sodium'] as YamlMap)['version'], sodiumPackageVersion);

    // The package's own pins, where pub keeps it.
    final config = jsonDecode(
      File(p.join('.dart_tool', 'package_config.json')).readAsStringSync(),
    ) as Map<String, Object?>;
    final sodium = (config['packages']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .singleWhere((package) => package['name'] == 'sodium');
    // A relative root is relative to the configuration's own folder.
    final rootUri = '${sodium['rootUri']! as String}/';
    final constants = File.fromUri(
      Directory('.dart_tool').absolute.uri
          .resolve(rootUri)
          .resolve('lib/src/hooks/constants.dart'),
    ).readAsStringSync();
    expect(constants, contains("jsRef: '${libsodiumJsSource.commit}'"));
    expect(
      RegExp(r"jsSumoDist = JsDistRef\([^)]*hash: '([0-9a-f]+)'")
          .firstMatch(constants)
          ?.group(1),
      sodiumJsSha512,
    );
  });

  test('every download is pinned by its SHA-256, over HTTPS', () {
    for (final download in webSodiumDownloads) {
      expect(download.url, startsWith('https://'), reason: download.name);
      expect(
        download.sha256,
        matches(RegExp(r'^[0-9a-f]{64}$')),
        reason: download.name,
      );
    }
    expect(libsodiumJsSource.commit, matches(RegExp(r'^[0-9a-f]{40}$')));
    expect(
      libsodiumJsSource.libsodiumCommit,
      matches(RegExp(r'^[0-9a-f]{40}$')),
    );
  });

  test('every package terser requires is there, by its own name', () {
    for (final package in terserPackages) {
      final base = package.name.split('/').last;
      expect(
        package.download.url,
        endsWith(
          '/${package.name}/-/$base-${package.download.name.split(' ').last}.tgz',
        ),
        reason: package.name,
      );
    }
  });

  test('the browser file is the modules concatenated, the wrappers '
      "requiring the module's exports instead", () {
    expect(browserSource('a;', 'b=require("libsodium-sumo");'), 'a;b=exports;');
  });
}
