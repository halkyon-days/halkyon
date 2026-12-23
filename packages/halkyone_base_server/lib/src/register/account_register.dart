import 'dart:typed_data';

import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/register/local_register.dart';
import 'package:halkyone_base_server/src/register/remote_register.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';

/// The instance's register of accounts (ADR 0016): what one person is across
/// every service of the instance, kept by the service its operator names.
/// This server asks it here for everything the register keeps, so the same
/// call works whether this server holds the register itself
/// ([LocalRegister]) or is one of its members.
///
/// A person is named by their account ID, which is their `AuthUser`'s ID in
/// every service of the instance.
abstract interface class AccountRegister {
  /// The register [pod] asks: its own database while it holds the register
  /// (also unconfigured, as tests of a host's own code run), else the
  /// register's server ([RemoteRegister]), which needs the instance's shared
  /// secret.
  static AccountRegister of(Serverpod pod) =>
      _ofPod[pod] ??
      switch (HalkyonBase.maybeOf(pod)?.accounts) {
        MemberOfRegister(:final register) => RemoteRegister(
          register,
          secret:
              instanceSecretOf(pod) ??
              (throw StateError(
                'A member of an instance needs its shared secret: set '
                'instanceSecret in the passwords (INSTANCE_SECRET).',
              )),
        ),
        HoldsRegister() || null => const LocalRegister(),
      };

  /// Puts [register] in place of the one [pod] asks, or with null the one its
  /// configuration names back: tests do.
  static void use(Serverpod pod, AccountRegister? register) =>
      _ofPod[pod] = register;

  static final _ofPod = Expando<AccountRegister>('Account register');

  /// [person]'s public profile, as apps see it; null for none.
  Future<Profile?> profileOf(Session session, UuidValue person);

  /// The public profiles of those of [people] who have one, by person.
  Future<Map<UuidValue, Profile>> profilesOf(
    Session session,
    Set<UuidValue> people,
  );

  /// The public keys of those of [people] who have keys (ADR 0017), by
  /// person: what a device seals a shared key to and checks its sealer by
  /// (Halkyon's ADR 0044, D3), pinning them (D18).
  Future<Map<UuidValue, AccountPublicKeys>> publicKeysOf(
    Session session,
    Set<UuidValue> people,
  );

  /// The public profile whose handle is [handle], whatever its case; null for
  /// none.
  Future<Profile?> profileByHandle(Session session, String handle);

  /// The person whose handle is [handle], whatever its case; null for none.
  /// For a host's own code (who is blocked, who wrote), never for apps:
  /// profiles never say whose they are.
  Future<UuidValue?> personWithHandle(Session session, String handle);

  /// Saves [person]'s public profile, making it if they have none. Throws
  /// `ProfileRefusedException` when it can't be saved (see
  /// `ProfileRefusal`): a handle someone else has, whatever its case, or a
  /// new handle once theirs is fixed. A handle new for them counts as an
  /// answer about it (`countHandleCheck`), for them and from [network] where
  /// given (a host's tests give none).
  Future<Profile> saveProfile(
    Session session,
    UuidValue person, {
    required String handle,
    required String displayName,
    required String bio,
    required List<String> links,
    String? network,
  });

  /// Why [handle] couldn't be [person]'s, as saving it would refuse it; null
  /// when it can. Counted (`countHandleCheck`) for them and from [network],
  /// unless it is theirs or no handle at all.
  Future<ProfileRefusal?> checkHandle(
    Session session,
    UuidValue person,
    String handle, {
    required String network,
  });

  /// Checks which of [person]'s links' pages link back to their profile's
  /// page with `rel="me"`, and keeps the answer; at most 10 times an hour.
  /// Throws `ProfileNotFoundException` while they have no profile.
  Future<Profile> checkLinks(Session session, UuidValue person);

  /// Shows [png] as [person]'s avatar: a PNG of at most 1 MB. Throws
  /// `ProfileRefusedException` for anything else, and
  /// `ProfileNotFoundException` while they have no profile.
  Future<Profile> setAvatar(Session session, UuidValue person, ByteData png);

  /// Shows no avatar for [person] any more. Throws
  /// `ProfileNotFoundException` while they have no profile.
  Future<Profile> removeAvatar(Session session, UuidValue person);

  /// Removes what [person]'s public profile shows (display name, bio, links,
  /// avatar), making it private again, the handle kept theirs (Halkyon
  /// Halkyon's ADR 0020, D27); returns it, null when they have none. Throws
  /// `ProfileRefusedException` once their handle is fixed.
  Future<Profile?> removeProfile(Session session, UuidValue person);

  /// Fixes [person]'s handle, as others now refer to it (Halkyon Learn: their
  /// first publish); nothing when it is fixed already or they have no
  /// profile.
  Future<void> fixHandle(Session session, UuidValue person);

  /// Whether people can sign in with an email address: the register mails
  /// the codes.
  Future<bool> emailSignInOffered(Session session);

  /// Mails a code for [purpose] to [address] in [language], the codes asked
  /// for from [network] counted; the request it answers. Refusals as
  /// `sendSignInCode`'s.
  Future<UuidValue> sendSignInCode(
    Session session, {
    required String address,
    required String language,
    required EmailCodePurpose purpose,
    required String network,
  });

  /// Mails an invitation to a shared space to [address] in [language]
  /// (Halkyon's ADR 0044, D37), the mails asked for from [network] counted:
  /// the address's keyed hash, which the invitation keeps. Refusals as
  /// `sendSpaceInvitation`'s.
  Future<String> sendSpaceInvitation(
    Session session, {
    required String address,
    required String language,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String network,
  });

  /// The keyed hash of the address [code] proves for [request], asked for
  /// [purpose], once. Refusals as `proveAddressCode`'s.
  Future<String> proveAddressCode(
    Session session, {
    required UuidValue request,
    required String code,
    required EmailCodePurpose purpose,
  });

  /// How [person] signs in: with an email address, a password and whether an authenticator is confirmed; and their warning that a
  /// session was ended for its wrong proofs, if any.
  Future<SignInWays> signInWaysOf(Session session, UuidValue person);

  /// Warns [person] that a session of theirs was ended for ten wrong proofs
  /// in a row (ADR 0017, the fourth reading), as of now: a member tells it
  /// of its own sessions.
  Future<void> noteSessionEndedForProofs(Session session, UuidValue person);

  /// Dismisses [person]'s warning that a session was ended for its proofs.
  Future<void> dismissSessionEndedWarning(
    Session session,
    UuidValue person, {
    required DateTime? sessionMadeAt,
  });

  /// Whether people sign in with a password and TOTP (ADR 0017): the
  /// register holds the keys it needs.
  Future<bool> passwordSignInOffered(Session session);

  /// Gives [person] the password [setup] describes, with their own address,
  /// which [code] proves for [request]; [handle] where they have none,
  /// counted as a check from [network]. Replacing a setup never finished
  /// ends every other session of the account but [keepSession]. Refusals as
  /// `setPassword`'s.
  Future<void> setPassword(
    Session session, {
    required UuidValue person,
    required PasswordSetup setup,
    UuidValue? request,
    String? code,
    String? handle,
    required String network,
    UuidValue? keepSession,
  });

  /// A password sign-in's first step for [address], the sign-ins begun from
  /// [network] counted. Refusals as `beginPasswordSignIn`'s.
  Future<PasswordChallenge> beginPasswordSignIn(
    Session session, {
    required String address,
    required String network,
  });

  /// A password sign-in's second step: the account it proved, for the
  /// caller's session; a [code] mailed for [request] in place of the second
  /// factor of a setup never finished. Refusals as
  /// `completePasswordSignIn`'s.
  Future<PasswordProof> completePasswordSignIn(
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
  });

  /// Whether someone signing up with the code mailed for [request] could
  /// take [handle], the checks from [network] counted; null where they
  /// could. Refusals as `checkSignUpHandle`'s.
  Future<ProfileRefusal?> checkSignUpHandle(
    Session session, {
    required UuidValue request,
    required String handle,
    required String network,
  });

  /// Signs up with the address [code] proves for [request], the password
  /// [setup] describes and [handle], counted as a check from [network]: the
  /// account, new or one with the address and no password, for the caller's
  /// session. Refusals as `signUpWithCode`'s.
  Future<UuidValue> signUpWithCode(
    Session session, {
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
    required String handle,
    required String network,
  });

  /// A new authenticator of [person]. Refusals as `enrolAuthenticator`'s.
  Future<AuthenticatorEnrolment> enrolAuthenticator(
    Session session, {
    required UuidValue person,
    required String name,
    required String label,
  });

  /// Confirms [person]'s [authenticator], with the owner's [proof] where
  /// the account has one confirmed already; the first one's recovery codes.
  /// Refusals as `confirmAuthenticator`'s.
  Future<List<String>> confirmAuthenticator(
    Session session, {
    required UuidValue person,
    required UuidValue authenticator,
    required String code,
    OwnerProof? proof,
  });

  /// [person]'s authenticators, the oldest first.
  Future<List<Authenticator>> authenticatorsOf(
    Session session,
    UuidValue person,
  );

  /// Removes [person]'s [authenticator]. Refusals as
  /// `removeAuthenticator`'s.
  Future<void> removeAuthenticator(
    Session session, {
    required UuidValue person,
    required UuidValue authenticator,
    OwnerProof? proof,
  });

  /// New recovery codes for [person], with the owner's [proof]. Refusals as
  /// `newRecoveryCodes`'.
  Future<List<String>> newRecoveryCodes(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
  });

  /// Begins a sign-in with a passkey for [party], the server the device
  /// addressed, those from [network] counted. Refusals as
  /// `beginPasskeySignIn`'s.
  Future<PasskeyOptions> beginPasskeySignIn(
    Session session, {
    required PasskeyRelyingParty party,
    required String network,
  });

  /// The account the passkey that answered [ceremony] proved, for the
  /// caller's session. Refusals as `completePasskeySignIn`'s.
  Future<PasskeyProof> completePasskeySignIn(
    Session session, {
    required PasskeyRelyingParty party,
    required UuidValue ceremony,
    required String response,
  });

  /// Begins making a passkey of [person]'s for [party]. Refusals as
  /// `beginPasskey`'s.
  Future<PasskeyOptions> beginPasskey(
    Session session, {
    required UuidValue person,
    required PasskeyRelyingParty party,
  });

  /// Keeps the passkey made in [ceremony], with the owner's [proof].
  /// Refusals as `addPasskey`'s.
  Future<Passkey> addPasskey(
    Session session, {
    required UuidValue person,
    required PasskeyRelyingParty party,
    required UuidValue ceremony,
    required String response,
    required WrappedKeys keys,
    required OwnerProof proof,
  });

  /// [person]'s passkeys, the latest added first.
  Future<List<Passkey>> passkeysOf(Session session, UuidValue person);

  /// Removes [person]'s [passkey], with the owner's [proof]. Refusals as
  /// `removePasskey`'s.
  Future<void> removePasskey(
    Session session, {
    required UuidValue person,
    required UuidValue passkey,
    required OwnerProof proof,
  });

  /// Asks for the reset of a lost authenticator. Refusals as
  /// `resetAuthenticator`'s.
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
  });

  /// The first step of proving the recovery phrase for [address], the
  /// proofs begun from [network] counted. Refusals as `beginKeyProof`'s.
  Future<KeyProofChallenge> beginKeyProof(
    Session session, {
    required String address,
    required String network,
  });

  /// Sets a new password with the recovery phrase's proof; the account, for
  /// the caller's session made after its sessions ended. Refusals as
  /// `resetPasswordWithPhrase`'s.
  Future<AccountSessionsEnded> resetPasswordWithPhrase(
    Session session, {
    required UuidValue challenge,
    required ByteData signature,
    required NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String instanceUrl,
    required String address,
    required String language,
  });

  /// Asks for the reset of a whole account. Refusals as
  /// `startAccountReset`'s.
  Future<ResetPending> startAccountReset(
    Session session, {
    required String address,
    required String language,
    required UuidValue request,
    required String code,
  });

  /// Carries out the reset of a whole account; the account, for the
  /// caller's session made after its sessions ended. Refusals as
  /// `completeAccountReset`'s.
  Future<AccountSessionsEnded> completeAccountReset(
    Session session, {
    required String address,
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
  });

  /// The first step of [person] proving their password to change it.
  /// Refusals as `beginPasswordChange`'s.
  Future<PasswordChallenge> beginPasswordChange(
    Session session, {
    required UuidValue person,
  });

  /// Changes [person]'s password, ending their sessions everywhere but
  /// [keepSession]. Refusals as `changePassword`'s.
  Future<void> changePassword(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
    required NewPassword password,
    UuidValue? keepSession,
  });

  /// Calls off every reset of [person]'s account waiting, with the owner's
  /// [proof] (ADR 0017, the full reading's H1). Refusals as
  /// `callOffResets`'.
  Future<void> callOffResets(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
  });

  /// Replaces the wrapping of [person]'s keys under their recovery phrase
  /// and the phrase's proof key, with the owner's [proof]. Refusals as
  /// `setRecoveryKeys`'.
  Future<void> setRecoveryKeys(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
    required WrappedKeys recoveryKeys,
    required ByteData recoveryProofKey,
  });

  /// Deletes the account [person] with everything the register's server has
  /// of them, and has every member of the instance delete theirs: one with a
  /// password only with [proof] (`requireOwnerToDelete`).
  Future<void> deleteAccount(
    Session session,
    UuidValue person, {
    DeletionProof? proof,
  });

  /// Those of [people] that are accounts of the register.
  Future<Set<UuidValue>> knownAccounts(
    Session session,
    Set<UuidValue> people,
  );

  /// Who may make an account on the instance (Halkyon's ADR 0021,
  /// D19), as the register's operator says.
  Future<SignUpMode> signUpMode(Session session);

  /// The wait [account] is in (D31), with a new pass for the device signing
  /// in, which a server throws in place of a session; null where it may
  /// have one.
  Future<AccountWaitingException?> waitOf(Session session, UuidValue account);

  /// Where the waiting account [pass] was handed out for stands; approved,
  /// the pass is gone with the answer.
  Future<WaitingState> lookWhileWaiting(Session session, String pass);

  /// Deletes the new account [pass] was handed out for, while it waits;
  /// whether it did.
  Future<bool> deleteWaitingAccount(Session session, String pass);

  /// Forgets [pass].
  Future<void> forgetWaitingPass(Session session, String pass);

  /// The account [pass] was handed out for, while it may set up its first
  /// authenticator. Refusals as `accountWaitingFirstAuthenticator`'s.
  Future<UuidValue> accountWaitingFirstAuthenticator(
    Session session,
    String pass,
  );

  /// Whether people may make agents (Halkyon's ADR 0044, D45): the
  /// register's operator didn't switch them off.
  Future<bool> agentsOffered(Session session);

  /// Makes an agent of [owner] called [name] with [handle], and its token
  /// (D45). Refusals as `createAgent`'s.
  Future<AgentMade> createAgent(
    Session session, {
    required UuidValue owner,
    required String name,
    required String handle,
    required String network,
  });

  /// [owner]'s agents, the first made first.
  Future<List<AgentInfo>> agentsOf(Session session, UuidValue owner);

  /// A new token for [owner]'s agent [agent], the one before and its
  /// sessions ending everywhere.
  Future<AgentMade> newAgentToken(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  });

  /// Takes [owner]'s agent [agent]'s token back, its sessions ending
  /// everywhere.
  Future<void> revokeAgentToken(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  });

  /// Deletes [owner]'s agent [agent], as an account is deleted.
  Future<void> deleteAgent(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  });

  /// The agent [token] signs in, from [network], its use stamped. Refusals
  /// as `agentWithToken`'s.
  Future<UuidValue> agentWithToken(
    Session session, {
    required String token,
    required String network,
  });

  /// Sets [agent]'s public keys, once.
  Future<void> setAgentKeys(
    Session session, {
    required UuidValue agent,
    required ByteData encryption,
    required ByteData signing,
  });

  /// Those of [people] that are agents, each with its owner.
  Future<Map<UuidValue, UuidValue>> agentOwners(
    Session session,
    Set<UuidValue> people,
  );
}
