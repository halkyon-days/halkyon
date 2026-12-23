import 'package:halkyone_myrmex_server/src/generated/future_calls.dart';
import 'package:serverpod/serverpod.dart';

/// The identifier of the daily pruning of accounts.
const _pruning = 'prune-accounts';

/// The identifier the daily pruning had until ADR 0020, D25.
const _anonymousPruning = 'prune-abandoned-anonymous-people';

/// The identifier of the hourly forgetting of sign-up attempts.
const _attemptPruning = 'forget-sign-up-attempts';

/// The identifier of the hourly telling of the members of deleted accounts.
const _deletionNotices = 'tell-members-of-deletions';

/// The identifier of the daily deleting of accounts the register forgot.
const _deletedAccounts = 'forget-deleted-accounts';

/// The identifier of the daily pruning of files (Halkyon's ADR 0043).
const _filePruning = 'prune-unreferenced-files';

/// The future calls [schedulePruning] keeps scheduled, by their identifiers.
const pruningIdentifiers = [
  _pruning,
  _attemptPruning,
  _deletionNotices,
  _deletedAccounts,
  _filePruning,
];

/// Schedules the pruning (`PruningFutureCall`): the anonymous accounts left
/// from before daily, sign-up attempts and expired email codes hourly, and the instance's
/// accounts (ADR 0016): the register's deletions its members haven't
/// confirmed hourly, a member's people the register forgot daily (each does
/// nothing in the other mode), and the files no attachment names any more
/// daily (`FilePruningFutureCall`). Scheduling always adds an entry, so the
/// previous one goes first, and starting the server again leaves one of
/// each; the one scheduled under the pruning's earlier name, which would
/// call nothing, goes too.
Future<void> schedulePruning(Serverpod pod) async {
  await pod.futureCalls.cancel(_anonymousPruning);
  await pod.futureCalls.cancel(_pruning);
  await pod.futureCalls
      .callRecurring(identifier: _pruning)
      .cron('17 3 * * *')
      .pruning
      .pruneAccounts();

  await pod.futureCalls.cancel(_attemptPruning);
  await pod.futureCalls
      .callRecurring(identifier: _attemptPruning)
      .cron('27 * * * *')
      .pruning
      .forgetSignUpAttempts();

  await pod.futureCalls.cancel(_deletionNotices);
  await pod.futureCalls
      .callRecurring(identifier: _deletionNotices)
      .cron('52 * * * *')
      .pruning
      .tellMembersOfDeletions();

  await pod.futureCalls.cancel(_deletedAccounts);
  await pod.futureCalls
      .callRecurring(identifier: _deletedAccounts)
      .cron('37 3 * * *')
      .pruning
      .forgetDeletedAccounts();

  await pod.futureCalls.cancel(_filePruning);
  await pod.futureCalls
      .callRecurring(identifier: _filePruning)
      .cron('47 3 * * *')
      .filePruning
      .pruneFiles();
}
