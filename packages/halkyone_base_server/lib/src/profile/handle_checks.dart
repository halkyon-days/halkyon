import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Whether a handle is taken, which every answer about a new handle tells:
// checking one, saving one, signing up or setting first keys with one, and
// a host's own lookups by handle (Halkyon Learn's blocks). Handles are
// hidden until their person goes public (Halkyon's ADR 0020, 9 and
// D5), so these answers alone tell that an account exists, and are counted
// together, per asker and per network.

/// Counts one answer about a handle for [asker] (a person's ID, or the
/// attempt someone new waits under) and from [network] where given: at most
/// [handleChecksPerAsker] an hour for one and [handleChecksPerNetwork] from
/// a network, refused beyond ([ProfileRefusal.tooManyHandleChecks]), a
/// refused one counted for neither. On the host's own database: a member's
/// counts are its own.
Future<void> countHandleCheck(
  Session session, {
  required String asker,
  required String? network,
}) async {
  if (!await _perAsker.tryRecordAttempt(session, key: asker) ||
      (network != null &&
          !await _perNetwork.tryRecordAttempt(session, key: network))) {
    throw ProfileRefusedException(reason: ProfileRefusal.tooManyHandleChecks);
  }
}

/// How many answers about handles one asker gets in an hour: enough to try
/// a few while typing.
const handleChecksPerAsker = 30;

/// How many answers about handles one network gets in an hour.
const handleChecksPerNetwork = 60;

final _perAsker = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'profile',
    source: 'handle_checks',
    maxAttempts: handleChecksPerAsker,
    timeframe: const Duration(hours: 1),
  ),
);

final _perNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'profile',
    source: 'handle_checks_per_network',
    maxAttempts: handleChecksPerNetwork,
    timeframe: const Duration(hours: 1),
  ),
);
