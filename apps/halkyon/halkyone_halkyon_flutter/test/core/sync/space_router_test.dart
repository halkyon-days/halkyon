import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart' show SpaceKeyId;
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';

class _Lookup() implements SpaceLookup {
  Map<String, Set<String>> shared = {};
  final cards = <String, String>{};
  final notes = <String, String>{};
  final paths = <String, String>{};
  final steps = <String, String>{};
  int reads = 0;

  /// How often a row's own item was looked up in the database.
  int itemReads = 0;

  @override
  Future<Map<String, Set<String>>> sharedStudysets() async {
    reads++;
    return shared;
  }

  /// The spaces the person is a Viewer of.
  Set<String> readOnly = {};

  @override
  Future<Set<String>> readOnlySpaces() async => readOnly;

  @override
  Future<String?> studysetOfCard(String id) async {
    itemReads++;
    return cards[id];
  }

  @override
  Future<String?> studysetOfNote(String id) async {
    itemReads++;
    return notes[id];
  }

  @override
  Future<String?> studysetOfPath(String id) async {
    itemReads++;
    return paths[id];
  }

  @override
  Future<String?> pathOfStep(String id) async {
    itemReads++;
    return steps[id];
  }
}

protocol.UuidValue _id(String id) => protocol.UuidValue.withValidation(id);

/// Which space a new row goes in (Halkyon's ADR 0044, D24): a shared
/// studyset's content in its space, the person's own rows in theirs.
void main() {
  const space = '01a1c000-0000-7000-8000-000000000001';
  const shared = '01a1c000-0000-7000-8000-0000000000a1';
  const topic = '01a1c000-0000-7000-8000-0000000000a2';
  const own = '01a1c000-0000-7000-8000-0000000000b1';
  const card = '01a1c000-0000-7000-8000-0000000000c1';
  const ownCard = '01a1c000-0000-7000-8000-0000000000c2';
  const note = '01a1c000-0000-7000-8000-0000000000d1';
  const path = '01a1c000-0000-7000-8000-0000000000e1';
  const step = '01a1c000-0000-7000-8000-0000000000f1';
  final payload = ByteData(1);
  final now = DateTime.utc(2026, 11, 11);

  late _Lookup lookup;
  late SpaceRouter router;

  setUp(() {
    lookup = _Lookup()
      ..shared = {
        space: {shared},
      };
    lookup.cards.addAll({card: shared, ownCard: own});
    lookup.notes[note] = shared;
    lookup.paths[path] = shared;
    lookup.steps[step] = path;
    router = SpaceRouter(lookup);
  });

  test("a shared studyset's content and revisions go in its space", () async {
    final rows = <Object>[
      protocol.Card(studysetId: _id(shared), position: 'a0'),
      protocol.Note(studysetId: _id(shared), position: 'a0'),
      protocol.LearningPath(
        studysetId: _id(shared),
        position: 'a0',
        payload: payload,
      ),
      protocol.PdfSource(studysetId: _id(shared), payload: payload),
      protocol.CardRevision(
        cardId: _id(card),
        authorId: _id(own),
        parents: const [],
        payload: payload,
      ),
      protocol.NoteRevision(
        noteId: _id(note),
        authorId: _id(own),
        parents: const [],
        payload: payload,
      ),
      protocol.LearningPathStep(
        pathId: _id(path),
        position: 'a0',
        kind: 'text',
      ),
      protocol.LearningPathStepRevision(
        stepId: _id(step),
        authorId: _id(own),
        parents: const [],
        payload: payload,
      ),
    ];
    for (final row in rows) {
      expect(await router.spaceOf(row), space, reason: '$row');
    }
  });

  test("the person's own studysets' content and their own rows stay "
      'theirs', () async {
    final rows = <Object>[
      protocol.Studyset(payload: payload),
      protocol.Card(studysetId: _id(own), position: 'a0'),
      protocol.CardRevision(
        cardId: _id(ownCard),
        authorId: _id(own),
        parents: const [],
        payload: payload,
      ),
      // Reviews and tags of shared cards are the person's (D2, D25, D26).
      protocol.ReviewLog(
        cardId: _id(card),
        rating: 3,
        reviewedAt: now,
        durationMs: 1,
      ),
      protocol.CardTag(cardId: _id(card), tagId: _id(own)),
      protocol.LearningPathAnswer(
        stepId: _id(step),
        answeredAt: now,
        outcome: 'right',
      ),
      // A revision of something this device doesn't hold.
      protocol.CardRevision(
        cardId: _id(own),
        authorId: _id(own),
        parents: const [],
        payload: payload,
      ),
    ];
    for (final row in rows) {
      expect(await router.spaceOf(row), isNull, reason: '$row');
    }
  });

  test("a topic goes in its parent's space, and its own content follows "
      'it there', () async {
    expect(
      await router.spaceOf(
        protocol.Studyset(
          id: _id(topic),
          parentId: _id(shared),
          payload: payload,
        ),
      ),
      space,
    );
    expect(
      await router.spaceOf(
        protocol.Card(studysetId: _id(topic), position: 'a0'),
      ),
      space,
    );
  });

  test('a studyset placed in a space goes there once; one not placed stays '
      "the person's", () async {
    const copy = '01a1c000-0000-7000-8000-0000000000a9';
    router.placeIn(copy, space);
    final top = protocol.Studyset(id: _id(copy), payload: payload);

    expect(await router.spaceOf(top), space);
    expect(
      await router.spaceOf(
        protocol.Card(studysetId: _id(copy), position: 'a0'),
      ),
      space,
    );
    expect(await router.spaceOf(top), isNull);
  });

  test("a file goes in the space its key is for, else the person's", () async {
    final key = SpaceKeyId.next(space).value;
    protocol.Asset asset(String? keyId) => protocol.Asset(
      sha256: 'a' * 64,
      mimeType: 'image/png',
      byteSize: 1,
      keyId: keyId,
      payload: payload,
    );

    expect(await router.spaceOf(asset(key)), space);
    expect(await router.spaceOf(asset(null)), isNull);
    expect(await router.spaceOf(asset('s1.$shared.1.nonce')), isNull);
  });

  test(
    'a file sealed for a space the person only reads goes in their own: '
    "a Viewer's or an agent's draft brings it (Halkyon's ADR 0065, D15)",
    () async {
      lookup.readOnly = {space};
      final asset = protocol.Asset(
        sha256: 'a' * 64,
        mimeType: 'application/pdf',
        byteSize: 1,
        keyId: SpaceKeyId.next(space).value,
        payload: payload,
      );

      expect(await router.spaceOf(asset), isNull);
    },
  );

  test('which studysets are shared is read once, and again after '
      'forgetting', () async {
    final row = protocol.Card(studysetId: _id(shared), position: 'a0');
    await router.spaceOf(row);
    await router.spaceOf(row);
    expect(lookup.reads, 1);

    lookup.shared = {};
    router.forget();
    expect(await router.spaceOf(row), isNull);
    expect(lookup.reads, 2);
  });

  test('the revisions and steps of cards, notes and paths it routed go '
      'where those went, without asking the database for each, and are '
      'asked for again after forgetting', () async {
    // New ids, which the database doesn't hold yet.
    const newCard = '01a1c000-0000-7000-8000-0000000000c9';
    const newOwnCard = '01a1c000-0000-7000-8000-0000000000ca';
    const newNote = '01a1c000-0000-7000-8000-0000000000d9';
    const newPath = '01a1c000-0000-7000-8000-0000000000e9';
    const newStep = '01a1c000-0000-7000-8000-0000000000f9';
    protocol.CardRevision revision(String cardId) => protocol.CardRevision(
      cardId: _id(cardId),
      authorId: _id(own),
      parents: const [],
      payload: payload,
    );

    expect(
      await router.spaceOf(
        protocol.Card(
          id: _id(newCard),
          studysetId: _id(shared),
          position: 'a0',
        ),
      ),
      space,
    );
    expect(
      await router.spaceOf(
        protocol.Card(
          id: _id(newOwnCard),
          studysetId: _id(own),
          position: 'a0',
        ),
      ),
      isNull,
    );
    expect(
      await router.spaceOf(
        protocol.Note(
          id: _id(newNote),
          studysetId: _id(shared),
          position: 'a0',
        ),
      ),
      space,
    );
    expect(
      await router.spaceOf(
        protocol.LearningPath(
          id: _id(newPath),
          studysetId: _id(shared),
          position: 'a0',
          payload: payload,
        ),
      ),
      space,
    );
    expect(
      await router.spaceOf(
        protocol.LearningPathStep(
          id: _id(newStep),
          pathId: _id(newPath),
          position: 'a0',
          kind: 'text',
        ),
      ),
      space,
    );
    for (var i = 0; i < 100; i++) {
      expect(await router.spaceOf(revision(newCard)), space);
      expect(await router.spaceOf(revision(newOwnCard)), isNull);
    }
    expect(
      await router.spaceOf(
        protocol.NoteRevision(
          noteId: _id(newNote),
          authorId: _id(own),
          parents: const [],
          payload: payload,
        ),
      ),
      space,
    );
    expect(
      await router.spaceOf(
        protocol.LearningPathStepRevision(
          stepId: _id(newStep),
          authorId: _id(own),
          parents: const [],
          payload: payload,
        ),
      ),
      space,
    );
    expect(lookup.itemReads, 0);

    // Once forgotten, a revision's card is asked for: here one the
    // database holds.
    router.forget();
    lookup.cards[newCard] = shared;
    expect(await router.spaceOf(revision(newCard)), space);
    expect(lookup.itemReads, 1);
  });
}
