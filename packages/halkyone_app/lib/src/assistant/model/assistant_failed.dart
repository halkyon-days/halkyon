import 'package:equatable/equatable.dart';

/// Why an assistant didn't answer, or why agreeing or reading figures
/// failed (Halkyon's ADR 0021): the instance's refusals, its
/// provider's failures, and a personal key's provider's.
enum AssistantProblem() {
  /// The operator granted it to nobody of this name (any more).
  notGranted,

  /// The person hasn't agreed to what goes where, as it is now.
  notAgreed,

  /// A day's or a month's limit of the person's budget is used up
  /// (`AssistantFailed.resetsAt`).
  limitReached,

  /// The question named an effort the assistant doesn't offer.
  invalidEffort,

  /// It reads no images.
  imagesNotRead,

  /// The question isn't one it can be sent.
  malformed,

  /// The question is too long, or holds too many or too large images.
  tooLarge,

  /// Too many questions are on their way at once.
  tooManyAtOnce,

  /// The provider refused the key: the operator's, or one's own.
  providerKey,

  /// The provider is busy or down (`AssistantFailed.retryAfter`).
  providerBusy,

  /// The provider refused the question.
  providerRefused,

  /// The provider failed otherwise.
  providerFailed,

  /// The signed-in person may not do this.
  notAllowed,

  /// Anything else, such as no connection.
  failed,
}

/// An assistant failed as [problem] says, with when its limit resets or
/// when to try again where the instance or provider says so.
final class const AssistantFailed(
  final AssistantProblem problem, {
  final DateTime? resetsAt,
  final Duration? retryAfter,
}) with Equatable implements Exception {
  @override
  List<Object?> get props => [problem, resetsAt, retryAfter];

  @override
  String toString() => 'AssistantFailed(${problem.name})';
}
