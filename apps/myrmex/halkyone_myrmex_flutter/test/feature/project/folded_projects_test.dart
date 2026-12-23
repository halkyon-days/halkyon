import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/folded_projects.dart';

/// Which projects' sub-projects are folded away, kept per device (the
/// developer's decision of 10 Nov 2026), in Browse and the sidebar alike.
void main() {
  late StoredDocument document;

  setUp(
    () => document = MemoryDocumentShelf().document('folded_projects.json'),
  );

  test('nothing is folded at first', () async {
    final folded = await FoldedProjects.open(document);

    expect(folded.isFolded('school'), isFalse);
  });

  test('a fold is kept for the next start, an unfold too', () async {
    final folded = await FoldedProjects.open(document);
    var told = 0;
    folded.addListener(() => told++);

    await folded.toggle('school');
    await folded.toggle('home');
    await folded.toggle('home');

    expect(told, 3);
    final again = await FoldedProjects.open(document);
    expect(again.isFolded('school'), isTrue);
    expect(again.isFolded('home'), isFalse);
  });

  test('a damaged document folds nothing', () async {
    await document.write('{"school": ');

    expect((await FoldedProjects.open(document)).isFolded('school'), isFalse);
  });

  test('without a document it folds for this session alone', () async {
    final folded = FoldedProjects();
    await folded.toggle('school');

    expect(folded.isFolded('school'), isTrue);
  });
}
