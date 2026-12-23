import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';

import '../../../support/memory_studyset_tab_store.dart';

void main() {
  late StoredDocument file;

  setUp(() {
    file = MemoryDocumentShelf().document('studyset_tabs.json');
  });

  test('keeps the tab each studyset was left on, in a document that a new '
      'session reads again', () async {
    final tabs = StudysetTabs(DocumentStudysetTabStore(file));
    await tabs.open();
    expect(tabs.of('japanese'), isNull);

    await tabs.keep('japanese', 'paths');
    await tabs.keep('spanish', 'notes');
    await tabs.keep('japanese', 'flashcards');

    final later = StudysetTabs(DocumentStudysetTabStore(file));
    await later.open();
    expect(later.of('japanese'), 'flashcards');
    expect(later.of('spanish'), 'notes');
  });

  test('reads an unreadable document as no tabs kept', () async {
    await file.write('{not json');
    final tabs = StudysetTabs(DocumentStudysetTabStore(file));
    await tabs.open();

    expect(tabs.of('japanese'), isNull);
  });

  test('writes only when the tab changes', () async {
    final kept = {'japanese': 'paths'};
    final store = MemoryStudysetTabStore(kept);
    final tabs = StudysetTabs(store);
    await tabs.open();

    await tabs.keep('japanese', 'paths');
    expect(store.kept, same(kept));
    await tabs.keep('japanese', 'notes');
    expect(store.kept, {'japanese': 'notes'});
  });
}
