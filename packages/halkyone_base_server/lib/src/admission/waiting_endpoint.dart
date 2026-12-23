import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/password_endpoint.dart'
    show changesBegunPerSession;
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The wait screen's calls (Halkyon's ADR 0021, D23 and D31), with
/// the pass a waiting account's device was handed in place of a session
/// (`AccountWaitingException`), and nothing else: no session opens them.
/// The instance's register keeps the passes (ADR 0016).
class WaitingEndpoint extends Endpoint {
  /// Where the account [pass] was handed out for stands: waiting, suspended,
  /// approved (the pass gone with this answer: the person signs in once
  /// more, as before), or unknown.
  Future<WaitingState> look(Session session, {required String pass}) =>
      AccountRegister.of(session.serverpod).lookWhileWaiting(session, pass);

  /// Deletes the new account [pass] was handed out for, with all it has;
  /// whether it did: not a suspended one, whose deletion takes its owner's
  /// password and a code (ADR 0017), nor for a pass unknown.
  Future<bool> deleteAccount(Session session, {required String pass}) =>
      AccountRegister.of(session.serverpod).deleteWaitingAccount(session, pass);

  /// Forgets [pass], as its device no longer waits with it.
  Future<void> forget(Session session, {required String pass}) =>
      AccountRegister.of(session.serverpod).forgetWaitingPass(session, pass);

  // The account's first authenticator, set up while it waits (22 Nov 2026):
  // a sign-up meeting the wait goes on to it before the wait screen, as a
  // sign-up with a session does through `authenticator`. Each is refused
  // ([PasswordRefusal.sessionEnded]) where [pass] may set up none
  // (`accountWaitingFirstAuthenticator`: a pass unknown, a suspended
  // account, one with an authenticator confirmed).

  /// The first step of the password's proof for the first authenticator
  /// ([confirmAuthenticator]): its salt and costs, and SRP's B. At most
  /// [changesBegunPerSession] an hour per pass. Refusals as
  /// `beginPasswordChange`'s, and [PasswordRefusal.tooManyAttempts].
  Future<PasswordChallenge> beginChange(
    Session session, {
    required String pass,
  }) async {
    final register = AccountRegister.of(session.serverpod);
    final account = await register.accountWaitingFirstAuthenticator(
      session,
      pass,
    );
    if (!await _changesBegunPerPass.tryRecordAttempt(
      session,
      key: _limitKeyOf(pass),
    )) {
      throw PasswordRefusedException(reason: PasswordRefusal.tooManyAttempts);
    }
    return await register.beginPasswordChange(session, person: account);
  }

  /// A new authenticator called [name] for the account [pass] waits with,
  /// as `authenticator.enrol` makes one. Refusals as `enrolAuthenticator`'s.
  Future<AuthenticatorEnrolment> enrolAuthenticator(
    Session session, {
    required String pass,
    required String name,
    required String label,
  }) async {
    final register = AccountRegister.of(session.serverpod);
    return await register.enrolAuthenticator(
      session,
      person: await register.accountWaitingFirstAuthenticator(session, pass),
      name: name,
      label: label,
    );
  }

  /// Confirms [authenticator] with a [code] from it and the password's
  /// [proof] (for a challenge [beginChange] gave): the account's recovery
  /// codes, shown once. A wrong password forgets [pass], whose device sent
  /// the one typed moments before: it signs in again. Refusals as
  /// `confirmAuthenticator`'s.
  Future<List<String>> confirmAuthenticator(
    Session session, {
    required String pass,
    required UuidValue authenticator,
    required String code,
    required OwnerProof proof,
  }) async {
    final register = AccountRegister.of(session.serverpod);
    final account = await register.accountWaitingFirstAuthenticator(
      session,
      pass,
    );
    try {
      return await register.confirmAuthenticator(
        session,
        person: account,
        authenticator: authenticator,
        code: code,
        proof: proof.copyWith(
          instanceUrl: deviceInstanceUrlOn(
            session.serverpod,
            proof.instanceUrl,
          ),
        ),
      );
    } on PasswordRefusedException catch (refusal) {
      if (refusal.reason == PasswordRefusal.wrongCredentials) {
        await register.forgetWaitingPass(session, pass);
      }
      rethrow;
    }
  }
}

/// The proofs begun with one pass, as a session's are counted
/// (`password.beginChange`).
final _changesBegunPerPass = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'password_sign_in',
    source: 'changes_begun_per_pass',
    maxAttempts: changesBegunPerSession,
    timeframe: const Duration(hours: 1),
  ),
);

/// What [pass] is counted under: its hash, never the pass itself.
String _limitKeyOf(String pass) => sha256.convert(utf8.encode(pass)).toString();
