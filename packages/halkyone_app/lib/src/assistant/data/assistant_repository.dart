import 'dart:async';

import 'package:halkyone_app/src/assistant/data/assistant_gateway.dart';
import 'package:halkyone_app/src/assistant/data/own_key_failure.dart';
import 'package:halkyone_app/src/assistant/model/assistant_failed.dart';
import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/assistant/model/own_assistant.dart';
import 'package:halkyone_app/src/operator/data/instance_operator_gateway.dart';
import 'package:halkyone_app/src/operator/data/instance_operator_repository.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// Who answers a question (Halkyon's ADR 0021, point 7): an assistant
/// the operator granted, asked through the instance, or one with the
/// person's own key, asked directly (point 10). Features ask either alike.
sealed class const AssistantChoice() {
  /// The name people see.
  String get name;

  /// The host that receives what is asked.
  String get host;

  /// Whether it reads images.
  bool get images;

  /// The efforts a question may ask it at, from the least (D63); empty:
  /// none to choose.
  List<LlmEffort> get efforts;

  /// The effort a question takes unless it names one; null: the model's
  /// own.
  LlmEffort? get effort;

  /// The ceiling on output tokens a question at [asked] asks for, its
  /// thinking within it.
  int outputCeilingAt(LlmEffort? asked);

  /// How strong it is beside the others, 1 to 3 (D71); null where nothing
  /// tells, as for the person's own.
  int? get strength;
}

/// An assistant the operator granted, asked through the instance.
final class const GrantedAssistant(final OfferedAssistant assistant)
    extends AssistantChoice {
  @override
  String get name => assistant.name;

  @override
  String get host => assistant.host;

  @override
  bool get images => assistant.images;

  @override
  List<LlmEffort> get efforts => assistant.efforts;

  @override
  LlmEffort? get effort => assistant.effort;

  @override
  int? get strength => assistant.strength;

  /// The effort's, as the instance bounds it.
  @override
  int outputCeilingAt(LlmEffort? asked) =>
      (asked ?? effort)?.outputCeiling ?? LlmEffort.defaultOutputCeiling;
}

/// An assistant with the person's own key, asked directly: the instance
/// sees neither the key nor what is asked, and counts nothing.
final class const PersonalAssistant(final OwnAssistant assistant)
    extends AssistantChoice {
  /// The ceiling every question to one asks for: a long explanation, which
  /// any model takes, as nobody knows how far the person's model goes.
  static const outputCeiling = 4096;

  @override
  String get name => assistant.name;

  @override
  String get host => assistant.host;

  @override
  bool get images => assistant.images;

  @override
  List<LlmEffort> get efforts => const [];

  @override
  LlmEffort? get effort => null;

  @override
  int? get strength => null;

  @override
  int outputCeilingAt(LlmEffort? asked) => outputCeiling;
}

/// The assistants the signed-in person may ask (Halkyon's ADR 0021):
/// those the operator granted, agreed to once, their use, and asking
/// either kind. Failures are [AssistantFailed]s.
class AssistantRepository(
  final AssistantGateway _gateway, {

  /// What asks a personal key's provider; one over HTTP unless given.
  LlmClient? llm,
}) {
  final LlmClient _llm = llm ?? LlmClient();
  final _changes = StreamController<void>.broadcast();

  /// Every agreement made through this repository, for what shows the
  /// assistants to read them anew.
  Stream<void> get changes => _changes.stream;

  /// The assistants granted to the person, with their budget and what is
  /// used of it.
  Future<AssistantsOffer> offered() => _gateway.offered();

  /// Records that the person agrees to what goes where with [assistant].
  Future<void> agree(String assistant) async {
    await _gateway.agree(assistant);
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  /// What the person used, month by month, the latest first.
  Future<List<AssistantUse>> figures() => _gateway.figures();

  /// Asks [choice] [request], the answer streamed: the text in pieces, then
  /// the whole turn; a failure ends it as an [AssistantFailed]. A personal
  /// key's provider gets no person's ID: it knows its key's owner.
  Stream<LlmEvent> ask(AssistantChoice choice, LlmRequest request) =>
      switch (choice) {
        GrantedAssistant(:final assistant) => _gateway.ask(
          assistant.id,
          request,
        ),
        PersonalAssistant(:final assistant) => _askDirectly(
          assistant,
          request,
        ),
      };

  Stream<LlmEvent> _askDirectly(OwnAssistant assistant, LlmRequest request) {
    final LlmEndpoint endpoint;
    try {
      endpoint = assistant.endpoint;
    } on FormatException {
      return Stream.error(
        const AssistantFailed(AssistantProblem.providerFailed),
      );
    }
    return _llm
        .send(
          endpoint,
          // No effort: the person's own key gets none to choose from.
          LlmRequest(
            messages: request.messages,
            maxOutputTokens: request.maxOutputTokens,
            system: request.system,
            tools: request.tools,
          ),
        )
        .handleError(
          (Object error) => throw switch (error) {
            final LlmFailure failure => ownKeyFailureOf(failure),
            _ => const AssistantFailed(AssistantProblem.failed),
          },
        );
  }

  /// Closes [changes] and the HTTP client; the owner calls it as it closes.
  Future<void> dispose() async {
    // Not awaited: a broadcast stream's close completes in the root zone,
    // which a widget test's fake clock never reaches.
    unawaited(_changes.close());
    _llm.close();
  }
}

/// Granting assistants (Halkyon's ADR 0021, points 2, 6 and 8, D58),
/// as the operator's screens use it. Refusals are [OperatorFailed]s.
class AssistantOperatorRepository(
  final AssistantOperatorGateway _gateway,

  /// Where the accounts to grant to are found by their handles.
  final InstanceOperatorGateway _accounts,
) {
  final _changes = StreamController<void>.broadcast();

  /// Every change made through this repository.
  Stream<void> get changes => _changes.stream;

  /// The assistants set, without their keys, and how many people have any.
  Future<AssistantsSetUp> setUp() => _gateway.setUp();

  /// The people with an assistant whose handle starts with [start] (an `@`
  /// before it left out; every one for nothing typed), by handle, a page
  /// from [offset] on.
  Future<List<AssistantGrantee>> grantees(String start, {int offset = 0}) =>
      _gateway.grantees(
        startingWith: start.trim().replaceFirst(RegExp('^@'), ''),
        offset: offset,
      );

  /// The accounts a handle typed as [start] suggests to grant to, at most
  /// [count]: approved and not suspended, whose handle starts so; none for
  /// nothing typed (D61).
  Future<List<OperatedAccount>> grantable(String start, {int count = 5}) =>
      suggestedAccounts(
        _accounts,
        start,
        eligible: (account) => !account.waits,
        count: count,
      );

  /// Those of [accounts] with an assistant or a budget: whose budget a
  /// grant to them replaces.
  Future<List<AssistantGrantee>> granteesOf(List<String> accounts) =>
      accounts.isEmpty ? Future.value(const []) : _gateway.granteesOf(accounts);

  /// Grants each of [accounts] each of [assistants] they lack, the
  /// agreements to the others kept, and sets each one's budget to [budget].
  Future<void> grant({
    required List<String> accounts,
    required List<String> assistants,
    required AssistantBudget budget,
  }) => _changing(
    _gateway.grant(accounts: accounts, assistants: assistants, budget: budget),
  );

  /// Gives [account] exactly [assistants] and [budget]; the agreements to
  /// those kept stay.
  Future<void> change({
    required String account,
    required List<String> assistants,
    required AssistantBudget budget,
  }) => _changing(
    _gateway.change(account: account, assistants: assistants, budget: budget),
  );

  /// Takes every assistant and the budget back from [account].
  Future<void> revoke(String account) => _changing(_gateway.revoke(account));

  /// Everyone's use in the UTC month [month] is in.
  Future<List<AssistantUse>> figures(DateTime month) =>
      _gateway.figures(utcMonthOf(month));

  Future<void> _changing(Future<void> change) async {
    await change;
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  /// Closes [changes]; the owner calls it as it closes.
  Future<void> dispose() async {
    unawaited(_changes.close());
  }
}

/// Where a person's own assistants are kept (Halkyon's ADR 0021,
/// point 10): an app's settings, sealed with the person's key, which each
/// app keeps in its own way.
abstract interface class OwnAssistantStore() {
  /// The person's own assistants now and after every change, in the order
  /// added.
  Stream<List<OwnAssistant>> watch();

  /// Keeps [assistant], in place of the one with its ID where there is one;
  /// refused ([OwnAssistantRefused]) where the settings wouldn't be sealed.
  Future<void> save(OwnAssistant assistant);

  /// Removes the assistant [id] names.
  Future<void> remove(String id);
}

/// A key wasn't kept: this device can't seal the person's settings, so the
/// instance could read it.
final class const OwnAssistantRefused() implements Exception {
  @override
  String toString() => 'OwnAssistantRefused()';
}
