import 'dart:io';

import 'package:test/test.dart';

/// Where people are sent for the source code, wherever an app names it: the
/// project's own address, redirected to the repository on GitHub, so that a
/// move of the code moves no link already given out.
const sourceCode = 'https://code.halky.one/halkyon-days/halkyon';

const apps = ['enhydra', 'halkyon', 'myrmex', 'taygete'];

void main() {
  test("every server sends its instance's people to the source code there", () {
    final bases = {
      'enhydra':
          'apps/enhydra/halkyone_enhydra_server/lib/src/enhydra_base.dart',
      'halkyon':
          'apps/halkyon/halkyone_halkyon_server/lib/src/auth/halkyon_base.dart',
      'myrmex': 'apps/myrmex/halkyone_myrmex_server/lib/src/myrmex_base.dart',
      'taygete':
          'apps/taygete/halkyone_taygete_server/lib/src/taygete_base.dart',
    };
    expect(bases.keys, unorderedEquals(apps));
    for (final path in bases.values) {
      expect(
        File(path).readAsStringSync(),
        contains("const upstreamSourceCodeUrl = '$sourceCode';"),
        reason: path,
      );
    }
  });

  test('every snap and every F-Droid listing names it', () {
    for (final app in apps) {
      expect(
        File('apps/$app/snap/snapcraft.yaml').readAsLinesSync(),
        contains('source-code: $sourceCode'),
        reason: app,
      );
      expect(
        File('tool/release/fdroid/metadata/one.halky.$app.yml')
            .readAsLinesSync(),
        contains('SourceCode: $sourceCode'),
        reason: app,
      );
    }
  });

  test("and so do the VS Code extension and the curator's alphabets", () {
    expect(
      File('extensions/vscode/package.json').readAsStringSync(),
      contains('"url": "$sourceCode.git"'),
    );
    expect(
      File(
        'apps/halkyon/halkyone_halkyon_curator/lib/src/sources/alphabets.dart',
      ).readAsStringSync(),
      contains("url: '$sourceCode',"),
    );
  });
}
