import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// The boundary to what the instance's operators do there (Halkyon's
/// ADR 0021, D21 to D24), on the signed-in person's session: refusals are
/// [OperatorFailed]s. Tests replace it with a fake.
abstract interface class InstanceOperatorGateway() {
  /// How many accounts wait, new or suspended, where the signed-in person
  /// operates the instance; null where they don't, or where it is a member
  /// of another's register (D34).
  Future<int?> operating();

  /// How many wait, operate and have an account (D62).
  Future<OperatorCounts> counts();

  /// The accounts that wait, new or suspended, the longest waiting first,
  /// [operatorPageSize] from [offset] on.
  Future<List<OperatedAccount>> waiting({required int offset});

  /// Approves [account], new or suspended: it signs in once more.
  Future<void> approve(String account);

  /// Refuses [account], new and waiting: it is deleted with all it has.
  Future<void> refuse(String account);

  /// The accounts whose handle starts with [start] (every one for nothing),
  /// by handle, [operatorPageSize] from [offset] on.
  Future<List<OperatedAccount>> accountsStartingWith(
    String start, {
    required int offset,
  });

  /// Suspends [account], no operator's: its sessions end, and it waits.
  Future<void> suspend(String account);

  /// Who operates the instance, by handle.
  Future<List<OperatedAccount>> operators();

  /// Names the account with [handle] an operator.
  Future<void> appoint(String handle);

  /// Takes the role back from [account], never from the last operator.
  Future<void> takeBack(String account);
}
