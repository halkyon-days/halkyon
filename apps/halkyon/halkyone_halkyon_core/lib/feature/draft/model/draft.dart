import 'package:equatable/equatable.dart';

/// What a draft's item is (Halkyon's ADR 0065, D5): a studyset (a topic,
/// or the shared studyset itself), a card, a note, a learning path, a
/// path's step or a PDF source.
enum DraftItemKind() {
  studyset,
  card,
  note,
  path,
  step,
  pdf,
}

/// A change a draft proposes to an item that exists: its [payload] as the
/// writer would have it, based on the revisions [basedOn] (D6: edited since,
/// the review says so), or a move of it into [container] at [position]
/// (D9's `draft_move`), or both.
final class const DraftChange({
  required final DraftItemKind kind,
  required final String id,
  required final Set<String> basedOn,
  final Map<String, Object?>? payload,
  final String? container,
  final String? position,
}) with Equatable {
  @override
  List<Object?> get props => [
    kind,
    id,
    basedOn,
    payload,
    container,
    position,
  ];
}

/// An item that exists, which a draft proposes to remove.
final class const DraftRemoval({
  required final DraftItemKind kind,
  required final String id,
}) with Equatable {
  @override
  List<Object?> get props => [kind, id];
}

/// A draft of the shared studyset [studysetId] (D4, D5): its new [items] in
/// a release's layout below it (`cards/<id>.json`, a new topic's
/// `<id>/studyset.json` with its own items in its folder, an existing
/// topic's new ones in its folder, `files.json` for the files it brings, by
/// their asset IDs), with the IDs of the pack, which accepting replaces with
/// new ones; the [changes] to items that exist, and the [removals].
final class const DraftPack({
  required final String studysetId,
  final Map<String, Map<String, Object?>> items = const {},
  final List<DraftChange> changes = const [],
  final List<DraftRemoval> removals = const [],
}) with Equatable {
  @override
  List<Object?> get props => [studysetId, items, changes, removals];
}

/// One of a draft's new items, as its path in the pack says: its kind, its
/// ID in the pack, and what it is in (a studyset's ID, the shared one's for
/// the items at the top; a step's path).
typedef DraftItem = ({
  DraftItemKind kind,
  String id,
  String container,
  String path,
});

/// What a draft's thread says of it (D4), so the list of suggestions shows
/// it without downloading it: how many items of each kind it adds, changes
/// and removes, the titles of the topics it adds, and the [files] it brings
/// with their [bytes].
final class const DraftSummary({
  final Map<DraftItemKind, int> added = const {},
  final Map<DraftItemKind, int> changed = const {},
  final Map<DraftItemKind, int> removed = const {},
  final List<String> topics = const [],
  final int files = 0,
  final int bytes = 0,
}) with Equatable {
  /// [pack]'s summary.
  factory of(DraftPack pack) {
    Map<DraftItemKind, int> count(Iterable<DraftItemKind> kinds) {
      final counts = <DraftItemKind, int>{};
      for (final kind in kinds) {
        counts[kind] = (counts[kind] ?? 0) + 1;
      }
      return counts;
    }

    final items = draftItemsOf(pack);
    final files = switch (pack.items['files.json']) {
      final Map<String, Object?> index => index.values,
      null => const <Object?>[],
    };
    return DraftSummary(
      added: count(items.map((item) => item.kind)),
      changed: count(pack.changes.map((change) => change.kind)),
      removed: count(pack.removals.map((removal) => removal.kind)),
      topics: [
        for (final item in items)
          if (item.kind == DraftItemKind.studyset)
            if (pack.items[item.path] case {
              'payload': {'title': final String title},
            })
              title,
      ],
      files: files.length,
      bytes: files.fold(
        0,
        (sum, file) =>
            sum +
            switch (file) {
              {'byteSize': final int size} => size,
              _ => 0,
            },
      ),
    );
  }

  /// A summary as [toJson] wrote it; what it can't read counts nothing.
  factory fromJson(Map<String, Object?> json) {
    Map<DraftItemKind, int> counts(Object? json) => {
      if (json case final Map<String, Object?> counts)
        for (final MapEntry(:key, :value) in counts.entries)
          if ((DraftItemKind.values.asNameMap()[key], value) case (
            final kind?,
            final int count,
          ))
            kind: count,
    };
    return DraftSummary(
      added: counts(json['added']),
      changed: counts(json['changed']),
      removed: counts(json['removed']),
      topics: [
        if (json['topics'] case final List<Object?> topics)
          for (final topic in topics)
            if (topic case final String title) title,
      ],
      files: switch (json['files']) {
        final int files => files,
        _ => 0,
      },
      bytes: switch (json['bytes']) {
        final int bytes => bytes,
        _ => 0,
      },
    );
  }

  /// The summary as a thread's payload holds it.
  Map<String, Object?> toJson() => {
    'added': {
      for (final MapEntry(:key, :value) in added.entries) key.name: value,
    },
    'changed': {
      for (final MapEntry(:key, :value) in changed.entries) key.name: value,
    },
    'removed': {
      for (final MapEntry(:key, :value) in removed.entries) key.name: value,
    },
    'topics': topics,
    'files': files,
    'bytes': bytes,
  };

  @override
  List<Object?> get props => [added, changed, removed, topics, files, bytes];
}

/// The new items of [pack], in its order; the files' index isn't one.
/// Throws a [FormatException] for a path that names none.
List<DraftItem> draftItemsOf(DraftPack pack) => [
  for (final path in pack.items.keys)
    if (path != 'files.json') _itemAt(path, pack),
];

/// The folders a release's kinds of item are kept in.
const _kindFolders = {
  'cards': DraftItemKind.card,
  'notes': DraftItemKind.note,
  'paths': DraftItemKind.path,
  'pdfs': DraftItemKind.pdf,
};

DraftItem _itemAt(String path, DraftPack pack) {
  final segments = path.split('/');
  if (segments.any((s) => s.isEmpty || s == '.' || s == '..') ||
      !segments.last.endsWith('.json')) {
    throw FormatException('Not a path of a draft.', path);
  }
  final id = switch (pack.items[path]) {
    {'id': final String id} when id.isNotEmpty => id,
    _ => throw FormatException('An item without its ID.', path),
  };
  final kindAt = segments.indexWhere(_kindFolders.containsKey);
  // The studyset a folder is: its last part, or the shared one.
  String studysetOf(Iterable<String> folder) =>
      folder.isEmpty ? pack.studysetId : folder.last;
  final folder = segments.take(kindAt < 0 ? segments.length - 1 : kindAt);
  final (kind, container) = switch (kindAt < 0 ? null : segments[kindAt]) {
    null when segments.last == 'studyset.json' && folder.isNotEmpty => (
      DraftItemKind.studyset,
      studysetOf(folder.take(folder.length - 1)),
    ),
    'paths'
        when segments.length == kindAt + 3 && segments.last == 'path.json' =>
      (DraftItemKind.path, studysetOf(folder)),
    // `paths/<path id>/steps/<id>.json`
    'paths'
        when segments.length == kindAt + 4 && segments[kindAt + 2] == 'steps' =>
      (DraftItemKind.step, segments[kindAt + 1]),
    final String folderName
        when folderName != 'paths' && segments.length == kindAt + 2 =>
      (_kindFolders[folderName]!, studysetOf(folder)),
    _ => throw FormatException('Not a path of a draft.', path),
  };
  return (kind: kind, id: id, container: container, path: path);
}

/// What a draft's thread names (D4, D15): its pack, by the asset ID it has
/// in the writer's own space and its SHA-256 as written (a readable pack is
/// checked against it), the [files] it brings by their asset IDs there,
/// which the deciders fetch through the thread, and its [summary].
final class const DraftRef({
  required final String pack,
  required final String sha256,
  final List<String> files = const [],
  final DraftSummary summary = const DraftSummary(),
}) with Equatable {
  /// A reference as [toJson] wrote it; null for one this app can't read.
  static DraftRef? fromJson(Object? json) => switch (json) {
    {
      'pack': final String pack,
      'sha256': final String sha256,
      'files': final List<Object?> files,
    }
        when files.every((file) => file is String) =>
      DraftRef(
        pack: pack,
        sha256: sha256,
        files: [for (final file in files) file! as String],
        summary: switch (json['summary']) {
          final Map<String, Object?> summary => DraftSummary.fromJson(summary),
          _ => const DraftSummary(),
        },
      ),
    _ => null,
  };

  /// The reference as a thread's payload holds it.
  Map<String, Object?> toJson() => {
    'pack': pack,
    'sha256': sha256,
    'files': files,
    'summary': summary.toJson(),
  };

  @override
  List<Object?> get props => [pack, sha256, files, summary];
}
