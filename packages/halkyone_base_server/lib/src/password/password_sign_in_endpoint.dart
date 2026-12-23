import 'dart:typed_data';

import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/passwords.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/people.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Signing in with an address, a password and a code from an authenticator
/// (ADR 0017), in SRP-6a's two steps. Called without a session: Serverpod
/// issues no session for another person inside a signed-in call. The
/// instance's register checks both steps (ADR 0016); the session is this
/// server's.
class PasswordSignInEndpoint extends Endpoint {
  /// The first step for [address]: its salt and costs, which the device
  /// derives the password's keys with, and SRP's B; alike for an address
  /// nobody has. Refusals as `beginPasswordSignIn`'s.
  Future<PasswordChallenge> begin(
    Session session, {
    required String address,
  }) => AccountRegister.of(session.serverpod).beginPasswordSignIn(
    session,
    address: address,
    network: networkOf(session),
  );

  /// The second step: the device's A ([clientValue]) and proof M1
  /// ([clientProof]) for [challenge], and a [totpCode] or a [recoveryCode]
  /// (or, for a setup never finished, a [code] mailed for [request] to the
  /// address the sign-in began with). Signed in, SRP's M2 (which the device checks before trusting anything
  /// else), the account's keys as the register keeps them, and the session.
  /// [instanceUrl] is the base URL the device addressed this instance by,
  /// which its proof is bound to; [address] and [language], the address the sign-in
  /// began with as the device typed it, serve only to tell its owner should
  /// codes come to wait (the instance keeps no address). Refusals as
  /// `completePasswordSignIn`'s.
  Future<PasswordSignedIn> complete(
    Session session, {
    required UuidValue challenge,
    required ByteData clientValue,
    required ByteData clientProof,
    String? totpCode,
    String? recoveryCode,
    UuidValue? request,
    String? code,
    required String instanceUrl,
    required String address,
    required String language,
  }) async {
    final proof = await AccountRegister.of(session.serverpod)
        .completePasswordSignIn(
          session,
          challenge: challenge,
          clientValue: clientValue,
          clientProof: clientProof,
          totpCode: totpCode,
          recoveryCode: recoveryCode,
          request: request,
          code: code,
          instanceUrl: deviceInstanceUrlOn(session.serverpod, instanceUrl),
          address: address,
          language: language,
        );
    final signedIn = switch (proof.sessionsEndedBefore) {
      // A reset of the authenticators carried out ended every session of
      // the account: this one comes after (the fourth reading).
      final endedBefore? => await issueSessionAfter(
        session,
        proof.account,
        method: passwordMethod,
        endedBefore: endedBefore,
      ),
      null => await issueSession(
        session,
        proof.account,
        method: passwordMethod,
      ),
    };
    return PasswordSignedIn(
      serverProof: proof.serverProof,
      encryptionPublicKey: proof.encryptionPublicKey,
      signingPublicKey: proof.signingPublicKey,
      passwordKeys: proof.passwordKeys,
      needsAuthenticator: proof.needsAuthenticator,
      sessionEndedForProofsAt: proof.sessionEndedForProofsAt,
      authStrategy: signedIn.authStrategy,
      token: signedIn.token,
      tokenExpiresAt: signedIn.tokenExpiresAt,
      refreshToken: signedIn.refreshToken,
      authUserId: signedIn.authUserId,
      scopeNames: signedIn.scopeNames,
    );
  }

  /// Whether someone signing up with the code mailed for [request]
  /// (`emailCode.sendCode`, for `EmailCodePurpose.signUp`) could take
  /// [handle], while the code is on its way (ADR 0020, D29): null where they
  /// could, else why not, as saving a profile would say. For the app to say
  /// so while it is typed; [signUp] checks again. At most 30 for a request
  /// and 60 from a network in an hour, with every other answer about a
  /// handle (`ProfileRefusal.tooManyHandleChecks`, thrown): each tells which
  /// handles exist. Refused (`EmailSignInRefusal.codeExpired`) where no such
  /// code waits, and as `checkSignUpHandle` refuses.
  Future<ProfileRefusal?> checkHandle(
    Session session, {
    required UuidValue request,
    required String handle,
  }) => AccountRegister.of(session.serverpod).checkSignUpHandle(
    session,
    request: request,
    handle: handle,
    network: networkOf(session),
  );

  /// Signs up with the address a [code] mailed for [request]
  /// (`emailCode.sendCode`) proves, the password [setup] describes (all of
  /// it made on the device) and [handle] (ADR 0020, D26): a new account,
  /// whose profile stays private until its person goes public, or the
  /// account with that address that has no password yet, which keeps a
  /// handle it has. Signed in, the device sets up an authenticator next,
  /// before the password signs in elsewhere. Refusals as `signUpWithCode`'s:
  /// a handle refused (`ProfileRefusedException`, counted as [checkHandle]
  /// counts it) before the code is used.
  Future<AuthSuccess> signUp(
    Session session, {
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
    required String handle,
  }) async {
    final account = await AccountRegister.of(session.serverpod).signUpWithCode(
      session,
      request: request,
      code: code,
      setup: setup,
      handle: handle,
      network: networkOf(session),
    );
    return await issueSession(session, account, method: passwordMethod);
  }
}
