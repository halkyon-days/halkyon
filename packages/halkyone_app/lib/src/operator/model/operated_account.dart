import 'package:equatable/equatable.dart';

/// An account as the instance's operator sees it (Halkyon's ADR
/// 0021, point 3): what the instance knows of it, never its content.
final class const OperatedAccount({
  /// Its ID, which the operator's calls name it by.
  required final String id,

  /// Its handle; null for an account without one yet.
  final String? handle,

  /// When it was made.
  required final DateTime since,
  final bool isOperator = false,

  /// Since when it waits, new or suspended; null where it doesn't.
  final DateTime? waitingSince,

  /// The words the operator reads out while it waits, for its person to
  /// match (D33); null where it doesn't wait.
  final List<String>? words,

  /// Whether it waits suspended, approved before.
  final bool suspended = false,
}) with Equatable {
  /// Whether it waits for the operator, new or suspended.
  bool get waits => waitingSince != null;

  @override
  List<Object?> get props => [
    id,
    handle,
    since,
    isOperator,
    waitingSince,
    words,
    suspended,
  ];
}

/// How many accounts the operator's screen lists, each a row of its
/// overview (Halkyon's ADR 0021, D62).
final class const OperatorCounts({
  /// The accounts that wait, new or suspended.
  final int waiting = 0,

  /// The instance's operators.
  final int operators = 0,

  /// Every account.
  final int accounts = 0,
}) with Equatable {
  @override
  List<Object?> get props => [waiting, operators, accounts];
}

/// How many accounts a page of the operator's lists holds at most, as the
/// instance gives them (D62).
const operatorPageSize = 50;

/// Why something the operator asked for failed; nothing changed.
enum OperatorProblem() {
  /// No such account, or none that waits as it was to.
  notFound,

  /// An operator can't be suspended: their role is taken back first.
  isOperator,

  /// The last operator stays.
  lastOperator,

  /// No assistant of this ID is set in `deploy/assistants.env` (any more).
  assistantNotSet,

  /// A limit below 0.
  invalidLimit,

  /// The account is an agent (Halkyon's ADR 0044, D45): never an operator,
  /// and granted no assistant.
  isAgent,

  /// The signed-in person is no operator here (any more).
  notAllowed,

  /// Anything else, such as no connection.
  failed,
}

/// Something the operator asked for failed, as [problem] says.
final class const OperatorFailed(final OperatorProblem problem)
    with Equatable
    implements Exception {
  @override
  List<Object?> get props => [problem];

  @override
  String toString() => 'OperatorFailed(${problem.name})';
}
