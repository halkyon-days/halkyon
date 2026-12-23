import 'dart:async';

import 'package:halkyone_app/src/operator/data/instance_operator_gateway.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// What the instance's operators do there (Halkyon's ADR 0021, D21 to
/// D24), as the app's screens use it: the accounts that wait, approved or
/// refused, accounts found and suspended, and who operates. Refusals are
/// [OperatorFailed]s.
class InstanceOperatorRepository(final InstanceOperatorGateway _gateway) {
  final _changes = StreamController<void>.broadcast();

  /// Every change made through this repository, for what counts the
  /// accounts that wait to count them anew.
  Stream<void> get changes => _changes.stream;

  /// How many accounts wait, where the signed-in person operates the
  /// instance; null where they don't.
  Future<int?> operating() => _gateway.operating();

  /// How many wait, operate and have an account.
  Future<OperatorCounts> counts() => _gateway.counts();

  /// The accounts that wait, new or suspended, the longest waiting first,
  /// a page from [offset] on.
  Future<List<OperatedAccount>> waiting({int offset = 0}) =>
      _gateway.waiting(offset: offset);

  /// Approves [account], new or suspended, once its person confirmed the
  /// words the operator read out (D33).
  Future<void> approve(String account) => _changing(_gateway.approve(account));

  /// Refuses [account], new: deleted with all it has.
  Future<void> refuse(String account) => _changing(_gateway.refuse(account));

  /// The accounts whose handle starts with [start] (an `@` before it
  /// left out; every one for nothing typed), by handle, a page from
  /// [offset] on.
  Future<List<OperatedAccount>> accountsStartingWith(
    String start, {
    int offset = 0,
  }) => _gateway.accountsStartingWith(
    start.trim().replaceFirst(RegExp('^@'), ''),
    offset: offset,
  );

  /// The accounts a handle typed as [start] suggests to name an operator,
  /// at most [count]: those not operating yet whose handle starts so (one
  /// that waits is approved with it); none for nothing typed (D61).
  Future<List<OperatedAccount>> appointable(String start, {int count = 5}) =>
      suggestedAccounts(
        _gateway,
        start,
        eligible: (account) => !account.isOperator,
        count: count,
      );

  /// Suspends [account]: signed out everywhere, it waits.
  Future<void> suspend(String account) => _changing(_gateway.suspend(account));

  /// Who operates the instance, by handle.
  Future<List<OperatedAccount>> operators() => _gateway.operators();

  /// Names the account with [handle] (an `@` before it left out) an
  /// operator; one that waits is approved with it.
  Future<void> appoint(String handle) => _changing(
    _gateway.appoint(handle.trim().replaceFirst(RegExp('^@'), '')),
  );

  /// Takes the role back from [account].
  Future<void> takeBack(String account) =>
      _changing(_gateway.takeBack(account));

  Future<void> _changing(Future<void> change) async {
    await change;
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  /// Closes [changes]; the owner calls it as it closes.
  Future<void> dispose() async {
    // Not awaited: a broadcast stream's close completes in the root zone,
    // which a widget test's fake clock never reaches.
    unawaited(_changes.close());
  }
}

/// The accounts of [gateway] a handle typed as [start] suggests, at most
/// [count]: those [eligible] whose handle starts so, by handle; none for
/// nothing typed (Halkyon's ADR 0021, D61).
Future<List<OperatedAccount>> suggestedAccounts(
  InstanceOperatorGateway gateway,
  String start, {
  required bool Function(OperatedAccount account) eligible,
  required int count,
}) async {
  final typed = start.trim().replaceFirst(RegExp('^@'), '');
  if (typed.isEmpty) {
    return const [];
  }
  return (await gateway.accountsStartingWith(typed, offset: 0))
      .where((account) => account.handle != null && eligible(account))
      .take(count)
      .toList();
}
