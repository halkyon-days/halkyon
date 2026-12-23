// Halkyon's extension for VS Code as it is packed (Halkyon's ADR 0082, D10):
// its manifest against its code, and the compiled module run in an editor's
// own Node, as only there what dart2js makes of it shows.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../tool/src/vscode_extension.dart';

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

/// A Node to run the module in: one installed, or an editor's, which is one
/// when it is asked to be.
String? _node() {
  for (final place in [
    for (final folder in (Platform.environment['PATH'] ?? '').split(':'))
      '$folder/node',
    '/Applications/VSCodium.app/Contents/MacOS/VSCodium',
    '/Applications/Visual Studio Code.app/Contents/MacOS/Code',
  ]) {
    if (File(place).existsSync()) {
      return place;
    }
  }
  return null;
}

void main() {
  final package = _json(extensionFiles['package.json']!);
  final english = _json(extensionFiles['package.nls.json']!);
  final german = _json(extensionFiles['package.nls.de.json']!);

  test('every file it is packed with is there', () {
    for (final path in extensionFiles.values) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('every text its manifest names is there, in both languages', () {
    final named = {
      for (final match in RegExp(
        '"%([^%"]+)%"',
      ).allMatches(File(extensionFiles['package.json']!).readAsStringSync()))
        match[1],
    };
    expect(english.keys.toSet(), named);
    expect(german.keys.toSet(), named);
  });

  test("its version is its package's", () {
    expect(
      File('$extensionFolder/pubspec.yaml').readAsStringSync(),
      contains('\nversion: ${package['version']}\n'),
    );
  });

  test("the app's card names its command as the palette does", () {
    final command =
        '${'Halkyon'}: ${english['command.pair']}'; // category: title
    for (final language in ['en', 'de']) {
      final texts = _json(
        'apps/halkyon/halkyone_halkyon_flutter/lib/l10n/app_$language.arb',
      );
      expect(texts['practiceLinkPairHow'], contains(command));
    }
    expect('Halkyon: ${german['command.pair']}', startsWith(command));
  });

  test('the VSIX says what it is, what it holds escaped', () {
    final manifest = vsixManifest({
      ...package,
      'displayName': 'A & <B>',
    }, english);
    expect(manifest, contains('Id="halkyon" Version="${package['version']}"'));
    expect(manifest, contains('A &amp; &lt;B&gt;'));
    expect(manifest, contains(english['description']));
    for (final name in extensionFiles.keys) {
      expect(
        vsixContentTypes,
        contains('Extension=".${name.split('.').last}"'),
      );
    }
  });

  test('runs in an editor: its panel shows, a code is refused where no Halkyon '
      'is, and nothing is left on the global object', () async {
    final folder = Directory.systemTemp.createTempSync('halkyon_vscode');
    addTearDown(() => folder.deleteSync(recursive: true));
    final compiled = '${folder.path}/extension.dart.js';
    final compile = await Process.run(
      Platform.resolvedExecutable,
      extensionCompile(compiled),
    );
    expect(compile.exitCode, 0, reason: '${compile.stdout}');
    File('${folder.path}/extension.js')
        .writeAsStringSync(extensionModule(File(compiled).readAsStringSync()));
    final node = _node();
    if (node == null) {
      markTestSkipped('no Node and no editor here: compiled, not run');
      return;
    }
    final run = await Process.run(
      node,
      ['$extensionFolder/test/support/run_extension.js', folder.path],
      environment: {'ELECTRON_RUN_AS_NODE': '1', 'HOME': folder.path},
    );
    expect(run.exitCode, 0, reason: '${run.stdout}${run.stderr}');
    expect(run.stdout, contains('all well'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
