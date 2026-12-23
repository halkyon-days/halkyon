import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// The boundary to the assistants the instance's operator grants (Halkyon
/// Halkyon's ADR 0021, points 6 to 8), on the signed-in person's session:
/// failures are `AssistantFailed`s. Tests replace it with a fake.
abstract interface class AssistantGateway() {
  /// The assistants granted to the person, with their budget and what is
  /// used of it; none on a member of another's register (D43).
  Future<AssistantsOffer> offered();

  /// Records that the person agrees to what goes where with [assistant],
  /// its provider as it is now (D40).
  Future<void> agree(String assistant);

  /// Sends [request] to [assistant] through the instance, the answer
  /// streamed as halkyone_llm streams a provider's: the text in pieces, then
  /// the whole turn. A refusal or failure ends it as an `AssistantFailed`;
  /// cancelling stops the answer coming, which the instance still counts.
  Stream<LlmEvent> ask(String assistant, LlmRequest request);

  /// What the person used, month by month, the latest first.
  Future<List<AssistantUse>> figures();
}

/// The boundary to granting assistants (Halkyon's ADR 0021, points 2,
/// 6 and 8, D58), on the operator's session: refusals are `OperatorFailed`s.
abstract interface class AssistantOperatorGateway() {
  /// The assistants set in `deploy/assistants.env`, without their keys, and
  /// how many people have any.
  Future<AssistantsSetUp> setUp();

  /// The people with an assistant whose handle starts with [startingWith]
  /// (every one for nothing), by handle, a page from [offset] on.
  Future<List<AssistantGrantee>> grantees({
    required String startingWith,
    required int offset,
  });

  /// Those of [accounts] with an assistant or a budget.
  Future<List<AssistantGrantee>> granteesOf(List<String> accounts);

  /// Grants each of [accounts] each of [assistants] they lack, their
  /// agreements to the others kept, and sets each one's budget to [budget].
  Future<void> grant({
    required List<String> accounts,
    required List<String> assistants,
    required AssistantBudget budget,
  });

  /// Gives [account] exactly [assistants] and [budget].
  Future<void> change({
    required String account,
    required List<String> assistants,
    required AssistantBudget budget,
  });

  /// Takes every assistant and the budget back from [account].
  Future<void> revoke(String account);

  /// Everyone's use in the UTC month [month] is in, per person and
  /// assistant.
  Future<List<AssistantUse>> figures(DateTime month);
}
