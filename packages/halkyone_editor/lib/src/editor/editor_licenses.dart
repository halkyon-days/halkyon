import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds highlight.js's licence to the app's licence list: code is coloured
/// by its grammars, and `re_highlight`, their Dart, carries its own notice
/// alone (Halkyon's ADR 0062, D8).
void registerEditorLicenses() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(
    const ['highlight.js'],
    await rootBundle.loadString(
      'packages/halkyone_editor/assets/LICENSE-highlightjs.txt',
    ),
  );
});
