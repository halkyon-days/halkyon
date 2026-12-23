import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';

/// A draft as its deciders tick it (Halkyon's ADR 0065, D6): everything it
/// can take ticked at first but what changed since; a topic's tick ticking
/// its contents; nothing taken without the new topic or path it needs.
void main() {
  const root = DraftKey(DraftItemKind.studyset, 'r');
  const dart = DraftKey(DraftItemKind.studyset, 'dart');
  const serverpod = DraftKey(DraftItemKind.studyset, 'n-serverpod');
  const endpoints = DraftKey(DraftItemKind.studyset, 'n-endpoints');
  const card = DraftKey(DraftItemKind.card, 'n-card');
  const deepCard = DraftKey(DraftItemKind.card, 'n-deep');
  const path = DraftKey(DraftItemKind.path, 'n-path');
  const step = DraftKey(DraftItemKind.step, 'n-step');
  const changed = DraftKey(DraftItemKind.card, 'c-1');
  const since = DraftKey(DraftItemKind.card, 'c-2');
  const movedIn = DraftKey(DraftItemKind.card, 'c-3');
  const removedNote = DraftKey(DraftItemKind.note, 'note-1');
  const stuck = DraftKey(DraftItemKind.note, 'note-2');
  const intro = DraftKey(DraftItemKind.studyset, 'dart');

  final review = DraftReview(
    pack: const DraftPack(studysetId: 'r'),
    entries: const [
      DraftEntry(key: root, mark: DraftMark.existing, title: 'Dart & BLoC'),
      DraftEntry(
        key: dart,
        mark: DraftMark.changed,
        title: 'Dart',
        parent: root,
      ),
      DraftEntry(
        key: changed,
        mark: DraftMark.changed,
        title: 'async',
        parent: dart,
      ),
      DraftEntry(
        key: since,
        mark: DraftMark.changed,
        title: 'await',
        parent: dart,
        changedSince: true,
      ),
      DraftEntry(
        key: movedIn,
        mark: DraftMark.changed,
        title: 'isolate',
        parent: dart,
        movedTo: endpoints,
      ),
      DraftEntry(
        key: serverpod,
        mark: DraftMark.added,
        title: 'Serverpod',
        parent: root,
      ),
      DraftEntry(
        key: card,
        mark: DraftMark.added,
        title: 'What is an endpoint?',
        parent: serverpod,
      ),
      DraftEntry(
        key: endpoints,
        mark: DraftMark.added,
        title: 'Endpoints',
        parent: serverpod,
      ),
      DraftEntry(
        key: deepCard,
        mark: DraftMark.added,
        title: 'Session',
        parent: endpoints,
      ),
      DraftEntry(
        key: path,
        mark: DraftMark.added,
        title: 'First steps',
        parent: serverpod,
      ),
      DraftEntry(
        key: step,
        mark: DraftMark.added,
        title: 'Which runs on the server?',
        parent: path,
      ),
      DraftEntry(
        key: removedNote,
        mark: DraftMark.removed,
        title: 'Old',
        parent: root,
      ),
      DraftEntry(
        key: stuck,
        mark: DraftMark.changed,
        title: 'Moved note',
        parent: root,
        movedTo: serverpod,
        refused: DraftRefusal.cantMove,
      ),
    ],
  );

  test('ticks everything it can take at first, but what changed since', () {
    expect(review.initiallyTicked, {
      dart,
      changed,
      movedIn,
      serverpod,
      card,
      endpoints,
      deepCard,
      path,
      step,
      removedNote,
    });
    expect(review[root]!.takeable, isFalse);
    expect(review[stuck]!.takeable, isFalse);
  });

  test("a new topic's tick ticks what it holds, at any depth", () {
    final none = review.tick(review.initiallyTicked, [serverpod], on: false);

    expect(
      none.intersection({serverpod, card, endpoints, deepCard, path, step}),
      isEmpty,
    );
    expect(
      review.tick(none, [serverpod], on: true),
      containsAll([serverpod, card, endpoints, deepCard, path, step]),
    );
  });

  test(
    'a topic that exists ticks its contents; its own change stands alone',
    () {
      final off = review.tick(review.initiallyTicked, [root], on: false);
      expect(off, isEmpty);

      final dartOff = review.tick(review.initiallyTicked, [dart], on: false);
      expect(dartOff, contains(changed));
      expect(dartOff, isNot(contains(dart)));
    },
  );

  test('what is ticked takes the new topics and paths it needs with it', () {
    final step1 = review.tick(const {}, [step], on: true);
    expect(step1, {step, path, serverpod});

    final deep = review.tick(const {}, [deepCard], on: true);
    expect(deep, {deepCard, endpoints, serverpod});

    // Moving into a new topic needs that topic, and what it is in.
    final moved = review.tick(const {}, [movedIn], on: true);
    expect(moved, {movedIn, endpoints, serverpod});
  });

  test('unticking a new topic or path unticks what needs it, a move into '
      'it too; the rest stays', () {
    final now = review.tick(review.initiallyTicked, [endpoints], on: false);

    expect(now, isNot(contains(deepCard)));
    expect(now, isNot(contains(movedIn)));
    expect(now, containsAll([serverpod, card, path, step, changed]));

    final noPath = review.tick(review.initiallyTicked, [path], on: false);
    expect(noPath, isNot(contains(step)));
  });

  test("an item that can't be taken is never ticked", () {
    expect(
      review.tick(const {}, [stuck, root], on: true),
      isNot(contains(stuck)),
    );
  });

  test('a topic that exists shows whether all it holds is ticked', () {
    expect(review.tickOf(review.initiallyTicked, root), isNull);
    expect(review.tickOf(review.allTicked, root), isTrue);
    expect(review.tickOf(const {}, root), isFalse);
    expect(review.tickOf(review.initiallyTicked, intro), isTrue);
    expect(review.tickOf(const {}, since), isFalse);
  });
}

extension on DraftReview {
  Set<DraftKey> get allTicked => tick(const {}, [
    for (final entry in childrenOf(null)) entry.key,
  ], on: true);
}
