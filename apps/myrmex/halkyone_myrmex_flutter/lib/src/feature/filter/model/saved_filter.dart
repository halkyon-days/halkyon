import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// A filter the person keeps (ADR 0033, D35): its [name], its [query] in
/// `FilterQuery`'s language, its [color] from halkyone_ui's palette (D9) and
/// its [position] among the others.
final class const FilterContent({
  required final String name,
  required final String query,
  final RichContent? description,
  final PaletteColor? color,
  final bool favorite = false,
  final double position = 0,
}) with Equatable {
  FilterContent copyWith({
    bool? favorite,
    double? position,
  }) => FilterContent(
    name: name,
    query: query,
    description: description,
    color: color,
    favorite: favorite ?? this.favorite,
    position: position ?? this.position,
  );

  @override
  List<Object?> get props => [
    name,
    query,
    description,
    color,
    favorite,
    position,
  ];
}

/// A filter as kept: its [id], and [content] null where it doesn't open.
final class const StoredFilter(final String id, final FilterContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
