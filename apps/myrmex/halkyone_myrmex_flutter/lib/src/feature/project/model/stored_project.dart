import 'package:equatable/equatable.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';

/// A project as the person's devices keep it: its [id], whether it is their
/// [inbox], the shared space it is in ([sharedIn], ADR 0052; null for their
/// own), whether they only view it there ([viewOnly], D12), and what it
/// is, or [content] null where it doesn't open here: shown as locked,
/// never half.
final class const StoredProject(
  final String id,
  final ProjectContent? content, {
  final bool inbox = false,
  final String? sharedIn,
  final bool viewOnly = false,
}) with Equatable {
  /// Whether it is in a space shared with others.
  bool get isShared => sharedIn != null;

  @override
  List<Object?> get props => [id, content, inbox, sharedIn, viewOnly];
}
