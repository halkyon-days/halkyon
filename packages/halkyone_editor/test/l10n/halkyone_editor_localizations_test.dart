import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('each language speaks its own, American English only where it '
      'differs', () {
    final british = lookupHalkyonEditorLocalizations(
      const Locale('en', 'GB'),
    );
    final american = lookupHalkyonEditorLocalizations(
      const Locale('en', 'US'),
    );
    final german = lookupHalkyonEditorLocalizations(const Locale('de'));

    expect(british.formatAlignCenter, 'Centre');
    expect(american.formatAlignCenter, 'Center');
    expect(american.formatBold, british.formatBold);
    expect(german.formatBold, isNot(british.formatBold));
  });
}
