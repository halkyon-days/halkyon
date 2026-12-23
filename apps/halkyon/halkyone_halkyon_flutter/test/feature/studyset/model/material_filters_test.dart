import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/model/material_filters.dart';

/// Notes narrow by tag, paths by tag and progress (the developer's, 19 Dec
/// 2026).
void main() {
  Tag tag(String id) => Tag(id: id, name: id, colorName: 'blue');
  final tagging = Tagging(
    [tag('grammar'), tag('verbs'), tag('unused')],
    const {},
    {
      'note-a': {'grammar'},
      'note-b': {'grammar', 'verbs'},
    },
    {
      'path-a': {'verbs'},
    },
  );
  const progress = (started: {'path-a', 'path-b'}, completed: {'path-b'});

  test('nothing chosen shows everything', () {
    final filters = MaterialFilters(tagging: tagging);
    expect(filters.showsNote('note-c'), isTrue);
    expect(filters.showsPath('path-c', progress), isTrue);
    expect(filters.notesNarrowing, 0);
    expect(filters.pathsNarrowing, 0);
  });

  test('a tag shows the notes that have it', () {
    final filters = MaterialFilters(tagging: tagging, noteTag: 'verbs');
    expect(filters.showsNote('note-a'), isFalse);
    expect(filters.showsNote('note-b'), isTrue);
    expect(filters.notesNarrowing, 1);
  });

  test("the tags offered are those of the list's notes alone", () {
    final filters = MaterialFilters(tagging: tagging);
    expect(filters.tagsOfNotes(['note-a']).map((tag) => tag.id), [
      'grammar',
    ]);
    expect(filters.tagsOfPaths(['path-a', 'path-b']).map((tag) => tag.id), [
      'verbs',
    ]);
  });

  test('paths narrow by their progress, any of those chosen, and by tag', () {
    final underWay = MaterialFilters(
      tagging: tagging,
      pathProgress: {PathProgress.underWay},
    );
    expect(underWay.showsPath('path-a', progress), isTrue);
    expect(underWay.showsPath('path-b', progress), isFalse);
    expect(underWay.showsPath('path-c', progress), isFalse);

    final notDone = MaterialFilters(
      tagging: tagging,
      pathProgress: {PathProgress.notStarted, PathProgress.underWay},
      pathTag: 'verbs',
    );
    expect(notDone.showsPath('path-a', progress), isTrue);
    expect(notDone.showsPath('path-c', progress), isFalse);
    expect(notDone.pathsNarrowing, 3);
  });

  test('progress is worked out from what is started and completed', () {
    expect(PathProgress.of('path-a', progress), PathProgress.underWay);
    expect(PathProgress.of('path-b', progress), PathProgress.done);
    expect(PathProgress.of('path-c', progress), PathProgress.notStarted);
  });
}
