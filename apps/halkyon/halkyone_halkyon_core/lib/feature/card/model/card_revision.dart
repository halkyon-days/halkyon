import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

/// One version of a card's content, never changed once written (ADR 0001,
/// rule 2): editing appends a revision whose [parents] are the versions it
/// replaces.
final class const CardRevision({
  /// A UUID v7, made on the device that wrote it; ids sort by creation.
  @override required final String id,

  /// The revisions this one replaces: none for a card's first, several when
  /// it resolves a conflict.
  @override required final Set<String> parents,

  /// The card's content as of this revision.
  @override required final CardContent content,
}) with Equatable implements Revision<CardContent> {
  @override
  List<Object?> get props => [id, parents, content];
}
