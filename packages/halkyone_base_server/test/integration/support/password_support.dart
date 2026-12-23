import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

/// Throws a [PasswordRefusedException] for [reason].
Matcher refused(PasswordRefusal reason) => throwsA(
  isA<PasswordRefusedException>().having(
    (error) => error.reason,
    'reason',
    reason,
  ),
);

/// Throws an [EmailSignInRefusedException] for [reason].
Matcher refusedAsEmail(EmailSignInRefusal reason) => throwsA(
  isA<EmailSignInRefusedException>().having(
    (error) => error.reason,
    'reason',
    reason,
  ),
);

/// Deletes everything the tests make.
Future<void> deleteAll(Session session) async {
  await SignInChallenge.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AccountReset.db.deleteWhere(session, where: (t) => t.id > 0);
  await SecondFactorFailures.db.deleteWhere(session, where: (t) => t.id > 0);
  await SessionCodeFailures.db.deleteWhere(session, where: (t) => t.id > 0);
  await RecoveryCode.db.deleteWhere(session, where: (t) => t.id > 0);
  await TotpAuthenticator.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AccountPassword.db.deleteWhere(session, where: (t) => t.id > 0);
  await AccountPasskey.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await PasskeyCeremony.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await RateLimitedRequestAttempt.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await EmailCodeRequest.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await SecretChallenge.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await EmailIdentity.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  // Accounts waiting for an operator (Halkyon's ADR 0021, D31).
  await WaitingPass.db.deleteWhere(session, where: (t) => t.id > 0);
  await WaitingAccount.db.deleteWhere(session, where: (t) => t.id > 0);
  // Handles, which signing up and first passwords give (ADR 0020, D26, D28).
  await PublicProfile.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AuthUser.db.deleteWhere(session, where: (t) => t.id.notEquals(null));
}
