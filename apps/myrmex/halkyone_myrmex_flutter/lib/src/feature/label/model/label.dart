import 'package:equatable/equatable.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// What a label is (ADR 0033, D6): its [name], its [color] from halkyone_ui's
/// palette (D9) and its [position] among the others.
final class const LabelContent({
  required final String name,
  final PaletteColor? color,
  final double position = 0,

  /// Whether Browse lists it among the favourites (D35).
  final bool favorite = false,
}) with Equatable {
  LabelContent favoured({required bool favorite}) => LabelContent(
    name: name,
    color: color,
    position: position,
    favorite: favorite,
  );

  @override
  List<Object?> get props => [name, color, position, favorite];
}

/// A label as kept: its [id], and [content] null where it doesn't open.
final class const StoredLabel(final String id, final LabelContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
