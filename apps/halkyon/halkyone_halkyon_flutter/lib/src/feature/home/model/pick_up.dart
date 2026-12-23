import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// A studyset to pick up learning in, on Home (decided 2026-11-02, after
/// Vaia's): one of the person's own at the top of the library, and when a
/// card in it or in its topics was last rated.
final class const PickUp({
  /// The studyset.
  required final Studyset studyset,

  /// When a card in it was last rated, in UTC.
  required final DateTime lastStudied,
}) with Equatable {
  @override
  List<Object?> get props => [studyset, lastStudied];
}

/// The studysets at the top of [studysets] (none deleted) that were
/// studied, the one studied last first: rated in [reviews], a card counted
/// in the studyset [studysetOfCard] gives it and in the studyset at the
/// top above that. A fresh start of a card is no studying, and an archived
/// studyset rests, as it falls due nowhere.
List<PickUp> pickUpOf(
  List<Studyset> studysets,
  Map<String, String> studysetOfCard,
  Iterable<Review> reviews,
) {
  final tops = {
    for (final studyset in topLevel(studysets))
      if (!studyset.isArchived) studyset.id: studyset,
  };
  final topOf = <String, String>{
    for (final top in tops.keys)
      for (final id in subtreeOf(top, studysets)) id: top,
  };
  final last = <String, DateTime>{};
  for (final review in reviews) {
    if (!review.mode.rates) {
      continue;
    }
    final top = topOf[studysetOfCard[review.cardId]];
    if (top == null) {
      continue;
    }
    final at = review.reviewedAt;
    if (last[top] case final before? when !at.isAfter(before)) {
      continue;
    }
    last[top] = at;
  }
  return [
    for (final MapEntry(key: id, value: at) in last.entries)
      PickUp(studyset: tops[id]!, lastStudied: at),
  ]..sort((a, b) => b.lastStudied.compareTo(a.lastStudied));
}
