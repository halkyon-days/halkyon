import 'package:equatable/equatable.dart';

/// Content whose fields merge separately when devices edited it while
/// offline (ADR 0003): a card's sides, a note's title and body.
abstract interface class MergeableContent<
  F,
  C extends MergeableContent<F, C>
>() {
  /// The value of [field].
  Object? operator [](F field);

  /// This content with [field] set to [value], which must be of the field's
  /// kind.
  C withField(F field, Object? value);
}

/// One version of some content, never changed once written (ADR 0001,
/// rule 2): editing appends a revision whose [parents] are the versions it
/// replaces.
abstract interface class Revision<C>() {
  /// A UUID v7, made on the device that wrote it; ids sort by creation.
  String get id;

  /// The revisions this one replaces: none for the first, several when it
  /// resolves a conflict.
  Set<String> get parents;

  /// The content as of this revision.
  C get content;
}

/// Content merged from its revisions by [mergeRevisionsOf].
final class const Merged<F, C>({
  /// The current content. For a field in [conflicts], the newest version
  /// shows until the person chooses.
  required final C content,

  /// The current heads: what an edit of the merged content replaces.
  required final Set<String> heads,

  /// The fields changed differently on different devices, with every
  /// version, oldest first.
  final Map<F, List<Object?>> conflicts = const {},
}) with Equatable {
  @override
  List<Object?> get props => [content, heads, conflicts];
}

/// Merges [revisions] of one piece of content field by field (decided
/// 2026-09-30, ADR 0003), or null without any.
///
/// The heads are the revisions no other revision replaces. One head is the
/// current version. Several heads, from edits on different devices while
/// offline, merge field by field against their newest common ancestor: a
/// field only one of them changed takes that change, a field they changed
/// differently is a conflict. Nothing is merged silently inside a field.
/// Revisions whose parents haven't arrived yet count as they are.
Merged<F, C>? mergeRevisionsOf<F, C extends MergeableContent<F, C>>(
  Iterable<Revision<C>> revisions, {
  required List<F> fields,
}) {
  final byId = {for (final revision in revisions) revision.id: revision};
  if (byId.isEmpty) {
    return null;
  }
  final replaced = {for (final revision in byId.values) ...revision.parents};
  // UUID v7 ids sort by creation (ADR 0001, rule 7): the newest head is last.
  final heads = [
    for (final revision in byId.values)
      if (!replaced.contains(revision.id)) revision,
  ]..sort((a, b) => a.id.compareTo(b.id));
  if (heads.length == 1) {
    return Merged(content: heads.single.content, heads: {heads.single.id});
  }

  final base = _commonAncestor(heads, byId)?.content;
  var content = heads.last.content;
  final conflicts = <F, List<Object?>>{};
  for (final field in fields) {
    // What the heads changed this field to, oldest first, without repeats.
    final changed = <Object?>[];
    for (final head in heads) {
      final version = head.content[field];
      if (!_same(version, base?[field]) &&
          !changed.any((each) => _same(each, version))) {
        changed.add(version);
      }
    }
    switch (changed) {
      case []:
        // Unchanged everywhere; the newest head holds it already.
        break;
      case [final only]:
        content = content.withField(field, only);
      default:
        conflicts[field] = changed;
        content = content.withField(field, changed.last);
    }
  }
  return Merged(
    content: content,
    heads: {for (final head in heads) head.id},
    conflicts: conflicts,
  );
}

/// The newest revision all [heads] descend from, or null if they share none.
///
/// Of the common ancestors, only those no other common ancestor descends from
/// qualify; of those (possible after criss-cross merges), the newest.
Revision<C>? _commonAncestor<C>(
  List<Revision<C>> heads,
  Map<String, Revision<C>> byId,
) {
  Set<String> lineage(String id) {
    final seen = <String>{};
    final pending = [id];
    while (pending.isNotEmpty) {
      final next = pending.removeLast();
      if (byId.containsKey(next) && seen.add(next)) {
        pending.addAll(byId[next]!.parents);
      }
    }
    return seen;
  }

  final common = heads
      .map((head) => lineage(head.id))
      .reduce((a, b) => a.intersection(b));
  final nearest = [
    for (final candidate in common)
      if (!common.any(
        (other) => other != candidate && lineage(other).contains(candidate),
      ))
        candidate,
  ]..sort();
  return nearest.isEmpty ? null : byId[nearest.last];
}

/// Whether two values of a field are the same: lists by their elements.
bool _same(Object? a, Object? b) => switch ((a, b)) {
  (final List<Object?> a, final List<Object?> b) =>
    a.length == b.length &&
        [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((same) => same),
  _ => a == b,
};

/// What taking an update into content kept as revisions came to: a
/// dictionary's correction into a card, a release into a copy's card, note
/// or step.
enum UpdateTaken() {
  /// Nothing: the content can't take it.
  none,

  /// Taken whole.
  taken,

  /// Taken, but the person changed a side the update changed too: a
  /// conflict to settle.
  toSettle,
}
