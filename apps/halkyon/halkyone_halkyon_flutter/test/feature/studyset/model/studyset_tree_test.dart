import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';

Studyset studyset(
  String id, {
  String? parent,
  String position = 'a0',
  DateTime? archivedAt,
  bool private = false,
}) => Studyset(
  id: id,
  content: StudysetContent.titled(id),
  parentId: parent,
  position: position,
  archivedAt: archivedAt,
  isPrivate: private,
);

Iterable<String> ids(List<Studyset> studysets) =>
    studysets.map((studyset) => studyset.id);

void main() {
  test('the top level holds the studysets without a parent, in their '
      'order', () {
    final all = [
      studyset('japanese'),
      studyset('kana', parent: 'japanese'),
      studyset('german'),
    ];

    expect(ids(topLevel(all)), ['japanese', 'german']);
  });

  test('a studyset whose parent is gone shows at the top level, with what '
      'is inside it', () {
    final all = [
      studyset('kana', parent: 'deleted'),
      studyset('hiragana', parent: 'kana'),
    ];

    expect(ids(topLevel(all)), ['kana']);
  });

  test('studysets moved into each other show at the top level; what is '
      'inside them stays inside', () {
    // Two devices moved a into b and b into a at once.
    final all = [
      studyset('a', parent: 'b'),
      studyset('b', parent: 'a'),
      studyset('c', parent: 'a'),
    ];

    expect(ids(topLevel(all)), ['a', 'b']);
  });

  group('the children of a studyset', () {
    test('come in their order; ties go by id', () {
      final all = [
        studyset('japanese'),
        studyset('kanji', parent: 'japanese', position: 'a2'),
        studyset('kana', parent: 'japanese', position: 'a1'),
        studyset('grammar', parent: 'japanese', position: 'a1'),
        studyset('german'),
      ];

      expect(ids(childrenOf('japanese', all)), ['grammar', 'kana', 'kanji']);
    });
  });

  group('the subtree of a studyset', () {
    test('is the studyset, then each child with its own subtree, in '
        'order', () {
      final all = [
        studyset('japanese'),
        studyset('kana', parent: 'japanese', position: 'a1'),
        studyset('hiragana', parent: 'kana', position: 'a1'),
        studyset('katakana', parent: 'kana', position: 'a2'),
        studyset('kanji', parent: 'japanese', position: 'a2'),
        studyset('german'),
      ];

      expect(subtreeOf('japanese', all), [
        'japanese',
        'kana',
        'hiragana',
        'katakana',
        'kanji',
      ]);
    });

    test('ends where studysets were moved into each other', () {
      final all = [
        studyset('a', parent: 'b'),
        studyset('b', parent: 'a'),
        studyset('c', parent: 'a'),
      ];

      expect(subtreeOf('a', all), ['a', 'b', 'c']);
    });
  });

  group('the ancestors of a studyset', () {
    test('lead from the top level down to its parent', () {
      final all = [
        studyset('japanese'),
        studyset('kana', parent: 'japanese'),
        studyset('hiragana', parent: 'kana'),
      ];

      expect(ids(ancestorsOf('hiragana', all)), ['japanese', 'kana']);
      expect(ancestorsOf('japanese', all), isEmpty);
    });

    test('start at a studyset that shows at the top level for a missing '
        'parent or a cycle', () {
      final all = [
        studyset('kana', parent: 'deleted'),
        studyset('hiragana', parent: 'kana'),
        studyset('a', parent: 'b'),
        studyset('b', parent: 'a'),
        studyset('c', parent: 'a'),
      ];

      expect(ids(ancestorsOf('hiragana', all)), ['kana']);
      expect(ids(ancestorsOf('c', all)), ['a']);
      expect(ancestorsOf('a', all), isEmpty);
    });
  });

  test('a private studyset is private by its tree, or by itself where it '
      'is a topic in a readable one (ADR 0019)', () {
    final all = [
      studyset('japanese', private: true),
      studyset('kana', parent: 'japanese', private: true),
      studyset('german'),
      studyset('verbs', parent: 'german', private: true),
      studyset('strong', parent: 'verbs', private: true),
      studyset('a', parent: 'b', private: true),
      studyset('b', parent: 'a', private: true),
    ];

    expect(privateTopOf('kana', all), 'japanese');
    expect(privateTopOf('japanese', all), 'japanese');
    expect(privateTopOf('strong', all), 'verbs');
    expect(privateTopOf('german', all), isNull);
    expect(privateTopOf('missing', all), isNull);
    expect(privateTopOf('b', all), anyOf('a', 'b'), reason: 'a cycle ends');
  });

  group('what a session on a studyset studies', () {
    test('is its subtree in tree order, without archived studysets and '
        'what is inside them', () {
      final archived = DateTime.utc(2026, 10);
      final all = [
        studyset('japanese'),
        studyset('kana', parent: 'japanese', position: 'a1'),
        studyset('hiragana', parent: 'kana'),
        studyset(
          'kanji',
          parent: 'japanese',
          position: 'a2',
          archivedAt: archived,
        ),
        studyset('jouyou', parent: 'kanji'),
      ];

      expect(studiedIn('japanese', all), ['japanese', 'kana', 'hiragana']);
      expect(studiedIn('kanji', all), isEmpty);
    });
  });

  test('a studyset without a colour of its own takes the nearest one above '
      'it', () {
    Studyset coloured(String id, String? color, {String? parent}) => Studyset(
      id: id,
      content: StudysetContent(
        title: id,
        description: RichContent.empty(),
        colorName: color,
      ),
      parentId: parent,
    );
    final all = [
      coloured('japanese', 'fern'),
      coloured('kana', null, parent: 'japanese'),
      coloured('hiragana', null, parent: 'kana'),
      coloured('kanji', 'plum', parent: 'japanese'),
      coloured('german', null),
    ];

    expect(colorNameOf('hiragana', all), 'fern');
    expect(colorNameOf('kanji', all), 'plum');
    expect(colorNameOf('german', all), isNull);
  });

  test("a studyset's subject is its top studyset's, which alone has one "
      "(the developer's decision of 10 Nov 2026)", () {
    Studyset of(String id, {String? subject, String? parent}) => Studyset(
      id: id,
      content: StudysetContent(
        title: id,
        description: RichContent.empty(),
        subject: subject,
      ),
      parentId: parent,
    );
    final all = [
      of('japanese', subject: 'languages'),
      of('kana', parent: 'japanese'),
      // Left from an import: a sub-studyset's own subject counts for nothing.
      of('hiragana', subject: 'music', parent: 'kana'),
      of('origami', subject: 'paper-folding'),
      of('notes'),
    ];

    expect(subjectOf('hiragana', all), Subject.languages);
    expect(subjectOf('japanese', all), Subject.languages);
    expect(subjectOf('origami', all), isNull, reason: 'one of a newer app');
    expect(subjectOf('notes', all), isNull);
  });

  test('a studyset without languages of its own takes those of the nearest '
      'studyset above it that gives any, both together', () {
    Studyset speaking(
      String id, {
      String? front,
      String? back,
      String? parent,
    }) => Studyset(
      id: id,
      content: StudysetContent(
        title: id,
        description: RichContent.empty(),
        frontLanguage: front,
        backLanguage: back,
      ),
      parentId: parent,
    );
    final all = [
      speaking('japanese', front: 'ja', back: 'en'),
      speaking('kana', parent: 'japanese'),
      speaking('hiragana', parent: 'kana'),
      // Its own front, and no back: the inherited back doesn't join it.
      speaking('kanji', front: 'ja', parent: 'japanese'),
      speaking('german'),
    ];

    expect(languagesOf('hiragana', all), (front: 'ja', back: 'en'));
    expect(languagesOf('kanji', all), (front: 'ja', back: null));
    expect(languagesOf('german', all), (front: null, back: null));
  });

  test(
    'a studyset without a code language of its own takes that of the '
    "nearest studyset above it that has one (the developer's, 3 Dec 2026)",
    () {
      Studyset coding(String id, {String? language, String? parent}) =>
          Studyset(
            id: id,
            content: StudysetContent(
              title: id,
              description: RichContent.empty(),
              codeLanguage: language,
            ),
            parentId: parent,
          );
      final all = [
        coding('go', language: 'go'),
        coding('basics', parent: 'go'),
        coding('types', parent: 'basics'),
        coding('tooling', language: 'bash', parent: 'go'),
        coding('scripts', parent: 'tooling'),
        coding('german'),
      ];

      expect(studysetCodeLanguage('types', all), 'go');
      expect(studysetCodeLanguage('go', all), 'go');
      expect(studysetCodeLanguage('scripts', all), 'bash');
      expect(studysetCodeLanguage('german', all), isNull);
      expect(studysetCodeLanguage('gone', all), isNull);
    },
  );
}
