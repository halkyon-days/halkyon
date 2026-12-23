import 'package:equatable/equatable.dart';

/// Someone writing in public (reports, suggestions, discussions), as their
/// public profile shows them.
final class const PublicPerson({
  required final String handle,
  final String displayName = '',
  final String? avatarUrl,

  /// For an agent (Halkyon's ADR 0044, D45), its owner's handle; null for a
  /// person.
  final String? agentOf,
}) with Equatable {
  /// How they are named: their display name, else their handle.
  String get name => displayName.isEmpty ? '@$handle' : displayName;

  @override
  List<Object?> get props => [handle, displayName, avatarUrl, agentOf];
}
