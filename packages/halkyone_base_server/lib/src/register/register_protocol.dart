import 'package:halkyone_base_server/src/generated/protocol.dart';

// How the members of an instance ask its register (ADR 0016): a POST of JSON
// to the register's web server at [registerPath]/<operation>, the instance's
// shared secret as the bearer token. The answer is JSON: 200 with what was
// asked for; 409 with a refusal, as the module's endpoints would refuse
// (`{"refusal": {"kind": "email", "reason": "wrongCode"}}`); 404 where a
// profile is missing (`{"notFound": "profile"}`); 400 for a request it can't
// read; 401 without the right secret.

/// Where on the register's web server members ask it.
const registerPath = '/halkyon-base/register';

/// The operations, by the name in their path.
abstract final class RegisterOperation {
  static const profileOf = 'profile-of';
  static const profilesOf = 'profiles-of';
  static const publicKeysOf = 'public-keys-of';
  static const profileByHandle = 'profile-by-handle';
  static const personWithHandle = 'person-with-handle';
  static const saveProfile = 'save-profile';
  static const checkHandle = 'check-handle';
  static const checkLinks = 'check-links';
  static const setAvatar = 'set-avatar';
  static const removeAvatar = 'remove-avatar';
  static const removeProfile = 'remove-profile';
  static const fixHandle = 'fix-handle';
  static const emailSignInOffered = 'email-sign-in-offered';
  static const sendSignInCode = 'send-sign-in-code';
  static const sendSpaceInvitation = 'send-space-invitation';
  static const proveAddressCode = 'prove-address-code';
  static const signInWaysOf = 'sign-in-ways-of';
  static const noteSessionEndedForProofs = 'note-session-ended-for-proofs';
  static const dismissSessionEndedWarning = 'dismiss-session-ended-warning';
  static const deleteAccount = 'delete-account';
  static const knownAccounts = 'known-accounts';
  static const passwordSignInOffered = 'password-sign-in-offered';
  static const setPassword = 'set-password';
  static const beginPasswordSignIn = 'begin-password-sign-in';
  static const completePasswordSignIn = 'complete-password-sign-in';
  static const checkSignUpHandle = 'check-sign-up-handle';
  static const signUpWithCode = 'sign-up-with-code';
  static const enrolAuthenticator = 'enrol-authenticator';
  static const confirmAuthenticator = 'confirm-authenticator';
  static const authenticatorsOf = 'authenticators-of';
  static const removeAuthenticator = 'remove-authenticator';
  static const newRecoveryCodes = 'new-recovery-codes';
  static const resetAuthenticator = 'reset-authenticator';
  static const beginPasskeySignIn = 'begin-passkey-sign-in';
  static const completePasskeySignIn = 'complete-passkey-sign-in';
  static const beginPasskey = 'begin-passkey';
  static const addPasskey = 'add-passkey';
  static const passkeysOf = 'passkeys-of';
  static const removePasskey = 'remove-passkey';
  static const beginKeyProof = 'begin-key-proof';
  static const resetPasswordWithPhrase = 'reset-password-with-phrase';
  static const startAccountReset = 'start-account-reset';
  static const completeAccountReset = 'complete-account-reset';
  static const beginPasswordChange = 'begin-password-change';
  static const changePassword = 'change-password';
  static const setRecoveryKeys = 'set-recovery-keys';
  static const callOffResets = 'call-off-resets';
  static const signUpMode = 'sign-up-mode';
  static const waitOf = 'wait-of';
  static const lookWhileWaiting = 'look-while-waiting';
  static const deleteWaitingAccount = 'delete-waiting-account';
  static const forgetWaitingPass = 'forget-waiting-pass';
  static const accountWaitingFirstAuthenticator =
      'account-waiting-first-authenticator';
  static const agentsOffered = 'agents-offered';
  static const createAgent = 'create-agent';
  static const agentsOf = 'agents-of';
  static const newAgentToken = 'new-agent-token';
  static const revokeAgentToken = 'revoke-agent-token';
  static const deleteAgent = 'delete-agent';
  static const agentWithToken = 'agent-with-token';
  static const setAgentKeys = 'set-agent-keys';
  static const agentOwners = 'agent-owners';
}

/// A refusal the register answered, as its JSON: the exception the module's
/// endpoints throw, by its kind and reason.
Map<String, Object?>? refusalJson(Object error) => switch (error) {
  EmailSignInRefusedException(:final reason) => {
    'kind': 'email',
    'reason': reason.name,
  },
  ProfileRefusedException(:final reason) => {
    'kind': 'profile',
    'reason': reason.name,
  },
  SignUpRefusedException(:final reason) => {
    'kind': 'signUp',
    'reason': reason.name,
  },
  PasswordRefusedException(:final reason, :final takesEffectAt) => {
    'kind': 'password',
    'reason': reason.name,
    'takesEffectAt': ?takesEffectAt?.toUtc().toIso8601String(),
  },
  AgentRefusedException(:final reason) => {
    'kind': 'agent',
    'reason': reason.name,
  },
  _ => null,
};

/// The exception [json] (a refusal's) stands for; null for one this server
/// doesn't know, which then counts as the register failing.
Exception? refusalFrom(Object? json) => switch (json) {
  {'kind': 'email', 'reason': final String reason} => switch (EmailSignInRefusal
      .values
      .asNameMap()[reason]) {
    final reason? => EmailSignInRefusedException(reason: reason),
    null => null,
  },
  {'kind': 'profile', 'reason': final String reason} => switch (ProfileRefusal
      .values
      .asNameMap()[reason]) {
    final reason? => ProfileRefusedException(reason: reason),
    null => null,
  },
  {'kind': 'signUp', 'reason': final String reason} => switch (SignUpRefusal
      .values
      .asNameMap()[reason]) {
    final reason? => SignUpRefusedException(reason: reason),
    null => null,
  },
  {'kind': 'password', 'reason': final String reason} => switch (PasswordRefusal
      .values
      .asNameMap()[reason]) {
    final reason? => PasswordRefusedException(
      reason: reason,
      takesEffectAt: switch (json['takesEffectAt']) {
        final String at => DateTime.tryParse(at)?.toUtc(),
        _ => null,
      },
    ),
    null => null,
  },
  {'kind': 'agent', 'reason': final String reason} => switch (AgentRefusal
      .values
      .asNameMap()[reason]) {
    final reason? => AgentRefusedException(reason: reason),
    null => null,
  },
  _ => null,
};

/// The register couldn't be asked, or answered what this server can't read:
/// the call fails as the server's own error would.
final class RegisterUnavailableException implements Exception {
  RegisterUnavailableException(this.message);

  final String message;

  @override
  String toString() => 'RegisterUnavailableException: $message';
}
