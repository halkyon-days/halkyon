import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// Where the device keeps the tab each of the person's studysets was left
/// on.
abstract interface class StudysetTabStore() {
  /// The tabs kept, by studyset id; none when nothing is or it can't be
  /// read.
  Future<Map<String, String>> read();

  /// Keeps [tabs].
  Future<void> write(Map<String, String> tabs);
}

/// [StudysetTabStore] as a JSON document on the person's shelf
/// (`studyset_tabs.json`); one that can't be read counts as no tabs kept.
class DocumentStudysetTabStore(final StoredDocument _document)
    implements StudysetTabStore {
  @override
  Future<Map<String, String>> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return const {};
      }
      final json = jsonDecode(text) as Map;
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if ((key, value) case (final String id, final String tab)) id: tab,
      };
    } on Object catch (error) {
      log(
        "The studysets' tabs are unreadable",
        name: 'Studyset',
        error: error,
      );
      return const {};
    }
  }

  @override
  Future<void> write(Map<String, String> tabs) =>
      _document.write(jsonEncode(tabs));
}

/// The tab each of the person's studysets was left on, on this device
/// (decided 2026-10-11), so a studyset opens again where it was left rather
/// than choosing anew each time: read once as the person's data opens,
/// kept as tabs are shown. A tab is kept by its name; one the app no longer
/// has reads as none.
class StudysetTabs(final StudysetTabStore _store) {
  var _tabs = <String, String>{};

  /// Reads the tabs kept, before any studyset opens.
  Future<void> open() async => _tabs = {...await _store.read()};

  /// The tab the studyset [studysetId] was left on; null if it never opened
  /// here.
  String? of(String studysetId) => _tabs[studysetId];

  /// Keeps [tab] as the one the studyset [studysetId] was left on; done once
  /// it is written.
  Future<void> keep(String studysetId, String tab) async {
    if (_tabs[studysetId] == tab) {
      return;
    }
    _tabs = {..._tabs, studysetId: tab};
    await _store.write(_tabs);
  }
}
