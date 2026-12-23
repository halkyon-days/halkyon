import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_lookups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

import '../../../support/fake_assistant_files.dart';

// What a model may look up, and only within the scope the person chose
// (ADR 0021, D7, D8, D11): read-only, on the device, never progress.

Studyset _studyset(
  String id,
  String title, {
  String? parent,
  String position = 'a0',
  bool private = false,
  bool locked = false,
  DateTime? archived,
}) => Studyset(
  id: id,
  content: StudysetContent(title: title, description: RichContent.empty()),
  parentId: parent,
  position: position,
  isPrivate: private,
  isLocked: locked,
  archivedAt: archived,
);

Card _card(
  String id,
  String front,
  String back, {
  List<String> hints = const [],
}) => Card(
  id: id,
  position: 'a0',
  content: CardContent(
    front: RichContent.plain(front),
    back: RichContent.plain(back),
    hints: [for (final hint in hints) RichContent.plain(hint)],
  ),
  heads: const {},
);

PdfSource _pdf(String id, String studysetId, String title, {int? pages}) =>
    PdfSource(
      id: id,
      studysetId: studysetId,
      content: PdfSourceContent(
        title: title,
        fileName: '$title.pdf',
        assetId: 'asset-$id',
        pageCount: pages,
      ),
    );

/// A block showing the person's image [assetId].
Map<String, Object?> _image(String assetId) => {
  'type': 'image',
  'data': {'url': 'asset:$assetId'},
};

Note _note(String id, String title, String body) => Note(
  id: id,
  position: 'a0',
  content: NoteContent(title: title, body: RichContent.plain(body)),
  heads: const {},
);

// Japanese, with Verbs inside it; Kanji, private, inside it too; Spanish
// beside them; Old, archived, inside Japanese; Locked, whose key isn't here.
final _studysets = [
  _studyset('ja', 'Japanese'),
  _studyset('verbs', 'Verbs', parent: 'ja'),
  _studyset('kanji', 'Kanji', parent: 'ja', position: 'a1', private: true),
  _studyset(
    'old',
    'Old',
    parent: 'ja',
    position: 'a2',
    archived: DateTime.utc(2026),
  ),
  _studyset('es', 'Spanish', position: 'a1'),
  _studyset('locked', 'Locked', position: 'a2', private: true, locked: true),
];

final _cards = {
  'ja': [_card('c-ja', 'こんにちは', 'Hello')],
  'verbs': [
    _card('c-suru', 'する', 'to do', hints: ['irregular']),
    _card('c-kuru', '来る', 'to come', hints: ['irregular']),
  ],
  'kanji': [_card('c-kanji', '日', 'sun, day')],
  'old': [_card('c-old', '古い', 'old (irregular?)')],
  'es': [_card('c-es', 'hacer', 'to do')],
  'locked': [_card('c-locked', 'secret', 'irregular')],
};

// A card of Verbs with two images, one on each side.
final _pictured = Card(
  id: 'c-pictured',
  position: 'a1',
  content: CardContent(
    front: RichContent({
      'document': {
        'type': 'page',
        'children': [
          {
            'type': 'paragraph',
            'data': {
              'delta': [
                {'insert': '食べる'},
              ],
            },
          },
          _image('img-eat'),
        ],
      },
    }),
    back: RichContent({
      'document': {
        'type': 'page',
        'children': [_image('img-bowl')],
      },
    }),
  ),
  heads: const {},
);

final _pdfs = {
  'verbs': [
    _pdf('p-genki', 'verbs', 'Genki I', pages: 12),
    _pdf('p-drill', 'verbs', 'Verb drills'),
  ],
  'kanji': [_pdf('p-kanji', 'kanji', 'Kanji in context', pages: 3)],
  'es': [_pdf('p-es', 'es', 'Gramática', pages: 5)],
};

final _notes = {
  'verbs': [
    _note(
      'n-groups',
      'Verb groups',
      'Ichidan, godan, and the irregular する and 来る.',
    ),
  ],
  'es': [_note('n-es', 'Irregular verbs', 'ser, ir, hacer')],
};

AssistantLookups _lookups({FakeAssistantFiles? files}) => AssistantLookups(
  studysets: () async => _studysets,
  cardsOf: (id) async => _cards[id] ?? const [],
  notesOf: (id) async => _notes[id] ?? const [],
  pdfsOf: (id) async => _pdfs[id] ?? const [],
  files: files ?? FakeAssistantFiles(),
);

Future<Object?> _answer(
  AssistantLookups lookups,
  String tool,
  Map<String, Object?> input,
  AssistantScope scope,
) async {
  final result = await lookups.answer(
    LlmToolCall(id: 'call-1', name: tool, input: input),
    scope,
  );
  expect(result.callId, 'call-1');
  return jsonDecode(result.content);
}

List<String> _ids(Object? json) => [
  for (final item in json! as List<Object?>) (item! as Map)['id']! as String,
];

void main() {
  final lookups = _lookups();

  test('offers no lookup where only what is ticked goes (D50)', () {
    expect(lookups.toolsFor(const AssistantScope()), isEmpty);
  });

  test('offers its lookups for every wider scope', () {
    for (final reach in [
      AssistantReach.studyset,
      AssistantReach.tree,
      AssistantReach.library,
    ]) {
      expect(
        [
          for (final tool in lookups.toolsFor(
            AssistantScope(reach: reach, studysetId: 'ja'),
          ))
            tool.name,
        ],
        [
          'list_studysets',
          'find_cards',
          'find_notes',
          'read_note',
          'find_pdfs',
          'read_pdf_page',
        ],
      );
    }
  });

  test('offers what shows images only to an assistant reading them, and '
      'only with its lookups (D12)', () {
    const scope = AssistantScope(
      reach: AssistantReach.studyset,
      studysetId: 'ja',
    );
    List<String> names(List<LlmTool> tools) => [
      for (final tool in tools) tool.name,
    ];

    expect(names(lookups.toolsFor(scope)), isNot(contains('view_pdf_page')));
    expect(
      names(lookups.toolsFor(scope, images: true)),
      containsAllInOrder(['read_pdf_page', 'view_card_image', 'view_pdf_page']),
    );
    expect(lookups.toolsFor(const AssistantScope(), images: true), isEmpty);
  });

  group('reaches', () {
    test('a studyset with everything inside it, but neither archived nor '
        'private ones (D8)', () async {
      final json = await _answer(
        lookups,
        'list_studysets',
        {},
        const AssistantScope(
          reach: AssistantReach.studyset,
          studysetId: 'ja',
        ),
      );
      expect(_ids(json), ['ja', 'verbs']);
    });

    test('private ones once switched on', () async {
      final json = await _answer(
        lookups,
        'list_studysets',
        {},
        const AssistantScope(
          reach: AssistantReach.studyset,
          studysetId: 'ja',
          includePrivate: true,
        ),
      );
      expect(_ids(json), ['ja', 'verbs', 'kanji']);
    });

    test("a studyset's whole tree, from its top", () async {
      final json = await _answer(
        lookups,
        'list_studysets',
        {},
        const AssistantScope(
          reach: AssistantReach.tree,
          studysetId: 'verbs',
        ),
      );
      expect(_ids(json), ['ja', 'verbs']);
    });

    test('the library, but never what is locked here', () async {
      final json = await _answer(
        lookups,
        'list_studysets',
        {},
        const AssistantScope(
          reach: AssistantReach.library,
          includePrivate: true,
        ),
      );
      expect(_ids(json), ['ja', 'verbs', 'kanji', 'es']);
    });
  });

  group('knows which private studysets a question sends (D9), each by the '
      'studyset its tree is private by,', () {
    // Beside the others: Korean, private, with Verbs inside it.
    final withKorean = AssistantLookups(
      studysets: () async => [
        ..._studysets,
        _studyset('ko', 'Korean', position: 'a3', private: true),
        _studyset('ko-verbs', 'Korean verbs', parent: 'ko', private: true),
      ],
      cardsOf: (id) async => const [],
      notesOf: (id) async => const [],
      pdfsOf: (id) async => const [],
      files: FakeAssistantFiles(),
    );
    Future<List<String>> sent(AssistantScope scope) async => [
      for (final studyset in await withKorean.privateSent(scope)) studyset.id,
    ];

    test('none for parts of what is readable', () async {
      expect(
        await sent(const AssistantScope(studysetId: 'ja', partsFrom: {'ja'})),
        isEmpty,
      );
    });

    test("a private topic's own, a card of it asked about in a session of "
        'the readable studyset around it', () async {
      expect(
        await sent(
          const AssistantScope(studysetId: 'ja', partsFrom: {'ja', 'kanji'}),
        ),
        ['kanji'],
      );
    });

    test("a private tree's top, for parts of a topic inside it", () async {
      expect(
        await sent(
          const AssistantScope(studysetId: 'ko-verbs', partsFrom: {'ko-verbs'}),
        ),
        ['ko'],
      );
    });

    test('none within a wider reach while private studysets are off', () async {
      expect(
        await sent(const AssistantScope(reach: AssistantReach.library)),
        isEmpty,
      );
      expect(
        await sent(
          const AssistantScope(
            reach: AssistantReach.studyset,
            studysetId: 'ko',
          ),
        ),
        isEmpty,
      );
    });

    test(
      'those within reach once they are on, never one locked here',
      () async {
        expect(
          await sent(
            const AssistantScope(
              reach: AssistantReach.library,
              includePrivate: true,
            ),
          ),
          ['kanji', 'ko'],
        );
        expect(
          await sent(
            const AssistantScope(
              reach: AssistantReach.studyset,
              studysetId: 'ja',
              includePrivate: true,
            ),
          ),
          ['kanji'],
        );
      },
    );

    test('none for what is only chosen, private studysets on or not', () async {
      expect(
        await sent(
          const AssistantScope(studysetId: 'ja', includePrivate: true),
        ),
        isEmpty,
      );
    });
  });

  test('names the studyset asked on, or its top, only within reach '
      '(D8)', () async {
    Future<String?> title(AssistantScope scope) => lookups.titleOf(scope);

    expect(
      await title(
        const AssistantScope(
          reach: AssistantReach.studyset,
          studysetId: 'verbs',
        ),
      ),
      'Verbs',
    );
    expect(
      await title(
        const AssistantScope(reach: AssistantReach.tree, studysetId: 'verbs'),
      ),
      'Japanese',
    );
    expect(
      await title(
        const AssistantScope(
          reach: AssistantReach.studyset,
          studysetId: 'kanji',
        ),
      ),
      isNull,
    );
    expect(
      await title(
        const AssistantScope(
          reach: AssistantReach.studyset,
          studysetId: 'kanji',
          includePrivate: true,
        ),
      ),
      'Kanji',
    );
    expect(await title(const AssistantScope(studysetId: 'verbs')), isNull);
    expect(
      await title(
        const AssistantScope(reach: AssistantReach.library, studysetId: 'ja'),
      ),
      isNull,
    );
  });

  test('finds cards by any of their parts, within the scope only', () async {
    final json = await _answer(
      lookups,
      'find_cards',
      {'query': 'IRREGULAR'},
      const AssistantScope(reach: AssistantReach.studyset, studysetId: 'verbs'),
    );

    expect(_ids(json), ['c-suru', 'c-kuru']);
    expect((json! as List).first, {
      'id': 'c-suru',
      'studyset': 'Verbs',
      'front': 'する',
      'back': 'to do',
      'hints': ['irregular'],
    });
  });

  test('sends no progress with a card (D11)', () async {
    final json = await _answer(
      lookups,
      'find_cards',
      {'query': 'する'},
      const AssistantScope(reach: AssistantReach.library),
    );

    expect(
      ((json! as List).single as Map).keys,
      unorderedEquals(['id', 'studyset', 'front', 'back', 'hints']),
    );
  });

  test(
    'finds as many cards as asked for, ten unless said, 25 at most',
    () async {
      final many = AssistantLookups(
        studysets: () async => [_studyset('s', 'Many')],
        cardsOf: (_) async => [
          for (var i = 0; i < 40; i++) _card('c-$i', 'word $i', 'meaning'),
        ],
        notesOf: (_) async => const [],
        pdfsOf: (_) async => const [],
        files: FakeAssistantFiles(),
      );
      const scope = AssistantScope(reach: AssistantReach.library);

      expect(
        await _answer(many, 'find_cards', {'query': 'word'}, scope),
        hasLength(10),
      );
      expect(
        await _answer(many, 'find_cards', {'query': 'word', 'limit': 3}, scope),
        hasLength(3),
      );
      expect(
        await _answer(many, 'find_cards', {
          'query': 'word',
          'limit': 100,
        }, scope),
        hasLength(25),
      );
    },
  );

  test('finds notes and reads one, within the scope only', () async {
    const scope = AssistantScope(reach: AssistantReach.tree, studysetId: 'ja');
    final found = await _answer(lookups, 'find_notes', {
      'query': 'irregular',
    }, scope);
    expect(_ids(found), ['n-groups']);

    final note = await _answer(lookups, 'read_note', {'id': 'n-groups'}, scope);
    expect(note, {
      'id': 'n-groups',
      'studyset': 'Verbs',
      'title': 'Verb groups',
      'text': 'Ichidan, godan, and the irregular する and 来る.',
    });
  });

  group("reads a PDF's pages as text (D12)", () {
    final files = FakeAssistantFiles()
      ..pages['p-genki'] = {3: '  Verbs ending in -ru.  ', 4: 'x' * 7000}
      ..pages['p-kanji'] = {1: 'secret'};
    final reader = _lookups(files: files);
    const scope = AssistantScope(
      reach: AssistantReach.studyset,
      studysetId: 'ja',
    );

    test('finding those within reach by their titles, or all', () async {
      expect(await _answer(reader, 'find_pdfs', {}, scope), [
        {
          'id': 'p-genki',
          'studyset': 'Verbs',
          'title': 'Genki I',
          'pages': 12,
        },
        {'id': 'p-drill', 'studyset': 'Verbs', 'title': 'Verb drills'},
      ]);
      expect(
        _ids(await _answer(reader, 'find_pdfs', {'query': 'GENKI'}, scope)),
        ['p-genki'],
      );
      expect(
        _ids(
          await _answer(
            reader,
            'find_pdfs',
            {},
            const AssistantScope(
              reach: AssistantReach.studyset,
              studysetId: 'ja',
              includePrivate: true,
            ),
          ),
        ),
        ['p-genki', 'p-drill', 'p-kanji'],
      );
    });

    test('a page, its text cut as a note is', () async {
      expect(
        await _answer(reader, 'read_pdf_page', {
          'id': 'p-genki',
          'page': 3,
        }, scope),
        {
          'id': 'p-genki',
          'studyset': 'Verbs',
          'title': 'Genki I',
          'page': 3,
          'pages': 12,
          'text': 'Verbs ending in -ru.',
        },
      );
      final long =
          (await _answer(reader, 'read_pdf_page', {
                'id': 'p-genki',
                'page': 4,
              }, scope))!
              as Map<String, Object?>;
      expect(
        (long['text']! as String).length,
        AssistantLookups.maxPageLength,
      );
    });

    test('never a PDF outside the scope, nor a page it cannot read', () async {
      Future<LlmToolResult> read(String id, Object? page) => reader.answer(
        LlmToolCall(
          id: 'c',
          name: 'read_pdf_page',
          input: {
            'id': id,
            'page': page,
          },
        ),
        scope,
      );

      for (final result in [
        await read('p-es', 1),
        // Private, and not switched on.
        await read('p-kanji', 1),
      ]) {
        expect(result.isError, isTrue);
        expect(result.content, contains('No PDF'));
      }
      expect((await read('p-genki', 9)).isError, isTrue);
      expect((await read('p-genki', '3')).isError, isTrue);
      expect(files.drawn, isEmpty);
    });
  });

  group('images (D12)', () {
    final files = FakeAssistantFiles()
      ..images['img-eat'] = LlmImage(
        mediaType: 'image/png',
        bytes: Uint8List.fromList([1, 2, 3]),
      )
      ..pages['p-genki'] = {2: 'A table of verbs.'};
    final pictured = AssistantLookups(
      studysets: () async => _studysets,
      cardsOf: (id) async => [...?_cards[id], if (id == 'verbs') _pictured],
      notesOf: (id) async => _notes[id] ?? const [],
      pdfsOf: (id) async => _pdfs[id] ?? const [],
      files: files,
    );
    const scope = AssistantScope(
      reach: AssistantReach.studyset,
      studysetId: 'ja',
    );
    LlmToolCall call(String tool, Map<String, Object?> input) =>
        LlmToolCall(id: 'c', name: tool, input: input);

    test('a card found says how many it has, only to an assistant reading '
        'them', () async {
      Future<Object?> found({required bool images}) async => jsonDecode(
        (await pictured.answer(
          call('find_cards', {'query': '食べる'}),
          scope,
          images: images,
        )).content,
      );

      expect(
        ((await found(images: true))! as List).single,
        containsPair(
          'images',
          2,
        ),
      );
      expect(
        ((await found(images: false))! as List).single,
        isNot(contains('images')),
      );
    });

    test('are asked for within reach, for the person to approve', () async {
      expect(
        await pictured.askedImage(
          call('view_card_image', {'id': 'c-pictured', 'number': 2}),
          scope,
        ),
        const AskedImage(
          kind: LookupKind.cardImage,
          title: '食べる',
          number: 2,
          assetId: 'img-bowl',
        ),
      );
      expect(
        await pictured.askedImage(
          call('view_pdf_page', {'id': 'p-genki', 'page': 2}),
          scope,
        ),
        const AskedImage(
          kind: LookupKind.pageImage,
          title: 'Genki I',
          number: 2,
          pdfId: 'p-genki',
        ),
      );
    });

    test('never outside reach, nor one there is not', () async {
      for (final asked in [
        call('view_card_image', {'id': 'c-pictured', 'number': 3}),
        call('view_card_image', {'id': 'c-pictured', 'number': 0}),
        call('view_card_image', {'id': 'c-es', 'number': 1}),
        call('view_pdf_page', {'id': 'p-genki', 'page': 13}),
        call('view_pdf_page', {'id': 'p-kanji', 'page': 1}),
        call('view_pdf_page', {'id': 'p-es', 'page': 1}),
        call('view_pdf_page', {'id': 'p-genki'}),
        call('find_cards', {'id': 'c-pictured'}),
      ]) {
        expect(
          await pictured.askedImage(asked, scope),
          isNull,
          reason: '$asked',
        );
      }
    });

    test(
      'are never answered as a lookup is, before the person approves',
      () async {
        final result = await pictured.answer(
          call('view_pdf_page', {'id': 'p-genki', 'page': 2}),
          scope,
          images: true,
        );
        expect(result.isError, isTrue);
        expect(result.content, contains('approves'));
        expect(files.drawn, isEmpty);
      },
    );

    test('approved, are had from the files, a page drawn whole', () async {
      final card = (await pictured.askedImage(
        call('view_card_image', {'id': 'c-pictured', 'number': 1}),
        scope,
      ))!;
      expect((await pictured.imageOf(card, scope))?.bytes, [1, 2, 3]);

      final page = (await pictured.askedImage(
        call('view_pdf_page', {'id': 'p-genki', 'page': 2}),
        scope,
      ))!;
      expect((await pictured.imageOf(page, scope))?.mediaType, 'image/png');
      expect(files.drawn, ['p-genki:2']);

      // Out of reach by now: the scope no longer takes Verbs in.
      expect(
        await pictured.imageOf(
          page,
          const AssistantScope(
            reach: AssistantReach.studyset,
            studysetId: 'es',
          ),
        ),
        isNull,
      );
    });
  });

  group('refuses, as an error the model reads,', () {
    const scope = AssistantScope(
      reach: AssistantReach.studyset,
      studysetId: 'ja',
    );

    Future<LlmToolResult> call(String tool, Map<String, Object?> input) =>
        lookups.answer(LlmToolCall(id: 'c', name: tool, input: input), scope);

    test('a note outside the scope, as if there were none', () async {
      final result = await call('read_note', {'id': 'n-es'});
      expect(result.isError, isTrue);
      expect(result.content, contains('No note'));
    });

    test('a tool it never offered', () async {
      final result = await call('delete_cards', {'query': 'x'});
      expect(result.isError, isTrue);
    });

    test('input the tool does not take', () async {
      expect((await call('find_cards', {})).isError, isTrue);
      expect((await call('find_cards', {'query': 7})).isError, isTrue);
    });

    test('any lookup where only what is ticked goes (D50)', () async {
      final result = await lookups.answer(
        const LlmToolCall(id: 'c', name: 'find_cards', input: {'query': 'x'}),
        const AssistantScope(),
      );
      expect(result.isError, isTrue);
    });
  });

  test('says what a lookup did, for the conversation to show', () {
    expect(
      describeLookup(
        const LlmToolCall(id: 'c', name: 'find_cards', input: {'query': 'する'}),
        const LlmToolResult(callId: 'c', content: '[{"id":"a"},{"id":"b"}]'),
      ),
      const AssistantLookup(kind: LookupKind.cards, query: 'する', found: 2),
    );
    expect(
      describeLookup(
        const LlmToolCall(id: 'c', name: 'read_note', input: {'id': 'n'}),
        const LlmToolResult(callId: 'c', content: 'No note', isError: true),
      ),
      const AssistantLookup(kind: LookupKind.note, found: 0),
    );
  });
}
