import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/testing.dart';

void main() {
  late FakeStudysetGateway gateway;
  late StudysetRepository repository;

  setUp(() {
    gateway = FakeStudysetGateway();
    repository = StudysetRepository(gateway);
  });
  tearDown(() => repository.dispose());

  StudysetContent titled(String title) =>
      StudysetContent(title: title, description: RichContent.empty());

  Iterable<String> titles(List<Studyset> studysets) =>
      studysets.map((studyset) => studyset.content.title);

  test('lists what is stored, then every change', () async {
    await repository.create(titled('Japanese'));
    final lists = repository.watchAll();

    final expectation = expectLater(
      lists.map(titles),
      emitsInOrder([
        ['Japanese'],
        ['Japanese', 'Kanji'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);
    await repository.create(titled('Kanji'));
    await expectation;
  });

  test('one more following them gets the studysets as last read at once, '
      'read no more and handed to nobody else again', () async {
    await repository.create(titled('Japanese'));
    final first = <List<Studyset>>[];
    final library = repository.watchAll().listen(first.add);
    addTearDown(library.cancel);
    await pumpEventQueue();
    final reads = gateway.reads;

    final second = <List<Studyset>>[];
    final screen = repository.watchAll().listen(second.add);
    addTearDown(screen.cancel);
    await pumpEventQueue();

    expect(second.map(titles), [
      ['Japanese'],
    ]);
    expect(first, hasLength(1));
    expect(gateway.reads, reads);
  });

  test('reads the studysets on this device once', () async {
    await repository.create(titled('Japanese'));
    await repository.create(titled('Kanji'));

    expect(titles(await repository.all()), ['Japanese', 'Kanji']);
  });

  test('creates studysets at the top level, neither starred nor '
      'archived', () async {
    final content = StudysetContent(
      title: 'Japanese',
      description: RichContent.empty(),
      secondaryTitle: 'JLPT N5',
      colorName: 'cobalt',
    );

    final createdAt = DateTime.utc(2026, 10, 1, 8);
    final id = await withClock(
      Clock.fixed(createdAt),
      () => repository.create(content),
    );

    expect(await repository.watchAll().first, [
      Studyset(id: id, content: content, updatedAt: createdAt),
    ]);
  });

  test('stores changed content', () async {
    final changedAt = DateTime.utc(2026, 10, 1, 9);
    final id = await repository.create(titled('Japanese'));
    final changed = StudysetContent(
      title: '日本語',
      description: RichContent({
        'document': {'type': 'page'},
        'note': 'changed',
      }),
      licenseYear: 2026,
    );

    await withClock(
      Clock.fixed(changedAt),
      () => repository.updateContent(id, changed),
    );

    expect(await repository.watchAll().first, [
      Studyset(id: id, content: changed, updatedAt: changedAt),
    ]);
  });

  test('stars and unstars, writing nothing but the star', () async {
    final starredAt = DateTime.utc(2026, 10, 1, 9);
    final id = await repository.create(titled('Japanese'));

    await withClock(Clock.fixed(starredAt), () => repository.star(id));
    expect((await repository.all()).single.starredAt, starredAt);

    await repository.unstar(id);
    expect((await repository.all()).single.isStarred, isFalse);
    expect(gateway.writes, hasLength(1), reason: 'the payload only once');
  });

  test('archives and unarchives, writing nothing but the archive '
      'date', () async {
    final archivedAt = DateTime.utc(2026, 10, 1, 9);
    final id = await repository.create(titled('Japanese'));

    await withClock(Clock.fixed(archivedAt), () => repository.archive(id));
    expect((await repository.all()).single.archivedAt, archivedAt);

    await repository.unarchive(id);
    expect((await repository.all()).single.isArchived, isFalse);
    expect(gateway.writes, hasLength(1), reason: 'the payload only once');
  });

  test('every change stamps when it happened', () async {
    DateTime at(int hour) => DateTime.utc(2026, 10, 1, hour);
    Future<DateTime?> updatedAt() async =>
        (await repository.all()).single.updatedAt;

    final id = await withClock(
      Clock.fixed(at(8)),
      () => repository.create(titled('Japanese')),
    );
    expect(await updatedAt(), at(8));

    await withClock(
      Clock.fixed(at(9)),
      () => repository.updateContent(id, titled('日本語')),
    );
    expect(await updatedAt(), at(9));

    await withClock(Clock.fixed(at(10)), () => repository.star(id));
    expect(await updatedAt(), at(10));

    await withClock(Clock.fixed(at(11)), () => repository.archive(id));
    expect(await updatedAt(), at(11));
  });

  group('in the tree', () {
    Future<List<String>> childrenTitles(String parentId) async => [
      for (final child in childrenOf(parentId, await repository.all()))
        child.content.title,
    ];

    test('creates a sub-studyset after its siblings', () async {
      final japanese = await repository.create(titled('Japanese'));
      await repository.create(titled('Kana'), parentId: japanese);
      await repository.create(titled('Kanji'), parentId: japanese);

      expect(await childrenTitles(japanese), ['Kana', 'Kanji']);
    });

    test('moves a studyset into another, after its children, writing only '
        'its place', () async {
      final japanese = await repository.create(titled('Japanese'));
      await repository.create(titled('Kana'), parentId: japanese);
      final kanji = await repository.create(titled('Kanji'));
      final payloadWrites = gateway.writes.length;

      await repository.move(kanji, parentId: japanese);

      expect(await childrenTitles(japanese), ['Kana', 'Kanji']);
      expect(gateway.writes, hasLength(payloadWrites));
    });

    test('moves a studyset to the top level', () async {
      final japanese = await repository.create(titled('Japanese'));
      final kana = await repository.create(titled('Kana'), parentId: japanese);

      await repository.move(kana, parentId: null);

      expect(
        titles(topLevel(await repository.all())),
        unorderedEquals(['Japanese', 'Kana']),
      );
    });

    test(
      'refuses to move a studyset into itself or anything inside it',
      () async {
        final japanese = await repository.create(titled('Japanese'));
        final kana = await repository.create(
          titled('Kana'),
          parentId: japanese,
        );

        await expectLater(
          repository.move(japanese, parentId: japanese),
          throwsArgumentError,
        );
        await expectLater(
          repository.move(japanese, parentId: kana),
          throwsArgumentError,
        );
        expect(await childrenTitles(japanese), ['Kana']);
      },
    );

    test('reorders a studyset among its siblings', () async {
      final japanese = await repository.create(titled('Japanese'));
      await repository.create(titled('Kana'), parentId: japanese);
      await repository.create(titled('Kanji'), parentId: japanese);
      final grammar = await repository.create(
        titled('Grammar'),
        parentId: japanese,
      );

      await repository.reorder(grammar, toIndex: 0);

      expect(await childrenTitles(japanese), ['Grammar', 'Kana', 'Kanji']);
    });

    test('studysets from before they had an order, all at one position, '
        'make room for one moved among them; those whose deletion waits '
        'count for nothing', () async {
      final japanese = await repository.create(titled('Japanese'));
      for (final (id, title) in [
        ('s1', 'A'),
        ('s2', 'B'),
        ('s3', 'C'),
        ('s4', 'D'),
      ]) {
        gateway.receiveRemoteChange(
          id,
          encodeStudysetPayload(titled(title)),
          parentId: japanese,
        );
      }

      await repository.reorder('s4', toIndex: 1);
      expect(await childrenTitles(japanese), ['A', 'D', 'B', 'C']);

      // B waits in Recently deleted: the list shows A, D, C, and A goes
      // after C; restored, B is back where it was.
      await repository.markDeleted('s2');
      await repository.reorder('s1', toIndex: 2);
      expect(await childrenTitles(japanese), ['D', 'C', 'A']);
      await repository.restore('s2');
      expect(await childrenTitles(japanese), ['D', 'B', 'C', 'A']);
    });
  });

  test('a deleted studyset waits in Recently deleted with everything '
      'inside it, out of every other list, until restored', () async {
    final japanese = await repository.create(titled('Japanese'));
    final kana = await repository.create(titled('Kana'), parentId: japanese);
    final greek = await repository.create(titled('Greek'));
    final deleted = <List<String>>[];
    final live = <List<String>>[];
    final subscriptions = [
      repository.watchDeleted().listen(
        (studysets) => deleted.add([for (final s in studysets) s.id]),
      ),
      repository.watchAll().listen(
        (studysets) => live.add([for (final s in studysets) s.id]),
      ),
    ];
    addTearDown(() => Future.wait([for (final s in subscriptions) s.cancel()]));

    await withClock(Clock.fixed(DateTime.utc(2026, 10, 12)), () async {
      await repository.markDeleted(kana);
      await repository.markDeleted(japanese);
    });
    await pumpEventQueue();
    expect([for (final s in await repository.all()) s.id], [greek]);
    expect(live.last, [greek]);
    // Kana waits inside Japanese, which brings it back.
    expect(deleted.last, [japanese]);
    expect(
      (await repository.withDeleted())
          .firstWhere((s) => s.id == japanese)
          .deletedAt,
      DateTime.utc(2026, 10, 12),
    );

    await repository.restore(japanese);
    await pumpEventQueue();
    expect(live.last, [japanese, greek]);
    expect(deleted.last, [kana]);
  });

  test('blanks the content before deleting', () async {
    final id = await repository.create(titled('Secret'));

    await repository.delete(id);

    expect(gateway.writes.last, (id, redactedPayload));
    expect(gateway.deleted, [id]);
    expect(await repository.watchAll().first, isEmpty);
  });

  test('shows studysets that arrive from other devices', () async {
    final lists = repository.watchAll();
    final expectation = expectLater(
      lists.map(titles),
      emitsInOrder([
        <String>[],
        ['From the laptop'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);

    gateway.receiveRemoteChange(
      'laptop-1',
      encodeStudysetPayload(titled('From the laptop')),
    );
    await expectation;
  });

  test('reports a failed read and recovers with the next change', () async {
    await repository.create(titled('Japanese'));
    gateway.failReads = Exception('Disk unavailable');
    final lists = repository.watchAll();
    final expectation = expectLater(
      lists.map(titles),
      emitsInOrder([
        emitsError(isException),
        ['Japanese', 'Kanji'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);

    gateway.failReads = null;
    await repository.create(titled('Kanji'));
    await expectation;
  });

  test('skips studysets this app version cannot read', () async {
    await repository.create(titled('Readable'));
    gateway.receiveRemoteChange(
      'future-1',
      ByteData.sublistView(
        utf8.encode(
          jsonEncode({
            'schemaVersion': studysetSchemaVersion + 1,
            'title': 'From a newer app',
            'description': RichContent.empty().toJson(),
          }),
        ),
      ),
    );

    expect(titles(await repository.watchAll().first), ['Readable']);
  });

  test("a studyset in a shared space says so, and whether it's the "
      "person's to change there (ADR 0044, D30, D31)", () async {
    final own = await repository.create(StudysetContent.titled('Own'));
    final shared = await repository.create(StudysetContent.titled('Shared'));
    final viewed = await repository.create(StudysetContent.titled('Viewed'));
    gateway.shared
      ..[shared] = (space: 'space-1', viewOnly: false)
      ..[viewed] = (space: 'space-2', viewOnly: true);

    final all = {for (final s in await repository.withDeleted()) s.id: s};
    expect(all[own]!.isShared, isFalse);
    expect(all[own]!.viewOnly, isFalse);
    expect(all[shared]!.sharedIn, 'space-1');
    expect(all[shared]!.viewOnly, isFalse);
    expect(all[viewed]!.sharedIn, 'space-2');
    expect(all[viewed]!.viewOnly, isTrue);
  });
}
