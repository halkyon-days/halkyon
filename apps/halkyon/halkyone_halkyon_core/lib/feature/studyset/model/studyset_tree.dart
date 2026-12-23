import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';

/// The studysets of [all] that show at the top level, in their order: those
/// without a parent, those whose parent is gone (deleted, or not synced
/// here yet), and those in a cycle, which two devices moving studysets into
/// each other at once can make (ADR 0004). Everything else sits inside one
/// of them.
List<Studyset> topLevel(List<Studyset> all) {
  final byId = {for (final studyset in all) studyset.id: studyset};
  return [
    for (final studyset in all)
      if (_isTopLevel(studyset, byId)) studyset,
  ];
}

bool _isTopLevel(Studyset studyset, Map<String, Studyset> byId) {
  final parentId = studyset.parentId;
  if (parentId == null || !byId.containsKey(parentId)) {
    return true;
  }
  // In a cycle, following the parents leads back to the studyset itself. A
  // chain that ends, or loops without it, has it inside something else.
  final seen = <String>{};
  String? current = parentId;
  while (current != null && seen.add(current)) {
    if (current == studyset.id) {
      return true;
    }
    current = byId[current]?.parentId;
  }
  return false;
}

/// The studysets of [all] directly inside the studyset [parentId], in their
/// order: by position, and by id where two devices picked the same one.
List<Studyset> childrenOf(String parentId, List<Studyset> all) => [
  for (final studyset in all)
    if (studyset.parentId == parentId && studyset.id != parentId) studyset,
]..sort(_bySiblingOrder);

/// The ids of the studyset [id] and everything inside it: the studyset
/// first, then each child with its own subtree, in order (pre-order). A
/// cycle ends where it comes back.
List<String> subtreeOf(String id, List<Studyset> all) {
  final subtree = <String>[];
  final seen = <String>{};
  void visit(String id) {
    if (!seen.add(id)) {
      return;
    }
    subtree.add(id);
    for (final child in childrenOf(id, all)) {
      visit(child.id);
    }
  }

  visit(id);
  return subtree;
}

/// The ids of the studysets a session on the studyset [id] studies: its
/// subtree in tree order, without archived studysets and what is inside them
/// (ADR 0004); nothing when it is archived itself.
List<String> studiedIn(String id, List<Studyset> all) {
  final byId = {for (final studyset in all) studyset.id: studyset};
  final studied = <String>[];
  final seen = <String>{};
  void visit(String id) {
    final studyset = byId[id];
    if (studyset == null || studyset.isArchived || !seen.add(id)) {
      return;
    }
    studied.add(id);
    for (final child in childrenOf(id, all)) {
      visit(child.id);
    }
  }

  visit(id);
  return studied;
}

/// The studysets of [all] neither deleted nor inside a deleted one (decided
/// 2026-10-12): what every list, count and session sees, while the deleted
/// wait in Recently deleted.
List<Studyset> notDeleted(List<Studyset> all) {
  final waiting = {
    for (final studyset in all)
      if (studyset.isDeleted) ...subtreeOf(studyset.id, all),
  };
  return [
    for (final studyset in all)
      if (!waiting.contains(studyset.id)) studyset,
  ];
}

/// The studysets of [all] waiting in Recently deleted: those deleted
/// themselves and not inside another deleted one, which brings them back
/// when it is restored; the most recently deleted first.
List<Studyset> recentlyDeleted(List<Studyset> all) => [
  for (final studyset in all)
    if (studyset.isDeleted &&
        !ancestorsOf(studyset.id, all).any((ancestor) => ancestor.isDeleted))
      studyset,
]..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

/// The studysets the studyset [id] sits in, from the one showing at the top
/// level down to its parent; empty for a studyset at the top level itself.
List<Studyset> ancestorsOf(String id, List<Studyset> all) {
  final byId = {for (final studyset in all) studyset.id: studyset};
  final ancestors = <Studyset>[];
  var current = byId[id];
  // A studyset that isn't at the top level has its parent here and isn't
  // in a cycle, so climbing ends at one that is.
  while (current != null && !_isTopLevel(current, byId)) {
    current = byId[current.parentId];
    if (current != null) {
      ancestors.insert(0, current);
    }
  }
  return ancestors;
}

/// The studyset the studyset [id] is private by (ADR 0019): the farthest
/// of itself and the studysets it sits in that are private, with none
/// between them that isn't, which is its tree's top or a private topic
/// inside a readable tree; null for one that isn't private.
String? privateTopOf(String id, List<Studyset> all) {
  final studyset = all.where((each) => each.id == id).firstOrNull;
  if (studyset == null || !studyset.isPrivate) {
    return null;
  }
  var top = studyset;
  for (final ancestor in ancestorsOf(id, all).reversed) {
    if (!ancestor.isPrivate) {
      break;
    }
    top = ancestor;
  }
  return top.id;
}

int _bySiblingOrder(Studyset a, Studyset b) =>
    switch (a.position.compareTo(b.position)) {
      0 => a.id.compareTo(b.id),
      final order => order,
    };

/// The colour the studyset [id] shows: its own, or the nearest one of the
/// studysets it sits in; null when none of them has one.
String? colorNameOf(String id, List<Studyset> all) {
  final studyset = all.where((each) => each.id == id).firstOrNull;
  if (studyset?.content.colorName case final own?) {
    return own;
  }
  for (final ancestor in ancestorsOf(id, all).reversed) {
    if (ancestor.content.colorName case final inherited?) {
      return inherited;
    }
  }
  return null;
}

/// The subject the studyset [id] is filed under: its top studyset's, which
/// alone has one (decided by the developer, 10 Nov 2026); null where none
/// was chosen or it is one this app version doesn't know.
Subject? subjectOf(String id, List<Studyset> all) {
  final top =
      ancestorsOf(id, all).firstOrNull ??
      all.where((each) => each.id == id).firstOrNull;
  return Subject.byId(top?.content.subject);
}

/// The languages of a studyset's cards: of their fronts and of their backs,
/// as BCP 47 tags; either null when not given.
typedef StudysetLanguages = ({String? front, String? back});

/// The languages the studyset [id] is in: its own when it gives any, else
/// those of the nearest studyset it sits in that does; none when no one
/// does. A studyset gives its languages together, so a sub-studyset never
/// mixes its own front with an inherited back.
StudysetLanguages languagesOf(String id, List<Studyset> all) {
  StudysetLanguages? given(Studyset? studyset) => switch (studyset?.content) {
    final content?
        when content.frontLanguage != null || content.backLanguage != null =>
      (front: content.frontLanguage, back: content.backLanguage),
    _ => null,
  };
  final studyset = all.where((each) => each.id == id).firstOrNull;
  if (given(studyset) case final own?) {
    return own;
  }
  for (final ancestor in ancestorsOf(id, all).reversed) {
    if (given(ancestor) case final inherited?) {
      return inherited;
    }
  }
  return (front: null, back: null);
}

/// The language new code blocks in the studyset [id] start in: its own,
/// else that of the nearest studyset it sits in that has one; null when no
/// one does (Halkyon's ADR 0062, D10).
String? studysetCodeLanguage(String id, List<Studyset> all) {
  if (all.where((each) => each.id == id).firstOrNull?.content.codeLanguage
      case final own?) {
    return own;
  }
  for (final ancestor in ancestorsOf(id, all).reversed) {
    if (ancestor.content.codeLanguage case final inherited?) {
      return inherited;
    }
  }
  return null;
}
