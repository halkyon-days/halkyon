import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/admission/admission.dart' as admission;
import 'package:halkyone_base_server/src/admission/sign_up_config.dart';
import 'package:halkyone_base_server/src/agent/agents.dart' as agents;
import 'package:halkyone_base_server/src/agent/agents_config.dart';
import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/auth/email.dart' as email;
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/passkey/passkeys.dart' as passkeys;
import 'package:halkyone_base_server/src/password/account_recovery.dart'
    as recovery;
import 'package:halkyone_base_server/src/password/account_resets.dart'
    as account_resets;
import 'package:halkyone_base_server/src/password/authenticators.dart'
    as authenticators;
import 'package:halkyone_base_server/src/password/owner_proof_tries.dart'
    as owner_proofs;
import 'package:halkyone_base_server/src/password/password_change.dart'
    as change;
import 'package:halkyone_base_server/src/password/password_config.dart';
import 'package:halkyone_base_server/src/password/passwords.dart' as passwords;
import 'package:halkyone_base_server/src/profile/first_handle.dart';
import 'package:halkyone_base_server/src/profile/handle_checks.dart';
import 'package:halkyone_base_server/src/profile/link_verification.dart';
import 'package:halkyone_base_server/src/profile/profile_rules.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/register/deletion_notices.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The register held by this server, in its own database: on the instance's
/// register (ADR 0016), and on any server of an instance with one service.
final class LocalRegister implements AccountRegister {
  const LocalRegister();

  @override
  Future<Profile?> profileOf(Session session, UuidValue person) async {
    final row = await _rowOf(session, person);
    return row == null ? null : await profileViewOf(session, row);
  }

  @override
  Future<Map<UuidValue, Profile>> profilesOf(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    // SELECT … FROM "public_profile" WHERE "authUserId" = ANY($1)
    final rows = await PublicProfile.db.find(
      session,
      where: (t) => t.authUserId.inSet(people),
    );
    return {
      for (final row in rows) row.authUserId: await profileViewOf(session, row),
    };
  }

  @override
  Future<Map<UuidValue, AccountPublicKeys>> publicKeysOf(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    // SELECT … FROM "account_password" WHERE "authUserId" = ANY($1)
    final rows = await AccountPassword.db.find(
      session,
      where: (t) => t.authUserId.inSet(people),
    );
    return {
      for (final row in rows)
        row.authUserId: AccountPublicKeys(
          encryption: row.encryptionPublicKey,
          signing: row.signingPublicKey,
        ),
      // Agents' own (Halkyon's ADR 0044, D6): they have no password.
      ...await agents.agentPublicKeysOf(session, people),
    };
  }

  @override
  Future<Profile?> profileByHandle(Session session, String handle) async {
    if (!isHandle(handle)) {
      return null;
    }
    // SELECT … FROM "public_profile" WHERE "handleKey" = $1
    final row = await PublicProfile.db.findFirstRow(
      session,
      where: (t) => t.handleKey.equals(handle.toLowerCase()),
    );
    // Until its person goes public, as nobody's (D5).
    return row == null || !isPublic(row)
        ? null
        : await profileViewOf(session, row);
  }

  @override
  Future<UuidValue?> personWithHandle(Session session, String handle) async {
    if (!isHandle(handle)) {
      return null;
    }
    // SELECT "authUserId" FROM "public_profile" WHERE "handleKey" = $1
    final row = await PublicProfile.db.findFirstRow(
      session,
      where: (t) => t.handleKey.equals(handle.toLowerCase()),
    );
    return row?.authUserId;
  }

  @override
  Future<Profile> saveProfile(
    Session session,
    UuidValue person, {
    required String handle,
    required String displayName,
    required String bio,
    required List<String> links,
    String? network,
  }) async {
    final trimmed = (
      displayName: displayName.trim(),
      bio: bio.trim(),
      links: [
        for (final link in links)
          if (link.trim().isNotEmpty) link.trim(),
      ],
    );
    if (profileRefusal(
          handle: handle,
          displayName: trimmed.displayName,
          bio: trimmed.bio,
          links: trimmed.links,
        )
        case final reason?) {
      throw ProfileRefusedException(reason: reason);
    }
    final key = handle.toLowerCase();
    try {
      final saved = await session.db.transaction((transaction) async {
        final mine = await _rowOf(session, person, transaction: transaction);
        if (mine != null &&
            mine.firstPublishedAt != null &&
            mine.handleKey != key) {
          throw ProfileRefusedException(reason: ProfileRefusal.published);
        }
        if (mine?.handleKey != key) {
          // Counted apart from this transaction, which a refusal ends.
          await countHandleCheck(session, asker: person.uuid, network: network);
        }
        // SELECT … FROM "public_profile"
        //   WHERE "handleKey" = $1 AND "authUserId" <> $2
        final theirs = await PublicProfile.db.findFirstRow(
          session,
          where: (t) =>
              t.handleKey.equals(key) & t.authUserId.notEquals(person),
          transaction: transaction,
        );
        if (theirs != null) {
          throw ProfileRefusedException(reason: ProfileRefusal.handleTaken);
        }
        final now = clock.now().toUtc();
        // Checks stay with the links left as they were; a new handle moves
        // the page they linked back to, and drops them all.
        final stillVerified = [
          if (mine != null && mine.handleKey == key)
            for (final link in mine.verifiedLinks ?? const <String>[])
              if (trimmed.links.contains(link)) link,
        ];
        if (mine == null) {
          // INSERT INTO "public_profile" (…) VALUES (…)
          return await PublicProfile.db.insertRow(
            session,
            PublicProfile(
              authUserId: person,
              handle: handle,
              handleKey: key,
              displayName: trimmed.displayName,
              bio: trimmed.bio,
              links: trimmed.links,
              verifiedLinks: stillVerified,
              updatedAt: now,
            ),
            transaction: transaction,
          );
        }
        // UPDATE "public_profile" SET … WHERE "id" = $1 (the person's row)
        return await PublicProfile.db.updateRow(
          session,
          mine.copyWith(
            handle: handle,
            handleKey: key,
            displayName: trimmed.displayName,
            bio: trimmed.bio,
            links: trimmed.links,
            verifiedLinks: stillVerified,
            updatedAt: now,
          ),
          transaction: transaction,
        );
      });
      return await profileViewOf(session, saved);
    } on DatabaseQueryException catch (error) {
      // Someone took the handle between the check and the write: the unique
      // index refused it (unique_violation).
      if (error.code == '23505') {
        throw ProfileRefusedException(reason: ProfileRefusal.handleTaken);
      }
      rethrow;
    }
  }

  @override
  Future<ProfileRefusal?> checkHandle(
    Session session,
    UuidValue person,
    String handle, {
    required String network,
  }) async {
    if (profileRefusal(
          handle: handle,
          displayName: '',
          bio: '',
          links: const [],
        )
        case final reason?) {
      return reason;
    }
    final key = handle.toLowerCase();
    final mine = await _rowOf(session, person);
    if (mine?.handleKey == key) {
      return null;
    }
    if (mine?.firstPublishedAt != null) {
      return ProfileRefusal.published;
    }
    await countHandleCheck(session, asker: person.uuid, network: network);
    // SELECT … FROM "public_profile"
    //   WHERE "handleKey" = $1 AND "authUserId" <> $2
    final theirs = await PublicProfile.db.findFirstRow(
      session,
      where: (t) => t.handleKey.equals(key) & t.authUserId.notEquals(person),
    );
    return theirs == null ? null : ProfileRefusal.handleTaken;
  }

  @override
  Future<Profile> checkLinks(Session session, UuidValue person) async {
    if (!await _linkChecks.tryRecordAttempt(session, key: person.uuid)) {
      throw ProfileRefusedException(reason: ProfileRefusal.tooManyLinkChecks);
    }
    final mine = await _requireRowOf(session, person);
    final verified = await verifiedLinksOf(
      LinkChecks.of(session.serverpod).fetcher,
      mine.links,
      profileUrl: profilePageUrl(session.serverpod, mine.handle),
    );
    // UPDATE "public_profile" SET "verifiedLinks" = $1
    //   WHERE "id" = $2 AND "handleKey" = $3 (unless the page moved
    //   meanwhile; links changed meanwhile show only if still there)
    final checked = await PublicProfile.db.updateWhere(
      session,
      columnValues: (t) => [t.verifiedLinks(verified)],
      where: (t) => t.id.equals(mine.id) & t.handleKey.equals(mine.handleKey),
    );
    return await profileViewOf(session, checked.firstOrNull ?? mine);
  }

  /// How often a person's links are checked: each check fetches every page
  /// they link.
  static final _linkChecks = DatabaseRateLimiter(
    RateLimiterConfig(
      domain: 'profile',
      source: 'link_checks',
      maxAttempts: 10,
      timeframe: const Duration(hours: 1),
    ),
  );

  @override
  Future<Profile> setAvatar(
    Session session,
    UuidValue person,
    ByteData png,
  ) async {
    if (!isAvatar(png)) {
      throw ProfileRefusedException(reason: ProfileRefusal.avatarInvalid);
    }
    final mine = await _requireRowOf(session, person);
    final hash = sha256
        .convert(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes))
        .toString();
    if (!await session.storage.fileExists(
      storageId: avatarStorage,
      path: avatarPath(hash),
    )) {
      await session.storage.storeFile(
        storageId: avatarStorage,
        path: avatarPath(hash),
        byteData: png,
      );
    }
    // UPDATE "public_profile" SET "avatarHash" = $1 WHERE "id" = $2 (the
    // person's row)
    final saved = await PublicProfile.db.updateRow(
      session,
      mine.copyWith(avatarHash: hash, updatedAt: clock.now().toUtc()),
    );
    if (mine.avatarHash case final before? when before != hash) {
      await forgetAvatar(session, before);
    }
    return await profileViewOf(session, saved);
  }

  @override
  Future<Profile> removeAvatar(Session session, UuidValue person) async {
    final mine = await _requireRowOf(session, person);
    // UPDATE "public_profile" SET "avatarHash" = NULL WHERE "id" = $1
    final saved = await PublicProfile.db.updateRow(
      session,
      mine.copyWith(
        // Not the default: the generated copyWith tells an explicit null
        // (clear it) from no argument (keep it), which the lint can't see.
        // ignore: avoid_redundant_argument_values
        avatarHash: null,
        updatedAt: clock.now().toUtc(),
      ),
    );
    if (mine.avatarHash case final before?) {
      await forgetAvatar(session, before);
    }
    return await profileViewOf(session, saved);
  }

  @override
  Future<Profile?> removeProfile(Session session, UuidValue person) async {
    final mine = await _rowOf(session, person);
    if (mine == null) {
      return null;
    }
    if (mine.firstPublishedAt != null) {
      throw ProfileRefusedException(reason: ProfileRefusal.published);
    }
    // UPDATE "public_profile" SET "displayName" = '', "bio" = '',
    //   "links" = '[]', "verifiedLinks" = NULL, "avatarHash" = NULL,
    //   "updatedAt" = $1 WHERE "id" = $2
    final emptied = await PublicProfile.db.updateRow(
      session,
      mine.copyWith(
        displayName: '',
        bio: '',
        links: const [],
        // Not the default: the generated copyWith tells an explicit null
        // (clear it) from no argument (keep it).
        verifiedLinks: null,
        // As above.
        // ignore: avoid_redundant_argument_values
        avatarHash: null,
        updatedAt: clock.now().toUtc(),
      ),
    );
    if (mine.avatarHash case final hash?) {
      await forgetAvatar(session, hash);
    }
    return await profileViewOf(session, emptied);
  }

  @override
  Future<void> fixHandle(Session session, UuidValue person) async {
    // UPDATE "public_profile" SET "firstPublishedAt" = $1
    //   WHERE "authUserId" = $2 AND "firstPublishedAt" IS NULL
    await PublicProfile.db.updateWhere(
      session,
      columnValues: (t) => [t.firstPublishedAt(clock.now().toUtc())],
      where: (t) =>
          t.authUserId.equals(person) & t.firstPublishedAt.equals(null),
    );
  }

  @override
  Future<bool> emailSignInOffered(Session session) async =>
      email.emailSignInAvailable(session.serverpod);

  @override
  Future<UuidValue> sendSignInCode(
    Session session, {
    required String address,
    required String language,
    required EmailCodePurpose purpose,
    required String network,
  }) => email.sendSignInCode(
    session,
    address: address,
    language: language,
    purpose: purpose,
    network: network,
  );

  @override
  Future<String> sendSpaceInvitation(
    Session session, {
    required String address,
    required String language,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String network,
  }) => email.sendSpaceInvitation(
    session,
    address: address,
    language: language,
    inviter: inviter,
    app: app,
    link: link,
    lapsesAt: lapsesAt,
    network: network,
  );

  @override
  Future<String> proveAddressCode(
    Session session, {
    required UuidValue request,
    required String code,
    required EmailCodePurpose purpose,
  }) => email.proveAddressCode(
    session,
    request: request,
    code: code,
    purpose: purpose,
  );

  @override
  Future<SignInWays> signInWaysOf(Session session, UuidValue person) async {
    // SELECT * FROM "account_password" WHERE "authUserId" = $1
    final password = await AccountPassword.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(person),
    );
    final resets = await account_resets.waitingResets(session, person);
    return SignInWays(
      // SELECT count(*) FROM "email_identity" WHERE "authUserId" = $1
      email:
          await EmailIdentity.db.count(
            session,
            where: (t) => t.authUserId.equals(person),
          ) >
          0,
      password: password != null,
      keys: password != null,
      handle: await hasHandle(session, person),
      authenticator: await passwords.hasConfirmedAuthenticator(
        session,
        person,
      ),
      passwordOnly: await passwords.signsInWithPassword(session, person),
      secondFactorWorks: await passwords.secondFactorWorks(session, person),
      sessionEndedForProofsAt: password?.sessionEndedForProofsAt,
      authenticatorResetAt: resets.authenticator,
      accountResetAt: resets.account,
    );
  }

  @override
  Future<void> noteSessionEndedForProofs(Session session, UuidValue person) =>
      owner_proofs.noteSessionEndedForProofs(session, person);

  @override
  Future<void> dismissSessionEndedWarning(
    Session session,
    UuidValue person, {
    required DateTime? sessionMadeAt,
  }) => owner_proofs.dismissSessionEndedWarning(
    session,
    person,
    sessionMadeAt: sessionMadeAt,
  );

  @override
  Future<bool> passwordSignInOffered(Session session) async =>
      passwordSignInAvailable(session.serverpod);

  @override
  Future<void> setPassword(
    Session session, {
    required UuidValue person,
    required PasswordSetup setup,
    UuidValue? request,
    String? code,
    String? handle,
    required String network,
    UuidValue? keepSession,
  }) => passwords.setPassword(
    session,
    person: person,
    setup: setup,
    request: request,
    code: code,
    handle: handle,
    network: network,
    keepSession: keepSession,
  );

  @override
  Future<PasswordChallenge> beginPasswordSignIn(
    Session session, {
    required String address,
    required String network,
  }) => passwords.beginPasswordSignIn(
    session,
    address: address,
    network: network,
  );

  @override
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
  }) => passwords.completePasswordSignIn(
    session,
    challenge: challenge,
    clientValue: clientValue,
    clientProof: clientProof,
    totpCode: totpCode,
    recoveryCode: recoveryCode,
    request: request,
    code: code,
    instanceUrl: instanceUrl,
    address: address,
    language: language,
  );

  @override
  Future<ProfileRefusal?> checkSignUpHandle(
    Session session, {
    required UuidValue request,
    required String handle,
    required String network,
  }) => passwords.checkSignUpHandle(
    session,
    request: request,
    handle: handle,
    network: network,
  );

  @override
  Future<UuidValue> signUpWithCode(
    Session session, {
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
    required String handle,
    required String network,
  }) => passwords.signUpWithCode(
    session,
    request: request,
    code: code,
    setup: setup,
    handle: handle,
    network: network,
  );

  @override
  Future<AuthenticatorEnrolment> enrolAuthenticator(
    Session session, {
    required UuidValue person,
    required String name,
    required String label,
  }) => authenticators.enrolAuthenticator(
    session,
    person: person,
    name: name,
    label: label,
  );

  @override
  Future<List<String>> confirmAuthenticator(
    Session session, {
    required UuidValue person,
    required UuidValue authenticator,
    required String code,
    OwnerProof? proof,
  }) => authenticators.confirmAuthenticator(
    session,
    person: person,
    authenticator: authenticator,
    code: code,
    proof: proof,
  );

  @override
  Future<List<Authenticator>> authenticatorsOf(
    Session session,
    UuidValue person,
  ) => authenticators.authenticatorsOf(session, person);

  @override
  Future<void> removeAuthenticator(
    Session session, {
    required UuidValue person,
    required UuidValue authenticator,
    OwnerProof? proof,
  }) => authenticators.removeAuthenticator(
    session,
    person: person,
    authenticator: authenticator,
    proof: proof,
  );

  @override
  Future<List<String>> newRecoveryCodes(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
  }) => authenticators.newRecoveryCodes(session, person: person, proof: proof);

  @override
  Future<PasskeyOptions> beginPasskeySignIn(
    Session session, {
    required PasskeyRelyingParty party,
    required String network,
  }) => passkeys.beginPasskeySignIn(session, party: party, network: network);

  @override
  Future<PasskeyProof> completePasskeySignIn(
    Session session, {
    required PasskeyRelyingParty party,
    required UuidValue ceremony,
    required String response,
  }) => passkeys.completePasskeySignIn(
    session,
    party: party,
    ceremony: ceremony,
    response: response,
  );

  @override
  Future<PasskeyOptions> beginPasskey(
    Session session, {
    required UuidValue person,
    required PasskeyRelyingParty party,
  }) => passkeys.beginPasskey(session, person: person, party: party);

  @override
  Future<Passkey> addPasskey(
    Session session, {
    required UuidValue person,
    required PasskeyRelyingParty party,
    required UuidValue ceremony,
    required String response,
    required WrappedKeys keys,
    required OwnerProof proof,
  }) => passkeys.addPasskey(
    session,
    person: person,
    party: party,
    ceremony: ceremony,
    response: response,
    keys: keys,
    proof: proof,
  );

  @override
  Future<List<Passkey>> passkeysOf(Session session, UuidValue person) =>
      passkeys.passkeysOf(session, person);

  @override
  Future<void> removePasskey(
    Session session, {
    required UuidValue person,
    required UuidValue passkey,
    required OwnerProof proof,
  }) => passkeys.removePasskey(
    session,
    person: person,
    passkey: passkey,
    proof: proof,
  );

  @override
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
  }) => recovery.resetAuthenticator(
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
    instanceUrl: instanceUrl,
  );

  @override
  Future<KeyProofChallenge> beginKeyProof(
    Session session, {
    required String address,
    required String network,
  }) => passwords.beginKeyProof(session, address: address, network: network);

  @override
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
  }) => recovery.resetPasswordWithPhrase(
    session,
    challenge: challenge,
    signature: signature,
    password: password,
    totpCode: totpCode,
    recoveryCode: recoveryCode,
    instanceUrl: instanceUrl,
    address: address,
    language: language,
  );

  @override
  Future<ResetPending> startAccountReset(
    Session session, {
    required String address,
    required String language,
    required UuidValue request,
    required String code,
  }) => recovery.startAccountReset(
    session,
    address: address,
    language: language,
    request: request,
    code: code,
  );

  @override
  Future<AccountSessionsEnded> completeAccountReset(
    Session session, {
    required String address,
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
  }) => recovery.completeAccountReset(
    session,
    address: address,
    request: request,
    code: code,
    setup: setup,
  );

  @override
  Future<PasswordChallenge> beginPasswordChange(
    Session session, {
    required UuidValue person,
  }) => passwords.beginPasswordChange(session, person: person);

  @override
  Future<void> changePassword(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
    required NewPassword password,
    UuidValue? keepSession,
  }) => change.changePassword(
    session,
    person: person,
    proof: proof,
    password: password,
    keepSession: keepSession,
  );

  @override
  Future<void> callOffResets(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
  }) => change.callOffResets(session, person: person, proof: proof);

  @override
  Future<void> setRecoveryKeys(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
    required WrappedKeys recoveryKeys,
    required ByteData recoveryProofKey,
  }) => change.setRecoveryKeys(
    session,
    person: person,
    proof: proof,
    recoveryKeys: recoveryKeys,
    recoveryProofKey: recoveryProofKey,
  );

  @override
  Future<void> deleteAccount(
    Session session,
    UuidValue person, {
    DeletionProof? proof,
  }) async {
    await change.requireOwnerToDelete(session, person, proof);
    // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1
    if (await AuthUser.db.findById(session, person) != null) {
      await deletePerson(session, person);
      return;
    }
    // Not an account here (any more): the members are told all the same,
    // as one may still hold the person's data.
    final members = switch (HalkyonBase.maybeOf(session.serverpod)?.accounts) {
      HoldsRegister(:final members) => members,
      _ => const <Uri>[],
    };
    if (members.isEmpty) {
      return;
    }
    await session.db.transaction(
      (transaction) => keepDeletionNotices(
        session,
        person,
        members,
        transaction: transaction,
      ),
    );
    await deliverDeletionNotices(session);
  }

  @override
  Future<Set<UuidValue>> knownAccounts(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    // SELECT "id" FROM "serverpod_auth_core_user" WHERE "id" = ANY($1)
    return {
      for (final person in await AuthUser.db.find(
        session,
        where: (t) => t.id.inSet(people),
      ))
        person.id!,
    };
  }

  @override
  Future<SignUpMode> signUpMode(Session session) async =>
      signUpModeOf(session.serverpod);

  @override
  Future<AccountWaitingException?> waitOf(
    Session session,
    UuidValue account,
  ) => admission.waitOf(session, account);

  @override
  Future<WaitingState> lookWhileWaiting(Session session, String pass) =>
      admission.lookWhileWaiting(session, pass);

  @override
  Future<bool> deleteWaitingAccount(Session session, String pass) =>
      admission.deleteWaitingAccount(session, pass);

  @override
  Future<void> forgetWaitingPass(Session session, String pass) =>
      admission.forgetWaitingPass(session, pass);

  @override
  Future<UuidValue> accountWaitingFirstAuthenticator(
    Session session,
    String pass,
  ) => admission.accountWaitingFirstAuthenticator(session, pass);

  /// [person]'s profile row; null for none.
  Future<PublicProfile?> _rowOf(
    Session session,
    UuidValue person, {
    Transaction? transaction,
  }) =>
      // SELECT … FROM "public_profile" WHERE "authUserId" = $1
      PublicProfile.db.findFirstRow(
        session,
        where: (t) => t.authUserId.equals(person),
        transaction: transaction,
      );

  /// [person]'s profile row. Throws [ProfileNotFoundException] when they
  /// have none.
  Future<PublicProfile> _requireRowOf(
    Session session,
    UuidValue person,
  ) async =>
      await _rowOf(session, person) ??
      (throw ProfileNotFoundException(what: 'profile'));

  @override
  Future<bool> agentsOffered(Session session) async =>
      agentsOfferedOn(session.serverpod);

  @override
  Future<AgentMade> createAgent(
    Session session, {
    required UuidValue owner,
    required String name,
    required String handle,
    required String network,
  }) => agents.createAgent(
    session,
    owner: owner,
    name: name,
    handle: handle,
    network: network,
  );

  @override
  Future<List<AgentInfo>> agentsOf(Session session, UuidValue owner) =>
      agents.agentsOf(session, owner);

  @override
  Future<AgentMade> newAgentToken(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  }) => agents.newAgentToken(session, owner: owner, agent: agent);

  @override
  Future<void> revokeAgentToken(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  }) => agents.revokeAgentToken(session, owner: owner, agent: agent);

  @override
  Future<void> deleteAgent(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  }) => agents.deleteAgent(session, owner: owner, agent: agent);

  @override
  Future<UuidValue> agentWithToken(
    Session session, {
    required String token,
    required String network,
  }) => agents.agentWithToken(session, token: token, network: network);

  @override
  Future<void> setAgentKeys(
    Session session, {
    required UuidValue agent,
    required ByteData encryption,
    required ByteData signing,
  }) => agents.setAgentKeys(
    session,
    agent: agent,
    encryption: encryption,
    signing: signing,
  );

  @override
  Future<Map<UuidValue, UuidValue>> agentOwners(
    Session session,
    Set<UuidValue> people,
  ) => agents.agentOwnersOf(session, people);
}
