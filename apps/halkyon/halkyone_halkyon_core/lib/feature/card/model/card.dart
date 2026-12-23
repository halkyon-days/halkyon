import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

/// A flashcard as the app shows it: its revisions merged (`mergeRevisions`).
final class const Card({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// Where the card stands in its studyset: a fractional index.
  required final String position,

  /// The current content. For a field in [conflicts], the newest version
  /// shows until the person chooses.
  required final CardContent content,

  /// The revisions the next save replaces: all current heads.
  required final Set<String> heads,

  /// When the card was buried, in UTC; null while it isn't ([isBuried]).
  final DateTime? buriedAt,

  /// The fields changed differently on different devices, with every
  /// version, oldest first.
  final Map<CardField, List<Object?>> conflicts = const {},

  /// Whether an assistant wrote it and nobody edited it since: its only
  /// revision is its first, which says so (`madeByAssistantOrigins`).
  final bool madeByAssistant = false,
}) with Equatable {
  /// Whether devices changed a field differently and the person has to
  /// choose.
  bool get hasConflict => conflicts.isNotEmpty;

  /// Whether the card is set aside for the local day that began at
  /// [startOfToday]: buried since then.
  bool isBuried(DateTime startOfToday) => switch (buriedAt) {
    final at? => !at.isBefore(startOfToday),
    null => false,
  };

  @override
  List<Object?> get props => [
    id,
    position,
    content,
    heads,
    buriedAt,
    conflicts,
    madeByAssistant,
  ];
}
