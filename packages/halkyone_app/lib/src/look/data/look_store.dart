import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_app/src/look/model/look.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// Where a device keeps its look of the app.
abstract interface class LookStore() {
  /// The look kept; the device's (`Look()`) when none is, or it can't be
  /// read.
  Future<Look> read();

  /// Keeps [look] in place of the one kept before.
  Future<void> write(Look look);
}

/// Keeps it as JSON in [_document], on the device's shelf: it is the
/// device's, not a person's, and is read before anyone signs in. What can't
/// be read, a damaged document or a value this version doesn't know, falls
/// back to what the device does.
class DocumentLookStore(final StoredDocument _document) implements LookStore {
  @override
  Future<Look> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return const Look();
      }
      final json = jsonDecode(text);
      if (json is! Map<String, Object?>) {
        return const Look();
      }
      return Look(
        appearance:
            Appearance.values.asNameMap()[json['appearance']] ??
            Appearance.device,
        language: switch (json['language']) {
          final String tag => tag,
          _ => null,
        },
        sidebarOpen: json['sidebar'] == true,
        foldedSidebarSections: {
          if (json['sidebarFolded'] case final List<Object?> sections)
            ...sections.whereType<String>(),
        },
        readingTypeface:
            ReadingTypeface.values.asNameMap()[json['typeface']] ??
            ReadingTypeface.noto,
        widerSpacing: json['widerSpacing'] == true,
      );
    } on DocumentStorageException {
      return const Look();
    } on FormatException catch (error) {
      log('The look is unreadable', name: 'Look', error: error);
      return const Look();
    }
  }

  @override
  Future<void> write(Look look) => _document.write(
    jsonEncode({
      'appearance': look.appearance.name,
      'language': ?look.language,
      if (look.sidebarOpen) 'sidebar': true,
      if (look.foldedSidebarSections.isNotEmpty)
        'sidebarFolded': [...look.foldedSidebarSections],
      if (look.readingTypeface != ReadingTypeface.noto)
        'typeface': look.readingTypeface.name,
      if (look.widerSpacing) 'widerSpacing': true,
    }),
  );
}
