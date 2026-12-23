import 'package:equatable/equatable.dart';

/// What kind of item an [UnsettledItem] is.
enum UnsettledKind() {
  card,
  note,
  step,
}

/// A card, note or learning path's step with changes from two devices that
/// differ on the same side: its person settles it before publishing. Where
/// it is: its [studysetId], and a step's [pathId].
final class const UnsettledItem({
  required final UnsettledKind kind,
  required final String id,
  required final String studysetId,

  /// What it shows as: a card's front, a note's or step's title.
  required final String title,
  final String? pathId,
}) with Equatable {
  @override
  List<Object?> get props => [kind, id, studysetId, title, pathId];
}
