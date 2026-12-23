import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// A draft laid over the studyset's own gateways (Halkyon's ADR 0065, D17):
/// its repositories read the studyset as accepting it would leave it, every
/// one a Viewer's, and write nothing.
void main() {
  late FakeStudysetGateway studysetRows;
  late FakeCardGateway cardRows;
  late FakeNoteGateway noteRows;
  late FakeLearningPathGateway pathRows;
  late StudysetRepository studysets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late String cardId;
  late String otherCardId;
  late String noteId;

  Map<String, Object?> json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  CardContent card(String front, String back) => CardContent(
    front: RichContent.plain(front),
    back: RichContent.plain(back),
  );

  setUp(() async {
    studysetRows = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'kana',
        encodeStudysetPayload(StudysetContent.titled('Kana')),
        parentId: 'japanese',
      )
      ..shared['japanese'] = (space: 'space-1', viewOnly: false)
      ..shared['kana'] = (space: 'space-1', viewOnly: false);
    cardRows = FakeCardGateway();
    noteRows = FakeNoteGateway();
    pathRows = FakeLearningPathGateway();
    studysets = StudysetRepository(studysetRows);
    cards = CardRepository(cardRows);
    notes = NoteRepository(noteRows);
    paths = LearningPathRepository(pathRows);
    cardId = await cards.create('japanese', card('猫', 'cat'));
    otherCardId = await cards.create('japanese', card('犬', 'dog'));
    noteId = (await notes.create(
      'japanese',
      NoteContent(title: 'Kana', body: RichContent.plain('Two scripts.')),
    )).noteId;
  });
  tearDown(() async {
    await studysets.dispose();
    await cards.dispose();
    await notes.dispose();
    await paths.dispose();
  });

  DraftPack pack() => DraftPack(
    studysetId: 'japanese',
    items: {
      'n-topic/studyset.json': {
        'id': 'n-topic',
        'position': 'a5',
        'payload': json(
          encodeStudysetPayload(StudysetContent.titled('Particles')),
        ),
      },
      'n-topic/cards/n-card.json': {
        'id': 'n-card',
        'position': 'a0',
        'payload': json(encodeCardPayload(card('は', 'topic marker'))),
      },
      'paths/n-path/path.json': {
        'id': 'n-path',
        'position': 'a0',
        'payload': json(
          encodeLearningPathPayload(LearningPathContent.titled('First words')),
        ),
      },
      'paths/n-path/steps/n-step.json': {
        'id': 'n-step',
        'position': 'a0',
        'stepKind': 'info',
        'payload': json(
          encodeStepPayload(
            StepContent(
              title: 'Hello',
              body: RichContent.plain('こんにちは'),
              rightFeedback: RichContent.empty(),
              wrongFeedback: RichContent.empty(),
            ),
          ),
        ),
      },
    },
    changes: [
      DraftChange(
        kind: DraftItemKind.card,
        id: cardId,
        basedOn: const {},
        payload: json(encodeCardPayload(card('猫', 'a cat'))),
      ),
      DraftChange(
        kind: DraftItemKind.card,
        id: otherCardId,
        basedOn: const {},
        container: 'kana',
      ),
      DraftChange(
        kind: DraftItemKind.note,
        id: noteId,
        basedOn: const {},
        payload: json(
          encodeNotePayload(
            NoteContent(
              title: 'Kana',
              body: RichContent.plain('Hiragana and katakana.'),
            ),
          ),
        ),
      ),
    ],
    removals: const [
      DraftRemoval(kind: DraftItemKind.studyset, id: 'kana'),
    ],
  );

  ({
    StudysetRepository studysets,
    CardRepository cards,
    NoteRepository notes,
    LearningPathRepository paths,
  })
  suggested() {
    final layer = SuggestedLayer.of(pack());
    final repositories = (
      studysets: StudysetRepository(
        SuggestedStudysetGateway(studysetRows, layer),
      ),
      cards: CardRepository(SuggestedCardGateway(cardRows, layer)),
      notes: NoteRepository(SuggestedNoteGateway(noteRows, layer)),
      paths: LearningPathRepository(
        SuggestedLearningPathGateway(pathRows, layer),
      ),
    );
    addTearDown(() async {
      await repositories.studysets.dispose();
      await repositories.cards.dispose();
      await repositories.notes.dispose();
      await repositories.paths.dispose();
    });
    return repositories;
  }

  test('its new topic is there, inside the studyset, and every one is a '
      "Viewer's; one it removes stays, to be shown struck", () async {
    final all = await suggested().studysets.all();

    final topic = all.singleWhere((studyset) => studyset.id == 'n-topic');
    expect(topic.content.title, 'Particles');
    expect(topic.parentId, 'japanese');
    expect(topic.sharedIn, 'space-1');
    expect(all.every((studyset) => studyset.viewOnly), isTrue);
    expect(all.map((studyset) => studyset.id), contains('kana'));
  });

  test('its new card is in its topic, a changed card reads as proposed, '
      'and a moved one is in the topic it moves into', () async {
    final repositories = suggested();

    final inTopic = await repositories.cards.cardsOf('n-topic');
    expect(inTopic.single.content.back.plainText, 'topic marker');
    final inJapanese = await repositories.cards.cardsOf('japanese');
    expect(inJapanese.map((card) => card.id), [cardId]);
    expect(inJapanese.single.content.back.plainText, 'a cat');
    expect(inJapanese.single.hasConflict, isFalse);
    expect((await repositories.cards.cardsOf('kana')).map((card) => card.id), [
      otherCardId,
    ]);
  });

  test('a changed note reads as proposed; a new path has its steps', () async {
    final repositories = suggested();

    final note = (await repositories.notes.notesOf('japanese')).single;
    expect(note.content.body.plainText, 'Hiragana and katakana.');
    final path = (await repositories.paths.pathsOf('japanese')).single;
    expect(path.content.title, 'First words');
    final steps = await repositories.paths.stepsOf('n-path');
    expect(steps.single.content.title, 'Hello');
  });

  test('the studyset itself is left as it was', () async {
    suggested();

    expect(
      (await cards.cardsOf('japanese')).map((card) => card.content.back),
      [RichContent.plain('cat'), RichContent.plain('dog')],
    );
    expect(await cards.cardsOf('n-topic'), isEmpty);
    expect((await studysets.all()).map((studyset) => studyset.id), [
      'japanese',
      'kana',
    ]);
  });

  test('nothing is written through them', () async {
    final repositories = suggested();

    await expectLater(
      repositories.cards.create('japanese', card('鳥', 'bird')),
      throwsUnsupportedError,
    );
    await expectLater(
      repositories.studysets.create(StudysetContent.titled('More')),
      throwsUnsupportedError,
    );
    expect(cardRows.written, hasLength(2));
  });
}
