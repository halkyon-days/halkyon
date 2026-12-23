import 'package:halkyone_llm/src/conversation.dart';

/// Why a request failed: what the stream ends with instead of [LlmFinished].
final class const LlmFailure({
  /// What went wrong, as the app tells it.
  required final LlmFailureKind kind,

  /// The provider's own words, or the error caught, for the logs. Neither
  /// the request nor the answer is ever in it.
  required final String detail,

  /// The HTTP status, where a provider answered with one.
  final int? status,

  /// How long the provider asks to wait before trying again, where it says.
  final Duration? retryAfter,

  /// What the provider had counted before the failure, which is still
  /// billed: the request's tokens and what was written of the answer.
  final LlmUsage usage = LlmUsage.none,
}) implements Exception {
  @override
  String toString() =>
      'LlmFailure(${kind.name}${status == null ? '' : ', $status'}: $detail)';
}

/// What went wrong with a request.
enum LlmFailureKind() {
  /// The provider refuses the key: wrong, revoked, without access to the
  /// model, or its account out of credit or past its spending limit.
  key,

  /// Too many requests on the key for now; [LlmFailure.retryAfter] may say
  /// how long to wait.
  rateLimited,

  /// The provider is overloaded or its service down for now.
  unavailable,

  /// The provider refused the request itself: a model it doesn't have, a
  /// request too large for the model, or one it can't read.
  request,

  /// The provider failed on its side.
  provider,

  /// The provider couldn't be reached, or the connection broke or went
  /// silent.
  network,

  /// The provider's reply couldn't be read, or ended before the answer did.
  malformed,
}
