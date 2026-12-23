import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/operator/operators.dart';
import 'package:serverpod/serverpod.dart';

/// What an instance's operators do in the app (Halkyon's ADR 0021,
/// D21, D22 and D34): the accounts that wait, approved or refused,
/// accounts found and suspended, and who else operates. The operator's
/// scope only the register's sessions carry, so a member refuses every
/// call. Refusals are `OperatorRefusedException`s.
class InstanceOperatorEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified, instanceOperator};

  /// How many wait, operate and have an account (D62).
  Future<OperatorCounts> counts(Session session) => operatorCounts(session);

  /// The accounts that wait, new or suspended, the longest waiting first,
  /// 50 from [offset] on, each with its handle and matching code.
  Future<List<AccountOverview>> waiting(
    Session session, {
    required int offset,
  }) => waitingAccounts(session, offset: offset);

  /// Approves [account], new or suspended; refused for one that doesn't
  /// wait (`OperatorRefusal.notFound`).
  Future<void> approve(Session session, {required UuidValue account}) =>
      approveAccount(session, account);

  /// Refuses [account], new and waiting, deleting it; refused for any other
  /// (`OperatorRefusal.notFound`).
  Future<void> refuse(Session session, {required UuidValue account}) =>
      refuseAccount(session, account);

  /// The accounts whose handle starts with [startingWith], whatever its
  /// case, by handle, 50 from [offset] on.
  Future<List<AccountOverview>> accounts(
    Session session, {
    required String startingWith,
    required int offset,
  }) => accountsStartingWith(session, startingWith, offset: offset);

  /// Suspends [account]: its sessions end everywhere, and it waits until
  /// approved anew. Refused for an operator (`OperatorRefusal.isOperator`)
  /// and for one unknown or waiting already (`OperatorRefusal.notFound`).
  Future<void> suspend(Session session, {required UuidValue account}) =>
      suspendAccount(session, account);

  /// The instance's operators, by handle.
  Future<List<AccountOverview>> operators(Session session) =>
      operatorAccounts(session);

  /// Names the account with [handle] an operator, approving it should it
  /// wait; refused for a handle nobody has (`OperatorRefusal.notFound`).
  Future<void> appoint(Session session, {required String handle}) =>
      nameOperator(session, handle);

  /// Takes the operator's role back from [account]; refused for one that
  /// isn't an operator (`OperatorRefusal.notFound`) and for the last
  /// (`OperatorRefusal.lastOperator`).
  Future<void> takeBack(Session session, {required UuidValue account}) =>
      takeBackOperator(session, account);
}
