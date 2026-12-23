import 'package:halkyone_app/src/operator/data/instance_operator_gateway.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// An [InstanceOperatorGateway] without a server, as the instance's
/// register behaves in what an operator sees (Halkyon's ADR 0021):
/// the device's person operates it where [operates], and its [accounts]
/// are by ID. [failing] makes every call fail.
class FakeInstanceOperatorGateway() implements InstanceOperatorGateway {
  /// Whether the device's person operates the instance.
  bool operates = false;

  /// The instance's accounts, by ID.
  final accounts = <String, OperatedAccount>{};

  /// The calls made, by name and what they named, in order.
  final calls = <String>[];

  /// Thrown by every call while set.
  OperatorFailed? failing;

  /// Adds an account as the instance has it.
  void add(OperatedAccount account) => accounts[account.id] = account;

  Future<T> _call<T>(String name, T Function() answer) async {
    calls.add(name);
    if (failing case final failure?) {
      throw failure;
    }
    if (!operates && name != 'operating') {
      throw const OperatorFailed(OperatorProblem.notAllowed);
    }
    return answer();
  }

  OperatedAccount _account(String id) =>
      accounts[id] ?? (throw const OperatorFailed(OperatorProblem.notFound));

  Iterable<OperatedAccount> get _waiting =>
      accounts.values.where((account) => account.waits);

  @override
  Future<int?> operating() =>
      _call('operating', () => operates ? _waiting.length : null);

  @override
  Future<OperatorCounts> counts() => _call(
    'counts',
    () => OperatorCounts(
      waiting: _waiting.length,
      operators: accounts.values.where((account) => account.isOperator).length,
      accounts: accounts.length,
    ),
  );

  @override
  Future<List<OperatedAccount>> waiting({required int offset}) => _call(
    'waiting $offset',
    () =>
        ([..._waiting]
              ..sort((a, b) => a.waitingSince!.compareTo(b.waitingSince!)))
            .skip(offset)
            .take(operatorPageSize)
            .toList(),
  );

  @override
  Future<void> approve(String account) => _call('approve $account', () {
    final waiting = _account(account);
    if (!waiting.waits) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    accounts[account] = _copy(waiting, waits: false);
  });

  @override
  Future<void> refuse(String account) => _call('refuse $account', () {
    final waiting = _account(account);
    if (!waiting.waits || waiting.suspended) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    accounts.remove(account);
  });

  @override
  Future<List<OperatedAccount>> accountsStartingWith(
    String start, {
    required int offset,
  }) => _call(
    'accounts $start $offset',
    () =>
        ([
              for (final account in accounts.values)
                if (account.handle?.toLowerCase().startsWith(
                      start.toLowerCase(),
                    ) ??
                    false)
                  account,
            ]..sort(
              (a, b) =>
                  a.handle!.toLowerCase().compareTo(b.handle!.toLowerCase()),
            ))
            .skip(offset)
            .take(operatorPageSize)
            .toList(),
  );

  @override
  Future<void> suspend(String account) => _call('suspend $account', () {
    final found = _account(account);
    if (found.isOperator) {
      throw const OperatorFailed(OperatorProblem.isOperator);
    }
    if (found.waits) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    accounts[account] = OperatedAccount(
      id: found.id,
      handle: found.handle,
      since: found.since,
      waitingSince: DateTime.utc(2026, 10, 25, 12),
      words: const ['zoo', 'zone', 'youth', 'young'],
      suspended: true,
    );
  });

  @override
  Future<List<OperatedAccount>> operators() => _call(
    'operators',
    () => [
      for (final account in accounts.values)
        if (account.isOperator) account,
    ],
  );

  @override
  Future<void> appoint(String handle) => _call('appoint $handle', () {
    final found = accounts.values
        .where(
          (account) => account.handle?.toLowerCase() == handle.toLowerCase(),
        )
        .firstOrNull;
    if (found == null) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    accounts[found.id] = _copy(found, waits: false, isOperator: true);
  });

  @override
  Future<void> takeBack(String account) => _call('takeBack $account', () {
    final found = _account(account);
    if (!found.isOperator) {
      throw const OperatorFailed(OperatorProblem.notFound);
    }
    if (accounts.values.where((each) => each.isOperator).length == 1) {
      throw const OperatorFailed(OperatorProblem.lastOperator);
    }
    accounts[account] = _copy(found, isOperator: false);
  });

  static OperatedAccount _copy(
    OperatedAccount account, {
    bool? waits,
    bool? isOperator,
  }) {
    final stillWaits = waits ?? account.waits;
    return OperatedAccount(
      id: account.id,
      handle: account.handle,
      since: account.since,
      isOperator: isOperator ?? account.isOperator,
      waitingSince: stillWaits ? account.waitingSince : null,
      words: stillWaits ? account.words : null,
      suspended: stillWaits && account.suspended,
    );
  }
}
