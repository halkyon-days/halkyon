import 'dart:typed_data';

import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_passkey.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

/// A password sign-in's second step as the instance answered it: the
/// session it grants, SRP's M2, and the account's keys as the register
/// keeps them.
final class const PasswordSignedIn({
  required final SessionGrant grant,
  required final protocol.PasswordSignedIn answer,
});

/// A passkey sign-in as the instance answered it: the session it grants, and
/// the account's keys as the register keeps them.
final class const PasskeySignedIn({
  required final SessionGrant grant,
  required final protocol.PasskeySignedIn answer,
});

/// How the signed-in person signs in, as the instance knows it.
typedef PasswordWays = ({
  bool email,
  bool password,

  /// Whether the account has a handle (ADR 0020, D5): a first password
  /// takes one where it has none (D28).
  bool handle,
  bool authenticator,
  bool secondFactorWorks,

  /// When a session of the account was last ended for ten wrong proofs in
  /// a row, until the warning is dismissed; null for none.
  DateTime? sessionEndedForProofsAt,

  /// When a reset of the authenticators, and of the account, waiting takes
  /// effect; null for none (ADR 0017, the full reading's H1).
  DateTime? authenticatorResetAt,
  DateTime? accountResetAt,
});

/// What a signed-in owner proves to change how their account is secured
/// (`OwnerProof`, ADR 0017; the third reading): the `answer` to the
/// `challenge` (`beginChange`) proving the password, and a TOTP `totpCode`
/// or a `recoveryCode`. A session alone gets no code checked.
typedef OwnerAnswer = ({
  protocol.PasswordChallenge challenge,
  SrpAnswer answer,
  String? totpCode,
  String? recoveryCode,
});

/// The boundary to the instance's password sign-in (ADR 0017): halkyone_base's
/// endpoints, the steps without a session through a client holding none,
/// the signed-in person's through the device's session or, where `as` is
/// given, a session granted but not yet the device's (an authenticator set
/// up before a new sign-in is put in place). Every refusal is a
/// `PasswordFailed`. Tests replace it with a fake.
abstract interface class PasswordGateway() {
  /// The instance's base URL as the device addresses it (scheme, host,
  /// port, path), which SRP's identity and the recovery phrase's proofs are
  /// bound to (ADR 0017): a hostile instance relaying them to the real one
  /// gets nothing the real one takes.
  String get instanceUrl;

  /// Whether the instance offers password sign-in.
  Future<bool> offers();

  /// Mails a code for [purpose] to [address], worded in [language]; the
  /// request it answers. Only [purpose] takes it.
  Future<String> sendCode(
    String address, {
    required String language,
    required MailCodePurpose purpose,
  });

  /// A sign-in's first step for [address].
  Future<protocol.PasswordChallenge> begin(String address);

  /// A sign-in's second step: [answer] to [challenge], with a TOTP code, a
  /// recovery code, or a code mailed for [request] (a setup never finished);
  /// [address], the one begun with, and [language]: the instance checks it
  /// before any code, and tells its owner should codes come to wait.
  Future<PasswordSignedIn> complete(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
    required String address,
    required String language,
  });

  /// Whether someone signing up with the code mailed for [request] could
  /// take [handle] (ADR 0020, D29): null where they could, else why not
  /// (too many checks among them).
  Future<HandleProblem?> checkSignUpHandle({
    required String request,
    required String handle,
  });

  /// Whether the signed-in person could take [handle] as their first (D28):
  /// null where they could, else why not.
  Future<HandleProblem?> checkHandle(String handle);

  /// Signs up with the address a [code] mailed for [request] proves, and
  /// [handle].
  Future<SessionGrant> signUp(
    protocol.PasswordSetup setup, {
    required String request,
    required String code,
    required String handle,
  });

  /// Gives the signed-in person the password [setup] describes, with the
  /// address a [code] mailed for [request] proves unless they have one,
  /// and [handle] where they have none.
  Future<void> setPassword(
    protocol.PasswordSetup setup, {
    String? request,
    String? code,
    String? handle,
  });

  /// A new authenticator called [name], naming the account [label]: the
  /// signed-in person's, [as]'s, or, with [waiting], the first of the new
  /// account that pass waits with (22 Nov 2026).
  Future<AuthenticatorSetup> enrol({
    required String name,
    required String label,
    SessionGrant? as,
    String? waiting,
  });

  /// Confirms authenticator [id] with its [code] (and, once one is
  /// confirmed, the [owner]'s proof); the recovery codes the first brings.
  /// Whose as [enrol]'s.
  Future<List<String>> confirm(
    String id,
    String code, {
    OwnerAnswer? owner,
    SessionGrant? as,
    String? waiting,
  });

  /// The person's authenticators, the oldest first.
  Future<List<AccountAuthenticator>> authenticators();

  /// Removes authenticator [id], a confirmed one with the [owner]'s proof.
  Future<void> remove(String id, {OwnerAnswer? owner});

  /// New recovery codes for the [owner]'s proof.
  Future<List<String>> newRecoveryCodes(OwnerAnswer owner);

  /// Begins a sign-in with a passkey the person picks (ADR 0084, D15).
  Future<protocol.PasskeyOptions> beginPasskeySignIn();

  /// Signs in with the passkey that answered [ceremony] with [response], the
  /// PRF's output taken out of it.
  Future<PasskeySignedIn> completePasskeySignIn(
    String ceremony,
    String response,
  );

  /// Begins making a passkey for the signed-in person.
  Future<protocol.PasskeyOptions> beginPasskey();

  /// Keeps the passkey made in [ceremony], its answer [response], with the
  /// account's [keys] wrapped for it, for the [owner]'s proof.
  Future<void> addPasskey(
    OwnerAnswer owner, {
    required String ceremony,
    required String response,
    required protocol.WrappedKeys keys,
  });

  /// The person's passkeys, the latest added first.
  Future<List<AccountPasskey>> passkeys();

  /// Removes passkey [id], for the [owner]'s proof.
  Future<void> removePasskey(String id, OwnerAnswer owner);

  /// Calls off every reset of the signed-in person's account waiting, for
  /// the [owner]'s proof.
  Future<void> callOffResets(OwnerAnswer owner);

  /// How the signed-in person signs in.
  Future<PasswordWays> ways();

  /// Dismisses the signed-in person's warning that a session of theirs was
  /// ended for its wrong proofs (as [as] where given: a sign-in held back
  /// until the warning is read). Their session alone does.
  Future<void> dismissSessionEndedWarning({SessionGrant? as});

  /// A change of password's first step; with [waiting], the proof of the
  /// first authenticator of the new account that pass waits with.
  Future<protocol.PasswordChallenge> beginChange({
    SessionGrant? as,
    String? waiting,
  });

  /// Deletes the signed-in person's account, which has a password: [answer]
  /// to [challenge] ([beginChange]) proves it, with a [totpCode] or
  /// [recoveryCode], or where no second factor works a [code] mailed for
  /// [request] asked for deleting; this device then forgets its session.
  Future<void> deleteAccount(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
  });

  /// Changes the password to [password], the [owner]'s proof proving the
  /// old one.
  Future<void> change(
    OwnerAnswer owner, {
    required protocol.NewPassword password,
  });

  /// A new recovery phrase's wrapping of the keys and its [proofKey]'s
  /// public half, for the [owner]'s proof.
  Future<void> setRecoveryKeys(
    OwnerAnswer owner, {
    required protocol.WrappedKeys keys,
    required ByteData proofKey,
  });

  /// Asks for the reset of a lost authenticator: [answer] to [challenge]
  /// proves the password, and a code mailed for [request] or the recovery
  /// phrase's [signature] for [keyChallenge] proves the rest; when it takes
  /// effect.
  Future<DateTime> resetAuthenticator(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    required String address,
    required String language,
    String? request,
    String? code,
    protocol.KeyProofChallenge? keyChallenge,
    ByteData? signature,
  });

  /// The recovery phrase's first step for [address].
  Future<protocol.KeyProofChallenge> beginKeyProof(String address);

  /// A new password with the recovery phrase's [signature] and a code.
  Future<SessionGrant> resetPassword(
    protocol.KeyProofChallenge challenge,
    ByteData signature, {
    required protocol.NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String address,
    required String language,
  });

  /// Asks for the reset of the account at [address]; when it takes effect.
  Future<DateTime> startAccountReset({
    required String address,
    required String language,
    required String request,
    required String code,
  });

  /// Carries out the reset of the account at [address] once due.
  Future<SessionGrant> completeAccountReset(
    protocol.PasswordSetup setup, {
    required String address,
    required String request,
    required String code,
  });
}
