import 'package:equatable/equatable.dart';

/// An agent of the signed-in person's (Halkyon's ADR 0044, D6, D45): an
/// account of its own that a program signs in to with a token, a Viewer
/// alone where it is invited, suggesting rather than changing.
final class const Agent({
  /// Its account's ID, which the calls name it by.
  required final String id,

  /// What its owner called it.
  required final String name,

  /// Its handle, which it is invited by.
  required final String handle,

  /// When it was made.
  required final DateTime createdAt,

  /// When it last signed in with its token; null while never.
  final DateTime? lastUsedAt,

  /// Whether it has a token: taken back, none until a new one is made.
  final bool hasToken = true,

  /// Whether it set its public keys, as it does on its first start.
  final bool hasKeys = false,
}) with Equatable {
  @override
  List<Object?> get props => [
    id,
    name,
    handle,
    createdAt,
    lastUsedAt,
    hasToken,
    hasKeys,
  ];
}

/// An agent just made or given a new token, with the [token], which is
/// shown this once.
final class const MadeAgent({
  required final Agent agent,
  required final String token,
}) with Equatable {
  @override
  List<Object?> get props => [agent, token];
}

/// Why a call about agents failed.
enum AgentProblem() {
  /// The instance's operator switched agents off.
  agentsOff,

  /// The person has as many agents as they may (5).
  tooMany,

  /// The handle can't be one: its letters, its length.
  handleInvalid,

  /// The handle is kept back for the instance.
  handleReserved,

  /// Someone has the handle.
  handleTaken,

  /// Too many handles were tried within an hour.
  tooManyHandleChecks,

  /// The name is too long.
  nameTooLong,

  /// No agent of the person's is that (any more).
  notFound,

  /// Anything else, such as no connection.
  failed,
}

/// A call about agents failed, as [problem] says.
final class const AgentFailed(final AgentProblem problem)
    with Equatable
    implements Exception {
  @override
  List<Object?> get props => [problem];

  @override
  String toString() => 'AgentFailed(${problem.name})';
}

/// How many agents one person may have, as the instance allows.
const maxAgents = 5;
