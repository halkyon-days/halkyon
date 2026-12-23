import 'dart:typed_data';

import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/passwords.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/people.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Getting back into an account (ADR 0017): a lost authenticator, a lost
/// password with the recovery phrase, a lost password without it. Called
/// without a session, as the person can't sign in. The instance's register
/// checks every proof (ADR 0016); a session is this server's.
class AccountRecoveryEndpoint extends Endpoint {
  /// Asks for the reset of the authenticators of the account at [address]:
  /// the password's proof for [challenge] (`passwordSignIn.begin`), and a
  /// [code] mailed for [request] or the recovery phrase's [signature] for
  /// [keyChallenge] ([beginKeyProof]); codes by mail come from `emailCode.sendCode`. It takes effect 72 hours later
  /// unless the owner signs in with a code meanwhile; a mail in [language]
  /// says so. Refusals as `resetAuthenticator`'s.
  Future<ResetPending> resetAuthenticator(
    Session session, {
    required UuidValue challenge,
    required ByteData clientValue,
    required ByteData clientProof,
    required String address,
    required String language,
    UuidValue? request,
    String? code,
    UuidValue? keyChallenge,
    ByteData? signature,
    required String instanceUrl,
  }) => AccountRegister.of(session.serverpod).resetAuthenticator(
    session,
    challenge: challenge,
    clientValue: clientValue,
    clientProof: clientProof,
    address: address,
    language: language,
    request: request,
    code: code,
    keyChallenge: keyChallenge,
    signature: signature,
    instanceUrl: deviceInstanceUrlOn(session.serverpod, instanceUrl),
  );

  /// The first step of proving the recovery phrase for [address]: the
  /// account's keys wrapped under the phrase and a nonce to sign; alike for
  /// an address nobody has. Refusals as `beginKeyProof`'s.
  Future<KeyProofChallenge> beginKeyProof(
    Session session, {
    required String address,
  }) => AccountRegister.of(
    session.serverpod,
  ).beginKeyProof(session, address: address, network: networkOf(session));

  /// Sets a new [password] with the recovery phrase's [signature] for
  /// [challenge] and a [totpCode] or [recoveryCode]; the keys stay. Every
  /// session of the account ends, in every service of the instance, and
  /// this one signs in. [instanceUrl] is the base URL the device addressed
  /// this instance by, which the phrase's proof signs; [address] and [language],
  /// as the device typed them, serve only to tell the account's owner
  /// should codes come to wait. Refusals as `resetPasswordWithPhrase`'s.
  Future<AuthSuccess> resetPassword(
    Session session, {
    required UuidValue challenge,
    required ByteData signature,
    required NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String instanceUrl,
    required String address,
    required String language,
  }) async {
    final ended = await AccountRegister.of(session.serverpod)
        .resetPasswordWithPhrase(
          session,
          challenge: challenge,
          signature: signature,
          password: password,
          totpCode: totpCode,
          recoveryCode: recoveryCode,
          instanceUrl: deviceInstanceUrlOn(session.serverpod, instanceUrl),
          address: address,
          language: language,
        );
    return await issueSessionAfter(
      session,
      ended.account,
      method: passwordMethod,
      endedBefore: ended.endedBefore,
    );
  }

  /// Asks for the reset of the whole account at [address], as a [code]
  /// mailed for [request] proves: new keys, 72 hours later unless the owner
  /// signs in with the password meanwhile; a mail in [language] says so.
  /// Refusals as `startAccountReset`'s.
  Future<ResetPending> startAccountReset(
    Session session, {
    required String address,
    required String language,
    required UuidValue request,
    required String code,
  }) => AccountRegister.of(session.serverpod).startAccountReset(
    session,
    address: address,
    language: language,
    request: request,
    code: code,
  );

  /// Carries out the reset of the whole account at [address] once due, as
  /// a new [code] mailed for [request] proves: [setup] replaces its
  /// password and keys, and an authenticator must be set up again. Every
  /// session of the account ends, in every service of the instance, and
  /// this one signs in. Refusals as `completeAccountReset`'s.
  Future<AuthSuccess> completeAccountReset(
    Session session, {
    required String address,
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
  }) async {
    final ended = await AccountRegister.of(session.serverpod)
        .completeAccountReset(
          session,
          address: address,
          request: request,
          code: code,
          setup: setup,
        );
    return await issueSessionAfter(
      session,
      ended.account,
      method: passwordMethod,
      endedBefore: ended.endedBefore,
    );
  }
}
