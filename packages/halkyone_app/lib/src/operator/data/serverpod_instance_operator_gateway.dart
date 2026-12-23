import 'package:halkyone_app/src/operator/data/instance_operator_gateway.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:serverpod_client/serverpod_client.dart';

/// [InstanceOperatorGateway] on the module's endpoints of an app's client
/// ([_base], `client.modules.base`), as the device's person.
class ServerpodInstanceOperatorGateway(final protocol.Caller _base)
    implements InstanceOperatorGateway {
  @override
  Future<int?> operating() => operatorCall(_base.account.operating);

  @override
  Future<OperatorCounts> counts() => operatorCall(() async {
    final counts = await _base.instanceOperator.counts();
    return OperatorCounts(
      waiting: counts.waiting,
      operators: counts.operators,
      accounts: counts.accounts,
    );
  });

  @override
  Future<List<OperatedAccount>> waiting({required int offset}) => operatorCall(
    () async => [
      ...(await _base.instanceOperator.waiting(offset: offset)).map(_of),
    ],
  );

  @override
  Future<void> approve(String account) => operatorCall(
    () => _base.instanceOperator.approve(account: _idOf(account)),
  );

  @override
  Future<void> refuse(String account) => operatorCall(
    () => _base.instanceOperator.refuse(account: _idOf(account)),
  );

  @override
  Future<List<OperatedAccount>> accountsStartingWith(
    String start, {
    required int offset,
  }) => operatorCall(
    () async => [
      ...(await _base.instanceOperator.accounts(
        startingWith: start,
        offset: offset,
      )).map(_of),
    ],
  );

  @override
  Future<void> suspend(String account) => operatorCall(
    () => _base.instanceOperator.suspend(account: _idOf(account)),
  );

  @override
  Future<List<OperatedAccount>> operators() => operatorCall(
    () async => [...(await _base.instanceOperator.operators()).map(_of)],
  );

  @override
  Future<void> appoint(String handle) =>
      operatorCall(() => _base.instanceOperator.appoint(handle: handle));

  @override
  Future<void> takeBack(String account) => operatorCall(
    () => _base.instanceOperator.takeBack(account: _idOf(account)),
  );

  static UuidValue _idOf(String account) => UuidValue.withValidation(account);

  static OperatedAccount _of(protocol.AccountOverview overview) =>
      OperatedAccount(
        id: overview.account.uuid,
        handle: overview.handle,
        since: overview.since,
        isOperator: overview.isOperator,
        waitingSince: overview.waitingSince,
        words: switch (overview.words) {
          final words? => List.unmodifiable(words),
          null => null,
        },
        suspended: overview.suspended,
      );
}

/// What [call] gives, an operator's call; the instance's refusals, and
/// failing to reach it, as [OperatorFailed].
Future<T> operatorCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on protocol.OperatorRefusedException catch (refusal) {
    throw OperatorFailed(switch (refusal.reason) {
      protocol.OperatorRefusal.notFound => OperatorProblem.notFound,
      protocol.OperatorRefusal.isOperator => OperatorProblem.isOperator,
      protocol.OperatorRefusal.lastOperator => OperatorProblem.lastOperator,
      protocol.OperatorRefusal.assistantNotSet =>
        OperatorProblem.assistantNotSet,
      protocol.OperatorRefusal.invalidLimit => OperatorProblem.invalidLimit,
      protocol.OperatorRefusal.isAgent => OperatorProblem.isAgent,
    });
  } on ServerpodClientUnauthorized {
    throw const OperatorFailed(OperatorProblem.notAllowed);
  } on ServerpodClientForbidden {
    // A session without the operator's scope.
    throw const OperatorFailed(OperatorProblem.notAllowed);
  } on Exception {
    // No connection, a timeout.
    throw const OperatorFailed(OperatorProblem.failed);
  }
}
