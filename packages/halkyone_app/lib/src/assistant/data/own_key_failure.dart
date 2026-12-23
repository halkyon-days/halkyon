import 'package:halkyone_app/src/assistant/model/assistant_failed.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// A provider's [failure], answering a person's own key, as an
/// [AssistantFailed]: the key's, busy, the question refused, or failed.
AssistantFailed ownKeyFailureOf(LlmFailure failure) => AssistantFailed(
  switch (failure.kind) {
    LlmFailureKind.key => AssistantProblem.providerKey,
    LlmFailureKind.rateLimited ||
    LlmFailureKind.unavailable => AssistantProblem.providerBusy,
    LlmFailureKind.request => AssistantProblem.providerRefused,
    LlmFailureKind.network => AssistantProblem.failed,
    LlmFailureKind.provider ||
    LlmFailureKind.malformed => AssistantProblem.providerFailed,
  },
  retryAfter: failure.retryAfter,
);
