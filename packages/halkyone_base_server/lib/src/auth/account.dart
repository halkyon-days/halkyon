import 'package:halkyone_base_server/src/agent/agents.dart';
import 'package:halkyone_base_server/src/assistant/assistant_grants.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/passkey/passkeys.dart';
import 'package:halkyone_base_server/src/profile/profile_rules.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/register/deletion_notices.dart';
import 'package:halkyone_base_server/src/shared_space/shared_spaces.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Deletes [authUserId] with everything they have, in one transaction, in
/// this order: their sessions end first, since a device with a valid session
/// would upload everything again; then the host deletes their data in its
/// own tables ([HalkyonBase.deletePersonData], in the order given), after
/// their shared spaces are handed on or deleted (`leaveSharedSpacesOf`); then
/// their public profile with its avatar, their address's hash, their
/// password with their keys, authenticators and recovery codes, their
/// assistants' grants and figures, their wait for an operator, and the
/// person with their other identities. On the instance's register, an
/// account (an
/// identified person) going leaves a notice for each member in the same
/// transaction, and the members are told once it holds (ADR 0016). Once the
/// transaction holds, what the host's deletions left for afterwards runs.
///
/// This deletes here alone: on a member, the account itself goes through the
/// register (`AccountRegister.deleteAccount`). Without [tellMembers], the
/// notices are kept but not delivered yet, for a caller deleting many to
/// deliver once after all of them (`deliverDeletionNotices`).
Future<void> deletePerson(
  Session session,
  UuidValue authUserId, {
  bool tellMembers = true,
}) async {
  final base = HalkyonBase.of(session.serverpod);
  final deletions = base.deletePersonData;
  final members = switch (base.accounts) {
    HoldsRegister(:final members) => members,
    MemberOfRegister() => const <Uri>[],
  };
  // Their agents first, each as an account is deleted (Halkyon's ADR 0044,
  // D6): the register keeps them, and its members learn of each.
  if (base.accounts is HoldsRegister) {
    await deleteAgentsOf(session, authUserId);
  }
  var noticesKept = false;
  final afterwards = await session.db.transaction((transaction) async {
    // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1
    final person = await AuthUser.db.findById(
      session,
      authUserId,
      transaction: transaction,
    );
    if (members.isNotEmpty &&
        (person?.scopeNames.contains(identified.name) ?? false)) {
      await keepDeletionNotices(
        session,
        authUserId,
        members,
        transaction: transaction,
      );
      noticesKept = true;
    }
    // DELETE FROM "serverpod_auth_core_session" WHERE "authUserId" = $1
    await ServerSideSession.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // Their shared spaces, before the host's own deletions: one they own
    // passes on to another member, or goes with them (ADR 0044, D11).
    await leaveSharedSpacesOf(session, authUserId, transaction: transaction);
    final afterwards = <AfterDeletion>[];
    for (final deletion in deletions) {
      if (await deletion(session, authUserId, transaction) case final after?) {
        afterwards.add(after);
      }
    }
    // Their public profile, and its avatar unless another profile shows the
    // same picture.
    // DELETE FROM "public_profile" WHERE "authUserId" = $1
    final profiles = await PublicProfile.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    for (final profile in profiles) {
      if (profile.avatarHash case final hash?) {
        await forgetAvatar(session, hash, transaction: transaction);
      }
    }
    // What the register keeps of them as an agent: its owner and its token.
    await forgetAgent(session, authUserId, transaction: transaction);
    // Their address's hash: the way they signed in.
    // DELETE FROM "email_identity" WHERE "authUserId" = $1
    await EmailIdentity.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // The room for files the operator granted them (ADR 0043).
    // DELETE FROM "file_allowance" WHERE "authUserId" = $1
    await FileAllowance.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // Their password with their keys, authenticators, recovery codes, resets
    // and sign-ins begun (ADR 0017).
    // DELETE FROM "account_password" WHERE "authUserId" = $1
    await AccountPassword.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "totp_authenticator" WHERE "authUserId" = $1
    await TotpAuthenticator.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "recovery_code" WHERE "authUserId" = $1
    await RecoveryCode.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    await forgetPasskeysOf(session, authUserId, transaction: transaction);
    // DELETE FROM "account_reset" WHERE "authUserId" = $1
    await AccountReset.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "session_code_failures" WHERE "authUserId" = $1
    await SessionCodeFailures.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "push_address" WHERE "authUserId" = $1
    await PushAddress.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "sign_in_challenge" WHERE "authUserId" = $1
    await SignInChallenge.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "second_factor_failures" WHERE "authUserId" = $1
    await SecondFactorFailures.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // Their grants of the operator's assistants and their figures (Halkyon
    // Halkyon's ADR 0021, D41).
    await deleteAssistantDataOf(session, authUserId, transaction: transaction);
    // Their wait for an operator and its passes (Halkyon's ADR 0021).
    // DELETE FROM "waiting_pass" WHERE "authUserId" = $1
    await WaitingPass.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // DELETE FROM "waiting_account" WHERE "authUserId" = $1
    await WaitingAccount.db.deleteWhere(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      transaction: transaction,
    );
    // What is left from before goes with them, an anonymous account or a
    // GitHub ID (ON DELETE CASCADE).
    // Gone already on a member the register told first (ADR 0016).
    // DELETE FROM "serverpod_auth_core_user" WHERE "id" = $1
    if (person != null) {
      await AuthServices.instance.authUsers.delete(
        session,
        authUserId: authUserId,
        transaction: transaction,
      );
    }
    return afterwards;
  });
  for (final after in afterwards) {
    await after();
  }
  if (noticesKept && tellMembers) {
    await deliverDeletionNotices(session);
  }
}

/// Deletes the anonymous accounts left from before every account had a way
/// in (ADR 0020, D25), at most [limit] per call, and returns how many: none
/// is made any more, an app deletes its own as it starts, and none can sign
/// in again once its session is gone, so the rest are a device's that never
/// started a newer app. Whatever their age: the app no longer serves them
/// (`minimumAppBuild`). Someone `identified` with an anonymous account's
/// row left is never pruned. Each goes through [deletePerson], so the
/// host's data of theirs goes too.
Future<int> pruneAnonymousPeople(Session session, {int limit = 500}) async {
  // "scopeNames" holds the person's scopes as a JSON array of names.
  final anonymous = await session.db.unsafeQuery(
    'SELECT a."authUserId" FROM "serverpod_auth_idp_anonymous_account" a '
    'JOIN "serverpod_auth_core_user" u ON u."id" = a."authUserId" '
    'WHERE NOT EXISTS (SELECT 1 FROM json_array_elements_text(u."scopeNames") '
    'AS scope WHERE scope = @identified) '
    'ORDER BY a."createdAt" LIMIT @limit',
    parameters: QueryParameters.named({
      'identified': identified.name,
      'limit': limit,
    }),
  );
  for (final row in anonymous) {
    await deletePerson(session, UuidValue.withValidation(row.first.toString()));
  }
  return anonymous.length;
}

/// How far back the limits counting in Serverpod's notes of attempts look
/// (`RateLimitedRequestAttempt`): email sign-in's, password sign-in's and
/// the handle checks' all count an hour.
const _attemptsLookBack = Duration(hours: 1);

/// Deletes Serverpod's notes of attempts that are older than the limits
/// look back ([_attemptsLookBack]) at [now], and returns how many: each
/// holds the IP address it came from, which the instance keeps no longer
/// than the limit needs it. Serverpod itself deletes them only for its own
/// email sign-in, which Halkyon servers don't use.
Future<int> forgetOldSignUpAttempts(
  Session session, {
  required DateTime now,
}) async {
  final cutoff = now.toUtc().subtract(_attemptsLookBack);
  // DELETE FROM "serverpod_auth_idp_rate_limited_request_attempt"
  //   WHERE "attemptedAt" < $1
  final forgotten = await RateLimitedRequestAttempt.db.deleteWhere(
    session,
    where: (t) => t.attemptedAt < cutoff,
  );
  return forgotten.length;
}
