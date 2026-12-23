import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

/// A card the composer holds that isn't stored as it is there: a new one, or
/// the edit of a stored one, kept on the device until it is (ADR 0064).
final class const KeptCard({
  /// The id the composer gave it.
  required final String id,

  /// The studyset it is written in.
  required final String studysetId,

  /// The stored card it is an edit of; null for a new card.
  final String? cardId,

  /// The content as the person has it.
  required final CardContent content,

  /// The revisions an edit started from.
  required final Set<String> base,

  /// The ids of the tags the person gave it.
  required final Set<String> tagIds,

  /// The ids of the tags it had as stored.
  required final Set<String> savedTagIds,

  /// The names of tags it is to have that don't exist yet.
  required final List<String> newTagNames,

  /// The fields in conflict the person chose a version for.
  required final Set<CardField> resolved,
}) with Equatable {
  /// What it is kept under: there is one edit of a stored card.
  String get key => cardId ?? id;

  @override
  List<Object?> get props => [
    id,
    studysetId,
    cardId,
    content,
    base,
    tagIds,
    savedTagIds,
    newTagNames,
    resolved,
  ];
}
