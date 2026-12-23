import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';

/// An [AccountWaitStore] in memory.
class MemoryAccountWaitStore() implements AccountWaitStore {
  /// The wait kept.
  AccountWait? kept;

  @override
  Future<AccountWait?> read() async => kept;

  @override
  Future<void> keep(AccountWait? wait) async => kept = wait;
}
