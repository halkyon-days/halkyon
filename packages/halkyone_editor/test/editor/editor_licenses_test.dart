import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("highlight.js's notice is in the licence list, whose grammars "
      'code is coloured by', () async {
    registerEditorLicenses();

    final entries = await LicenseRegistry.licenses
        .where((entry) => entry.packages.contains('highlight.js'))
        .toList();

    expect(entries, hasLength(1));
    expect(
      entries.single.paragraphs.map((paragraph) => paragraph.text).join(' '),
      contains('Ivan Sagalaev'),
    );
  });
}
