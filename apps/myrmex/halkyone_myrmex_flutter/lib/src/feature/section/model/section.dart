import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

/// What a section of a project is (ADR 0033, D6): its [name], a
/// [description], the project it is in and its [position] there.
final class const SectionContent({
  required final String name,
  required final String projectId,
  final RichContent? description,
  final double position = 0,
}) with Equatable {
  SectionContent copyWith({
    String? name,
    String? projectId,
    RichContent? description,
    double? position,
  }) => SectionContent(
    name: name ?? this.name,
    projectId: projectId ?? this.projectId,
    description: description ?? this.description,
    position: position ?? this.position,
  );

  @override
  List<Object?> get props => [name, projectId, description, position];
}

/// A section as kept: its [id], and [content] null where it doesn't open.
final class const StoredSection(final String id, final SectionContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
