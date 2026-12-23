import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/data/card_drafts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/kept_card.dart';

KeptCard kept(
  String id, {
  String studyset = 'japanese',
  String? cardId,
  String front = '犬',
}) => KeptCard(
  id: id,
  studysetId: studyset,
  cardId: cardId,
  content: CardContent(
    front: RichContent.plain(front),
    back: RichContent.empty(),
  ),
  base: cardId == null ? const {} : const {'rev-1'},
  tagIds: const {'noun'},
  savedTagIds: const {},
  newTagNames: const ['Verb'],
  resolved: cardId == null ? const {} : const {CardField.back},
);

/// A document that can't be written, or read.
class _Broken() implements StoredDocument {
  bool broken = true;
  String? text;

  @override
  Future<String?> read() async => text;

  @override
  Future<void> write(String text) async {
    if (broken) {
      throw DocumentStorageException('full');
    }
    this.text = text;
  }

  @override
  Future<void> delete() async => text = null;
}

void main() {
  late StoredDocument document;

  setUp(() => document = MemoryDocumentShelf().document('card_drafts.json'));

  Future<CardDrafts> opened() async {
    final drafts = CardDrafts(document);
    await drafts.open();
    return drafts;
  }

  test('what is kept is there when it opens again, whole: new cards of a '
      'studyset newest first, an edit by its card', () async {
    final drafts = await opened();
    drafts
      ..keep(kept('new-1'))
      ..keep(kept('new-2', front: '猫'))
      ..keep(kept('new-3', studyset: 'greek'))
      ..keep(kept('card-1', cardId: 'card-1'));
    expect(await drafts.flush(), isTrue);

    final again = await opened();
    expect(again.newIn('japanese'), [
      kept('new-2', front: '猫'),
      kept('new-1'),
    ]);
    expect(again.newIn('greek'), [kept('new-3', studyset: 'greek')]);
    expect(again.editOf('card-1'), kept('card-1', cardId: 'card-1'));
    expect(again.editOf('card-2'), isNull);
  });

  test("another person's document holds nothing of it", () async {
    final shelf = MemoryDocumentShelf();
    final mine = CardDrafts(shelf.shelf('me').document('card_drafts.json'));
    await mine.open();
    mine.keep(kept('new-1'));
    await mine.flush();

    final theirs = CardDrafts(
      shelf.shelf('them').document('card_drafts.json'),
    );
    await theirs.open();
    expect(theirs.newIn('japanese'), isEmpty);
  });

  test('it is written a second after the last change, once', () {
    fakeAsync((async) {
      final drafts = CardDrafts(document);
      String? text;
      void read() {
        document.read().then((it) => text = it);
        async.flushMicrotasks();
      }

      drafts.keep(kept('new-1'));
      async.elapse(const Duration(milliseconds: 900));
      drafts.keep(kept('new-1', front: '犬だ'));
      async.elapse(const Duration(milliseconds: 900));
      read();
      expect(text, isNull);

      async.elapse(const Duration(milliseconds: 200));
      read();
      expect(text, contains('犬だ'));
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('dropped, it is gone for good', () async {
    final drafts = await opened();
    drafts.keep(kept('new-1'));
    await drafts.flush();
    drafts.drop('new-1');
    await drafts.flush();

    expect((await opened()).newIn('japanese'), isEmpty);
  });

  test('a new card saved gives way to the edits made of it since', () async {
    final drafts = await opened();
    drafts
      ..keep(kept('new-1'))
      ..drop('new-1')
      ..keep(kept('new-1', cardId: 'card-1'));
    await drafts.flush();

    final again = await opened();
    expect(again.newIn('japanese'), isEmpty);
    expect(again.editOf('card-1'), kept('new-1', cardId: 'card-1'));
  });

  group('while it is being saved', () {
    test('it is kept but not offered again; saved, it goes', () async {
      final drafts = await opened();
      drafts
        ..keep(kept('new-1'))
        ..saving(kept('new-1'));
      await drafts.flush();
      expect(drafts.newIn('japanese'), isEmpty);
      // The app ended before it was saved.
      expect((await opened()).newIn('japanese'), [kept('new-1')]);

      drafts.saved(kept('new-1'));
      await drafts.flush();
      expect((await opened()).newIn('japanese'), isEmpty);
    });

    test('failed, it is offered again', () async {
      final drafts = await opened();
      drafts
        ..keep(kept('new-1'))
        ..saving(kept('new-1'))
        ..notSaved(kept('new-1'));

      expect(drafts.newIn('japanese'), [kept('new-1')]);
    });

    test('what was written since stays', () async {
      final drafts = await opened();
      drafts
        ..keep(kept('card-1', cardId: 'card-1'))
        ..saving(kept('card-1', cardId: 'card-1'))
        ..keep(kept('card-1', cardId: 'card-1', front: '猫'))
        ..saved(kept('card-1', cardId: 'card-1'));

      expect(
        drafts.editOf('card-1'),
        kept('card-1', cardId: 'card-1', front: '猫'),
      );
    });
  });

  test('what is of studysets and cards gone goes; the rest stays', () async {
    final drafts = await opened();
    drafts
      ..keep(kept('new-1'))
      ..keep(kept('new-2', studyset: 'gone'))
      ..keep(kept('card-1', cardId: 'card-1'))
      ..keep(kept('card-2', cardId: 'card-2'));
    expect(drafts.isEmpty, isFalse);

    drafts.forgetGone(studysets: {'japanese'}, cards: {'card-1'});

    expect(drafts.newIn('japanese'), hasLength(1));
    expect(drafts.newIn('gone'), isEmpty);
    expect(drafts.editOf('card-1'), isNotNull);
    expect(drafts.editOf('card-2'), isNull);
  });

  test('looks for what is gone after a sync, if anything is kept', () async {
    final checks = StreamController<void>.broadcast();
    addTearDown(checks.close);
    var reads = 0;
    final drafts = await opened();
    drafts.forgetGoneOn(
      checks.stream,
      studysets: () async {
        reads++;
        return {'japanese'};
      },
      cards: () async {
        // Stored, and written on, while the ids were read.
        drafts.keep(kept('card-2', cardId: 'card-2'));
        return const {};
      },
    );
    checks.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(reads, 0);

    drafts
      ..keep(kept('new-1', studyset: 'gone'))
      ..keep(kept('card-1', cardId: 'card-1'));
    checks.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(drafts.newIn('gone'), isEmpty);
    expect(drafts.editOf('card-1'), isNull);
    expect(drafts.editOf('card-2'), isNotNull);
    await drafts.dispose();
  });

  test('nothing is forgotten while the database shows no studyset at all, as '
      'before a first sync', () async {
    final drafts = await opened();
    drafts
      ..keep(kept('new-1'))
      ..keep(kept('card-1', cardId: 'card-1'))
      ..forgetGone(studysets: const {}, cards: const {});

    expect(drafts.newIn('japanese'), hasLength(1));
    expect(drafts.editOf('card-1'), isNotNull);
  });

  test('a document that is no JSON opens as empty', () async {
    await document.write('{');

    final drafts = await opened();
    expect(drafts.isEmpty, isTrue);
  });

  test("a card this version can't read stays in the document for one that "
      'can', () async {
    final drafts = await opened();
    drafts.keep(kept('new-1'));
    await drafts.flush();
    final text = (await document.read())!;
    await document.write(
      text.replaceFirst('"schemaVersion":9', '"schemaVersion":999'),
    );

    final older = await opened();
    expect(older.newIn('japanese'), isEmpty);
    older.keep(kept('new-2'));
    await older.flush();

    final written = (await document.read())!;
    await document.write(
      written.replaceFirst('"schemaVersion":999', '"schemaVersion":9'),
    );
    expect((await opened()).newIn('japanese'), hasLength(2));
  });

  test('not written, it says so, and is tried again', () async {
    final broken = _Broken();
    final drafts = CardDrafts(broken);
    await drafts.open();
    drafts.keep(kept('new-1'));
    expect(await drafts.flush(), isFalse);
    expect(drafts.newIn('japanese'), hasLength(1));

    broken.broken = false;
    expect(await drafts.flush(), isTrue);
    expect(broken.text, contains('犬'));
  });
}
