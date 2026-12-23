import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';

/// An item of a draft's review: of [kind], by [id] (the pack's for a new
/// one, its own for one that exists).
final class const DraftKey(final DraftItemKind kind, final String id)
    with Equatable {
  @override
  List<Object?> get props => [kind, id];

  @override
  String toString() => '${kind.name}:$id';
}

/// What a draft does to an item (Halkyon's ADR 0065, D6): nothing (a topic
/// or path that exists, shown greyed for what the draft puts in it), adds
/// it, changes it, or removes it.
enum DraftMark() {
  existing,
  added,
  changed,
  removed,
}

/// Why an item of a draft can't be taken.
enum DraftRefusal() {
  /// It is gone from the studyset, or was never in its tree.
  gone,

  /// A move the app can't make: a note, path, step or PDF that exists goes
  /// into another topic (only flashcards and topics move).
  cantMove,
}

/// One item of a draft's review: [mark]ed, titled, in [parent] (a topic,
/// or a path for a step; none for the shared studyset), with the content
/// the draft proposes ([proposed], the decoded content: `CardContent`,
/// `NoteContent`, …) and what there is now ([current]); [movedTo] a
/// change's new topic. [changedSince]: changed in the studyset after the
/// revision the draft started from (D6). [refused] says why it can't be
/// taken.
final class const DraftEntry({
  required final DraftKey key,
  required final DraftMark mark,
  required final String title,
  final DraftKey? parent,
  final Object? proposed,
  final Object? current,
  final DraftKey? movedTo,
  final bool changedSince = false,
  final DraftRefusal? refused,
}) with Equatable {
  /// Whether accepting can take it.
  bool get takeable => mark != DraftMark.existing && refused == null;

  @override
  List<Object?> get props => [
    key,
    mark,
    title,
    parent,
    proposed,
    current,
    movedTo,
    changedSince,
    refused,
  ];
}

/// A draft as its deciders review it (D6): the shared studyset's tree with
/// what the draft adds, changes and removes in it, in [entries]' order,
/// and the [pack] it was read from.
final class DraftReview({
  required final DraftPack pack,
  required final List<DraftEntry> entries,
}) with Equatable {
  late final Map<DraftKey, DraftEntry> _byKey = {
    for (final entry in entries) entry.key: entry,
  };

  late final Map<DraftKey?, List<DraftEntry>> _children = () {
    final children = <DraftKey?, List<DraftEntry>>{};
    for (final entry in entries) {
      (children[entry.parent] ??= []).add(entry);
    }
    return children;
  }();

  /// The shared studyset's ID.
  String get studysetId => pack.studysetId;

  /// The entry [key]; null for none.
  DraftEntry? operator [](DraftKey key) => _byKey[key];

  /// What [parent] holds, in order; the top for null.
  List<DraftEntry> childrenOf(DraftKey? parent) =>
      _children[parent] ?? const [];

  /// Everything within [key], at any depth.
  Iterable<DraftEntry> descendantsOf(DraftKey key) sync* {
    for (final child in childrenOf(key)) {
      yield child;
      yield* descendantsOf(child.key);
    }
  }

  /// What is ticked as the review opens: all it can take, but what changed
  /// since (D6).
  Set<DraftKey> get initiallyTicked => {
    for (final entry in entries)
      if (entry.takeable && !entry.changedSince) entry.key,
  };

  /// [ticked] with [keys] ticked or not ([on]), and what they hold where
  /// it follows them: a new topic's or a topic that exists, its contents;
  /// a new path's, its steps (a change or removal of a topic ticked by
  /// itself stands alone; within a topic ticked, it goes with its
  /// contents). Ticking anything ticks the new topics and paths it needs (its
  /// own, and where it moves to); unticking one of those unticks what needs
  /// it.
  Set<DraftKey> tick(
    Set<DraftKey> ticked,
    Iterable<DraftKey> keys, {
    required bool on,
  }) {
    final touched = <DraftKey>{};
    // A topic's own change ticked alone stands alone; swept from above, all
    // it holds goes with it.
    void collect(DraftKey key, {required bool alone}) {
      final entry = _byKey[key];
      if (entry == null) {
        return;
      }
      touched.add(key);
      if (!alone ||
          entry.mark == DraftMark.added ||
          entry.mark == DraftMark.existing) {
        for (final child in childrenOf(key)) {
          collect(child.key, alone: false);
        }
      }
    }

    for (final key in keys) {
      collect(key, alone: true);
    }
    final takeable = {
      for (final key in touched)
        if (_byKey[key]!.takeable) key,
    };
    if (on) {
      final now = {...ticked, ...takeable};
      for (final key in takeable) {
        now.addAll(_needs(key));
      }
      return now;
    }
    final now = {...ticked}..removeAll(takeable);
    // What needs something no longer ticked goes too, until nothing more.
    var dropped = true;
    while (dropped) {
      dropped = false;
      for (final key in [...now]) {
        if (!_needs(key).every(now.contains)) {
          now.remove(key);
          dropped = true;
        }
      }
    }
    return now;
  }

  /// The new topics and paths [key] needs taken with it: those it is in,
  /// and those it moves into and they are in.
  Set<DraftKey> _needs(DraftKey key) {
    final needs = <DraftKey>{};
    void up(DraftKey? from) {
      var current = from == null ? null : _byKey[from];
      while (current != null) {
        if (current.mark == DraftMark.added) {
          needs.add(current.key);
        }
        current = current.parent == null ? null : _byKey[current.parent!];
      }
    }

    final entry = _byKey[key];
    up(entry?.parent);
    up(entry?.movedTo);
    return needs;
  }

  /// Whether [key] shows ticked with [ticked]: its own tick where it can
  /// be taken; for a topic or path that exists, whether everything it holds
  /// is (null for some, false for none or nothing it can take).
  bool? tickOf(Set<DraftKey> ticked, DraftKey key) {
    final entry = _byKey[key];
    if (entry == null) {
      return false;
    }
    if (entry.takeable) {
      return ticked.contains(key);
    }
    return tickOfAll(ticked, [
      for (final inside in descendantsOf(key))
        if (inside.takeable) inside.key,
    ]);
  }

  /// Whether all of [keys] are ticked (true), some (null) or none (false).
  static bool? tickOfAll(Set<DraftKey> ticked, Iterable<DraftKey> keys) {
    var some = false;
    var all = true;
    for (final key in keys) {
      if (ticked.contains(key)) {
        some = true;
      } else {
        all = false;
      }
    }
    return !some
        ? false
        : all
        ? true
        : null;
  }

  @override
  // Its lookups are made of its entries, so they add nothing to compare.
  // ignore: leancode_lint/missing_equatable_props
  List<Object?> get props => [pack, entries];
}
