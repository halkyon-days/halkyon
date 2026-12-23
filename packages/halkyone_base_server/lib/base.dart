/// halkyone_base for a host's own code: its configuration
/// (`HalkyonBase.configure`), how people authenticate, the account's
/// deletion and the pruning, email sign-in's helpers, the instance's
/// basics, people's public profiles and their pages, the instance's register
/// (ADR 0016), signing in with a password and TOTP and getting back into an
/// account (ADR 0017, the only way in since ADR 0055), the operator's
/// assistants (Halkyon's ADR 0021), people's files (ADR 0043), the spaces people
/// share (ADR 0044), and the module's models.
library;

export 'src/admission/admission.dart'
    show
        forgetUnapprovedSignUps,
        maxWaitingPasses,
        maxWaitingSignUps,
        unapprovedSignUpLifetime,
        waitingPassLifetime;
export 'src/admission/sign_up_config.dart';
export 'src/agent/agents.dart'
    show
        agentSessionLifetime,
        agentSignInMethod,
        agentTokenLapsesAfter,
        agentTokenPrefix,
        forgetLapsedAgentTokens,
        maxAgentsPerPerson;
export 'src/agent/agents_config.dart';
export 'src/assistant/assistant_conversation.dart'
    show
        assistantImageMaxBytes,
        assistantQuestionMaxCharacters,
        assistantQuestionMaxImages;
export 'src/assistant/assistant_forwarding.dart'
    show assistantUsageCounted, maxQuestionsAtOnce, useLlmClient;
export 'src/assistant/assistant_grants.dart'
    show assistantFiguresMonths, forgetOldAssistantFigures;
export 'src/assistant/assistants_config.dart';
export 'src/auth/account.dart';
export 'src/auth/auth_config.dart';
export 'src/auth/code_mail.dart';
export 'src/auth/email.dart';
export 'src/auth/identified.dart';
export 'src/auth/scopes.dart';
export 'src/common/network.dart';
export 'src/common/short_code.dart';
export 'src/files/file_limits.dart'
    show FileLimits, Room, checkRoom, effectiveLimit, fileLimits, roomOf;
export 'src/files/file_pruning.dart'
    show filePruningGrace, pruneUnreferencedFiles;
export 'src/files/file_store.dart';
export 'src/files/stored_files.dart'
    show
        downloadFile,
        fileStoreOf,
        fileUsageOf,
        finishFileUpload,
        startFileUpload;
export 'src/generated/protocol.dart' hide Protocol;
export 'src/halkyone_base.dart';
export 'src/instance/data_location.dart';
export 'src/instance/instance_command.dart'
    show
        InstanceCommandRefused,
        QuietPodBuilder,
        approveByAddress,
        instanceUsage,
        nameOperatorByAddress,
        newSecrets,
        operatorLines,
        quietConfig,
        runInstanceCommand,
        takeBackOperatorByAddress,
        waitingLines;
export 'src/instance/privacy_page.dart' show addPrivacyPageRoute, privacyPage;
export 'src/instance/source_code.dart';
export 'src/instance/web_app_origin.dart';
export 'src/passkey/asset_links.dart';
export 'src/passkey/passkey_page.dart'
    show
        PasskeyPageStep,
        addPasskeyPageRoute,
        passkeyPage,
        passkeyPageHeaders,
        passkeyPageScriptPath;
export 'src/passkey/passkeys.dart'
    show maxPasskeys, passkeyCeremonyLifetime, passkeyMethod;
export 'src/password/account_resets.dart'
    show forgetLapsedResets, resetDelay, resetLapsesAfter;
export 'src/password/authenticators.dart'
    show
        forgetUnconfirmedAuthenticators,
        maxAuthenticators,
        unconfirmedAuthenticatorLifetime;
export 'src/password/key_proof.dart'
    show
        KeyProofPurpose,
        PasswordProofPurpose,
        authenticatorDigest,
        canonicalInstanceUrl,
        isAccountSignature,
        keyProofMessage,
        newPasswordDigest,
        newPhraseDigest,
        passkeyDigest,
        passkeyRemovalDigest,
        passwordIdentity,
        publicInstanceUrlOf;
export 'src/password/password_config.dart';
export 'src/password/passwords.dart'
    show
        isNewPassword,
        isPasswordSetup,
        newPasswordCosts,
        passwordGroup,
        passwordMethod,
        signInChallengeLifetime,
        signsInWithPassword,
        wrappedKeysLength;
export 'src/profile/handle_checks.dart';
export 'src/profile/link_verification.dart';
export 'src/profile/profile_page.dart' show addProfilePageRoute, profilePage;
export 'src/profile/profile_rules.dart'
    show
        accountDomain,
        avatarPath,
        avatarStorage,
        isHandle,
        maxAvatarBytes,
        operatorAccountDomain,
        profilePageUrl,
        reservedHandles;
export 'src/profile/profiles.dart';
export 'src/push/push_config.dart' show PushSchedule, PushSettings, usePush;
export 'src/push/push_sender.dart';
export 'src/push/pushes.dart'
    show forgetEndedSessionsPushAddresses, pushInterval, pushSpaceChanged;
export 'src/push/web_push_crypto.dart' show P256Keys, newVapidKeys, vapidKeysOf;
export 'src/register/account_register.dart';
export 'src/register/accounts_mode.dart';
export 'src/register/deletion_notices.dart'
    show MemberNotifier, deliverDeletionNotices;
export 'src/register/instance_routes.dart';
export 'src/register/member_pruning.dart';
export 'src/register/people.dart' show issueSession;
export 'src/register/sessions_ended.dart'
    show AccountSessionsEnded, deliverSessionNotices;
export 'src/shared_space/join_page.dart' show addJoinPageRoute, joinPage;
export 'src/shared_space/shared_spaces.dart'
    show forgetLapsedSpaceInvitations, membersOfSpaces, sharedSpacesOf;
export 'src/shared_space/space_grants.dart';
export 'src/srp/srp_group.dart';
export 'src/srp/srp_math.dart' show numberOf, padded;
export 'src/srp/srp_server.dart'
    show
        SrpAccepted,
        SrpChallenge,
        SrpRefusal,
        SrpRefused,
        SrpVerification,
        srpChallenge,
        srpVerify;
export 'src/totp/base32.dart';
export 'src/totp/recovery_codes.dart';
export 'src/totp/totp.dart';
