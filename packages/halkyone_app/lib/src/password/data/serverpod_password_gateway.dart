import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/src/auth/data/account_waits_of.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/base/base_calls.dart';
import 'package:halkyone_app/src/base/base_client.dart';
import 'package:halkyone_app/src/handle/data/handle_refusals.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/password_gateway.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_passkey.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:http/http.dart' as http;
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// [PasswordGateway] on an app's Serverpod client: the signed-in person's
/// steps through the module's endpoints on that client ([_base]), the
/// others on clients of their own ([BaseCalls]).
class ServerpodPasswordGateway(
  final ServerpodClientShared _client, {
  required final protocol.Caller _base,

  /// What the clients it makes for itself send through; tests give a fake.
  final http.Client Function()? _httpClient,
}) implements PasswordGateway {
  late final _calls = BaseCalls(_client, base: _base, httpClient: _httpClient);

  @override
  String get instanceUrl => srp.canonicalInstanceUrl(_client.host);

  @override
  Future<bool> offers() =>
      _failing(() async => (await _base.instance.basics()).passwordSignIn);

  @override
  Future<String> sendCode(
    String address, {
    required String language,
    required MailCodePurpose purpose,
  }) => _signedOut(
    (base) async => (await base.modules.emailCode.sendCode(
      address: address,
      language: language,
      purpose: switch (purpose) {
        MailCodePurpose.signUp => protocol.EmailCodePurpose.signUp,
        MailCodePurpose.finishSetup => protocol.EmailCodePurpose.finishSetup,
        MailCodePurpose.authenticatorReset =>
          protocol.EmailCodePurpose.authenticatorReset,
        MailCodePurpose.accountReset => protocol.EmailCodePurpose.accountReset,
        MailCodePurpose.deletion => protocol.EmailCodePurpose.deletion,
        MailCodePurpose.firstPassword =>
          protocol.EmailCodePurpose.firstPassword,
      },
    )).uuid,
  );

  @override
  Future<protocol.PasswordChallenge> begin(String address) => _signedOut(
    (base) => base.modules.passwordSignIn.begin(address: address),
  );

  @override
  Future<PasswordSignedIn> complete(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
    required String address,
    required String language,
  }) => _signedOut((base) async {
    final signedIn = await base.modules.passwordSignIn.complete(
      challenge: challenge.challenge,
      clientValue: answer.clientValue,
      clientProof: answer.clientProof,
      totpCode: totpCode,
      recoveryCode: recoveryCode,
      request: _idOf(request),
      code: code,
      instanceUrl: instanceUrl,
      address: address,
      language: language,
    );
    return PasswordSignedIn(
      grant: _grantOf(
        AuthSuccess(
          authStrategy: signedIn.authStrategy,
          token: signedIn.token,
          tokenExpiresAt: signedIn.tokenExpiresAt,
          refreshToken: signedIn.refreshToken,
          authUserId: signedIn.authUserId,
          scopeNames: signedIn.scopeNames,
        ),
      ),
      answer: signedIn,
    );
  });

  @override
  Future<HandleProblem?> checkSignUpHandle({
    required String request,
    required String handle,
  }) => _handleChecked(
    () => _calls.signedOut(
      (base) => base.modules.passwordSignIn.checkHandle(
        request: _idOf(request)!,
        handle: handle,
      ),
    ),
  );

  @override
  Future<HandleProblem?> checkHandle(String handle) =>
      _handleChecked(() => _base.profile.checkHandle(handle));

  @override
  Future<SessionGrant> signUp(
    protocol.PasswordSetup setup, {
    required String request,
    required String code,
    required String handle,
  }) => _signedOut(
    (base) async => _grantOf(
      await base.modules.passwordSignIn.signUp(
        request: _idOf(request)!,
        code: code,
        setup: setup,
        handle: handle,
      ),
    ),
  );

  @override
  Future<void> setPassword(
    protocol.PasswordSetup setup, {
    String? request,
    String? code,
    String? handle,
  }) => _failing(
    () => _base.password.set(
      setup: setup,
      request: _idOf(request),
      code: code,
      handle: handle,
    ),
  );

  @override
  Future<AuthenticatorSetup> enrol({
    required String name,
    required String label,
    SessionGrant? as,
    String? waiting,
  }) => _as(as, (base) async {
    final enrolment = waiting == null
        ? await base.authenticator.enrol(name: name, label: label)
        : await base.waiting.enrolAuthenticator(
            pass: waiting,
            name: name,
            label: label,
          );
    return AuthenticatorSetup(
      id: enrolment.authenticator.uuid,
      uri: enrolment.uri,
    );
  });

  @override
  Future<List<String>> confirm(
    String id,
    String code, {
    OwnerAnswer? owner,
    SessionGrant? as,
    String? waiting,
  }) => _as(
    as,
    (base) => switch ((waiting, _proofOf(owner))) {
      (final pass?, final proof?) => base.waiting.confirmAuthenticator(
        pass: pass,
        authenticator: _idOf(id)!,
        code: code,
        proof: proof,
      ),
      // A wait's first takes the password, as the instance would refuse.
      (_?, null) => throw const PasswordFailed(
        PasswordProblem.wrongCredentials,
      ),
      (null, final proof) => base.authenticator.confirm(
        authenticator: _idOf(id)!,
        code: code,
        proof: proof,
      ),
    },
  );

  @override
  Future<List<AccountAuthenticator>> authenticators() => _failing(
    () async => [
      for (final each in await _base.authenticator.list())
        AccountAuthenticator(
          id: each.id.uuid,
          name: each.name,
          confirmed: each.confirmed,
          addedAt: each.createdAt,
        ),
    ],
  );

  @override
  Future<void> remove(String id, {OwnerAnswer? owner}) => _failing(
    () => _base.authenticator.remove(
      authenticator: _idOf(id)!,
      proof: _proofOf(owner),
    ),
  );

  @override
  Future<List<String>> newRecoveryCodes(OwnerAnswer owner) => _failing(
    () => _base.authenticator.newRecoveryCodes(proof: _proofOf(owner)!),
  );

  @override
  Future<void> callOffResets(OwnerAnswer owner) => _failing(
    () => _base.password.callOffResets(proof: _proofOf(owner)!),
  );

  @override
  Future<protocol.PasskeyOptions> beginPasskeySignIn() => _signedOut(
    (base) => base.modules.passkeySignIn.begin(instanceUrl: instanceUrl),
  );

  @override
  Future<PasskeySignedIn> completePasskeySignIn(
    String ceremony,
    String response,
  ) => _signedOut((base) async {
    final signedIn = await base.modules.passkeySignIn.complete(
      ceremony: _idOf(ceremony)!,
      response: response,
      instanceUrl: instanceUrl,
    );
    return PasskeySignedIn(
      grant: _grantOf(
        AuthSuccess(
          authStrategy: signedIn.authStrategy,
          token: signedIn.token,
          tokenExpiresAt: signedIn.tokenExpiresAt,
          refreshToken: signedIn.refreshToken,
          authUserId: signedIn.authUserId,
          scopeNames: signedIn.scopeNames,
        ),
      ),
      answer: signedIn,
    );
  });

  @override
  Future<protocol.PasskeyOptions> beginPasskey() =>
      _failing(() => _base.passkey.begin(instanceUrl: instanceUrl));

  @override
  Future<void> addPasskey(
    OwnerAnswer owner, {
    required String ceremony,
    required String response,
    required protocol.WrappedKeys keys,
  }) => _failing(
    () => _base.passkey.add(
      ceremony: _idOf(ceremony)!,
      response: response,
      keys: keys,
      proof: _proofOf(owner)!,
    ),
  );

  @override
  Future<List<AccountPasskey>> passkeys() => _failing(
    () async => [
      for (final passkey in await _base.passkey.list())
        AccountPasskey(
          id: passkey.id.uuid,
          provider: passkey.provider,
          host: passkey.host,
          addedAt: passkey.createdAt,
          lastUsedAt: passkey.lastUsedAt,
        ),
    ],
  );

  @override
  Future<void> removePasskey(String id, OwnerAnswer owner) => _failing(
    () => _base.passkey.remove(passkey: _idOf(id)!, proof: _proofOf(owner)!),
  );

  /// [owner] as the instance takes it, bound to the [instanceUrl]
  /// addressed.
  protocol.OwnerProof? _proofOf(OwnerAnswer? owner) => switch (owner) {
    null => null,
    (:final challenge, :final answer, :final totpCode, :final recoveryCode) =>
      protocol.OwnerProof(
        challenge: challenge.challenge,
        clientValue: answer.clientValue,
        clientProof: answer.clientProof,
        instanceUrl: instanceUrl,
        totpCode: totpCode,
        recoveryCode: recoveryCode,
      ),
  };

  @override
  Future<PasswordWays> ways() => _failing(() async {
    final ways = await _base.account.signInWays();
    return (
      email: ways.email,
      password: ways.password,
      handle: ways.handle,
      authenticator: ways.authenticator,
      secondFactorWorks: ways.secondFactorWorks,
      sessionEndedForProofsAt: ways.sessionEndedForProofsAt,
      authenticatorResetAt: ways.authenticatorResetAt,
      accountResetAt: ways.accountResetAt,
    );
  });

  @override
  Future<void> dismissSessionEndedWarning({SessionGrant? as}) =>
      _as(as, (base) => base.password.dismissSessionEndedWarning());

  @override
  Future<protocol.PasswordChallenge> beginChange({
    SessionGrant? as,
    String? waiting,
  }) => _as(
    as,
    (base) => waiting == null
        ? base.password.beginChange()
        : base.waiting.beginChange(pass: waiting),
  );

  @override
  Future<void> deleteAccount(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
  }) => _failing(() async {
    await _base.account.delete(
      proof: protocol.DeletionProof(
        challenge: challenge.challenge,
        clientValue: answer.clientValue,
        clientProof: answer.clientProof,
        totpCode: totpCode,
        recoveryCode: recoveryCode,
        request: _idOf(request),
        code: code,
        instanceUrl: instanceUrl,
      ),
    );
    // The server ended every session of the person; forget this device's
    // copy, which signs out here too.
    await _client.auth.updateSignedInUser(null);
  });

  @override
  Future<void> change(
    OwnerAnswer owner, {
    required protocol.NewPassword password,
  }) => _failing(
    () => _base.password.change(proof: _proofOf(owner)!, password: password),
  );

  @override
  Future<void> setRecoveryKeys(
    OwnerAnswer owner, {
    required protocol.WrappedKeys keys,
    required ByteData proofKey,
  }) => _failing(
    () => _base.password.setRecoveryKeys(
      proof: _proofOf(owner)!,
      recoveryKeys: keys,
      recoveryProofKey: proofKey,
    ),
  );

  @override
  Future<DateTime> resetAuthenticator(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    required String address,
    required String language,
    String? request,
    String? code,
    protocol.KeyProofChallenge? keyChallenge,
    ByteData? signature,
  }) => _signedOut(
    (base) async => (await base.modules.accountRecovery.resetAuthenticator(
      challenge: challenge.challenge,
      clientValue: answer.clientValue,
      clientProof: answer.clientProof,
      address: address,
      language: language,
      request: _idOf(request),
      code: code,
      keyChallenge: keyChallenge?.challenge,
      signature: signature,
      instanceUrl: instanceUrl,
    )).takesEffectAt,
  );

  @override
  Future<protocol.KeyProofChallenge> beginKeyProof(String address) =>
      _signedOut(
        (base) => base.modules.accountRecovery.beginKeyProof(address: address),
      );

  @override
  Future<SessionGrant> resetPassword(
    protocol.KeyProofChallenge challenge,
    ByteData signature, {
    required protocol.NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String address,
    required String language,
  }) => _signedOut(
    (base) async => _grantOf(
      await base.modules.accountRecovery.resetPassword(
        challenge: challenge.challenge,
        signature: signature,
        password: password,
        totpCode: totpCode,
        recoveryCode: recoveryCode,
        instanceUrl: instanceUrl,
        address: address,
        language: language,
      ),
    ),
  );

  @override
  Future<DateTime> startAccountReset({
    required String address,
    required String language,
    required String request,
    required String code,
  }) => _signedOut(
    (base) async => (await base.modules.accountRecovery.startAccountReset(
      address: address,
      language: language,
      request: _idOf(request)!,
      code: code,
    )).takesEffectAt,
  );

  @override
  Future<SessionGrant> completeAccountReset(
    protocol.PasswordSetup setup, {
    required String address,
    required String request,
    required String code,
  }) => _signedOut(
    (base) async => _grantOf(
      await base.modules.accountRecovery.completeAccountReset(
        address: address,
        request: _idOf(request)!,
        code: code,
        setup: setup,
      ),
    ),
  );

  static SessionGrant _grantOf(AuthSuccess session) =>
      SessionGrant(session.authUserId.uuid, session);

  static UuidValue? _idOf(String? id) =>
      id == null ? null : UuidValue.withValidation(id);

  /// What [call] gives on a client of halkyone_base without a session.
  Future<T> _signedOut<T>(Future<T> Function(BaseClient base) call) =>
      _failing(() => _calls.signedOut(call));

  /// What [call] gives on the device's session, or on [grant]'s.
  Future<T> _as<T>(
    SessionGrant? grant,
    Future<T> Function(protocol.Caller base) call,
  ) => _failing(() => _calls.asGrant(grant, call));
}

/// What [call] gives; the instance's refusals, and failing to reach it, as
/// [PasswordFailed], and a wait for the operator in place of a session as
/// [AccountWaits] (Halkyon's ADR 0021, D31).
Future<T> _failing<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on PasswordFailed {
    rethrow;
  } on AccountWaits {
    rethrow;
  } on protocol.AccountWaitingException catch (waiting) {
    throw accountWaitsOf(waiting);
  } on protocol.SignUpRefusedException catch (refusal) {
    throw PasswordFailed(switch (refusal.reason) {
      protocol.SignUpRefusal.closed => PasswordProblem.signUpsClosed,
      protocol.SignUpRefusal.tooManyWaiting => PasswordProblem.tooManyWaiting,
    });
  } on protocol.PasswordRefusedException catch (refusal) {
    throw PasswordFailed(
      passwordProblemOf(refusal.reason),
      takesEffectAt: refusal.takesEffectAt,
    );
  } on protocol.EmailSignInRefusedException catch (refusal) {
    throw PasswordFailed(switch (refusal.reason) {
      protocol.EmailSignInRefusal.unavailable => PasswordProblem.unavailable,
      protocol.EmailSignInRefusal.notAnAddress => PasswordProblem.notAnAddress,
      protocol.EmailSignInRefusal.tooManyCodes => PasswordProblem.tooManyCodes,
      protocol.EmailSignInRefusal.wrongCode => PasswordProblem.wrongMailCode,
      protocol.EmailSignInRefusal.tooManyTries =>
        PasswordProblem.tooManyMailTries,
      protocol.EmailSignInRefusal.codeExpired =>
        PasswordProblem.mailCodeExpired,
      protocol.EmailSignInRefusal.otherAddressLinked =>
        PasswordProblem.otherAddressLinked,
      protocol.EmailSignInRefusal.mailFailed => PasswordProblem.mailFailed,
      protocol.EmailSignInRefusal.usePassword => PasswordProblem.passwordExists,
    });
  } on protocol.ProfileRefusedException catch (refusal) {
    throw PasswordFailed(switch (handleProblemOf(refusal.reason)) {
      HandleProblem.reserved => PasswordProblem.handleReserved,
      HandleProblem.taken => PasswordProblem.handleTaken,
      HandleProblem.tooManyChecks => PasswordProblem.tooManyHandleChecks,
      // None but a handle's a password's setup meets.
      HandleProblem.invalid || null => PasswordProblem.handleInvalid,
    });
  } on Exception {
    // No connection, the instance's own error, a timeout.
    throw const PasswordFailed(PasswordProblem.failed);
  }
}

/// What the instance says of a handle [call] checks: null for free, else
/// why not, too many checks among them (an answer to show at the handle, as
/// its others); its other refusals as [_failing]'s.
Future<HandleProblem?> _handleChecked(
  Future<protocol.ProfileRefusal?> Function() call,
) async {
  try {
    return switch (await _failing(call)) {
      final reason? => handleProblemOf(reason) ?? HandleProblem.invalid,
      null => null,
    };
  } on PasswordFailed catch (failed) {
    if (failed.problem == PasswordProblem.tooManyHandleChecks) {
      return HandleProblem.tooManyChecks;
    }
    rethrow;
  }
}

/// What the instance's [reason] means for the person, wherever a password's
/// keys refuse (`PasswordRefusedException`).
PasswordProblem passwordProblemOf(
  protocol.PasswordRefusal reason,
) => switch (reason) {
  protocol.PasswordRefusal.unavailable => PasswordProblem.unavailable,
  protocol.PasswordRefusal.wrongCredentials => PasswordProblem.wrongCredentials,
  protocol.PasswordRefusal.tooManyAttempts => PasswordProblem.tooManyAttempts,
  protocol.PasswordRefusal.challengeExpired => PasswordProblem.challengeExpired,
  protocol.PasswordRefusal.setupIncomplete => PasswordProblem.setupIncomplete,
  protocol.PasswordRefusal.invalidSetup => PasswordProblem.invalidSetup,
  protocol.PasswordRefusal.passwordExists => PasswordProblem.passwordExists,
  protocol.PasswordRefusal.addressTaken => PasswordProblem.addressTaken,
  protocol.PasswordRefusal.noPassword => PasswordProblem.noPassword,
  protocol.PasswordRefusal.unknownAuthenticator =>
    PasswordProblem.unknownAuthenticator,
  protocol.PasswordRefusal.lastAuthenticator =>
    PasswordProblem.lastAuthenticator,
  protocol.PasswordRefusal.tooManyAuthenticators =>
    PasswordProblem.tooManyAuthenticators,
  protocol.PasswordRefusal.wrongCode => PasswordProblem.wrongCode,
  protocol.PasswordRefusal.notDue => PasswordProblem.notDue,
  protocol.PasswordRefusal.noReset => PasswordProblem.noReset,
  // The instance answers by another name than the device addressed it by:
  // what the device proved is bound to that name, so nothing it says can
  // be taken as the instance's.
  protocol.PasswordRefusal.otherInstance => PasswordProblem.instanceUnproven,
  protocol.PasswordRefusal.codesWait => PasswordProblem.codesWait,
  protocol.PasswordRefusal.sessionEnded => PasswordProblem.sessionEnded,
  protocol.PasswordRefusal.signedInBefore => PasswordProblem.signedInBefore,
  protocol.PasswordRefusal.passkeyRefused => PasswordProblem.passkeyRefused,
  protocol.PasswordRefusal.unknownPasskey => PasswordProblem.unknownPasskey,
  protocol.PasswordRefusal.passkeyExists => PasswordProblem.passkeyExists,
  protocol.PasswordRefusal.tooManyPasskeys => PasswordProblem.tooManyPasskeys,
};
