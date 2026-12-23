/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;

import 'package:halkyone_base_client/src/protocol/admission/waiting_state.dart'
    as _iafkdepn;
import 'package:halkyone_base_client/src/protocol/agent/agent_info.dart'
    as _i549yq9s;
import 'package:halkyone_base_client/src/protocol/agent/agent_made.dart'
    as _icu8wgom;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_answer.dart'
    as _i0t4i0ej;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_grantee.dart'
    as _i84pze9y;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_limits.dart'
    as _invbmpvi;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_month_figures.dart'
    as _ibl95v0u;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_question.dart'
    as _idj7ehkk;
import 'package:halkyone_base_client/src/protocol/assistant/assistants_offered.dart'
    as _iiy4oec4;
import 'package:halkyone_base_client/src/protocol/assistant/assistants_set_up.dart'
    as _it5fwqa3;
import 'package:halkyone_base_client/src/protocol/auth/email_code_purpose.dart'
    as _ifr2n0ol;
import 'package:halkyone_base_client/src/protocol/auth/sign_in_ways.dart'
    as _itdfjtvq;
import 'package:halkyone_base_client/src/protocol/files/file_usage.dart'
    as _ih4d6c9r;
import 'package:halkyone_base_client/src/protocol/instance/instance_basics.dart'
    as _iqrrlxi9;
import 'package:halkyone_base_client/src/protocol/operator/account_overview.dart'
    as _ichpfwve;
import 'package:halkyone_base_client/src/protocol/operator/operator_counts.dart'
    as _i4ceinqx;
import 'package:halkyone_base_client/src/protocol/passkey/passkey.dart'
    as _i8uub386;
import 'package:halkyone_base_client/src/protocol/passkey/passkey_options.dart'
    as _izf8m686;
import 'package:halkyone_base_client/src/protocol/passkey/passkey_signed_in.dart'
    as _i17udfgh;
import 'package:halkyone_base_client/src/protocol/password/authenticator.dart'
    as _i1n4ydoc;
import 'package:halkyone_base_client/src/protocol/password/authenticator_enrolment.dart'
    as _ilfahymz;
import 'package:halkyone_base_client/src/protocol/password/deletion_proof.dart'
    as _iwnk273l;
import 'package:halkyone_base_client/src/protocol/password/key_proof_challenge.dart'
    as _i4hiblyr;
import 'package:halkyone_base_client/src/protocol/password/new_password.dart'
    as _iaf3rycq;
import 'package:halkyone_base_client/src/protocol/password/owner_proof.dart'
    as _iko14yg1;
import 'package:halkyone_base_client/src/protocol/password/password_challenge.dart'
    as _isax8cd0;
import 'package:halkyone_base_client/src/protocol/password/password_setup.dart'
    as _ir7fvyoh;
import 'package:halkyone_base_client/src/protocol/password/password_signed_in.dart'
    as _innh0bku;
import 'package:halkyone_base_client/src/protocol/password/reset_pending.dart'
    as _ivjhpud2;
import 'package:halkyone_base_client/src/protocol/password/wrapped_keys.dart'
    as _ipnh8eb0;
import 'package:halkyone_base_client/src/protocol/profile/profile.dart'
    as _iu1ofgge;
import 'package:halkyone_base_client/src/protocol/profile/profile_refusal.dart'
    as _itn7q3lf;
import 'package:halkyone_base_client/src/protocol/push/change_notice.dart'
    as _icsje152;
import 'package:halkyone_base_client/src/protocol/push/push_registration.dart'
    as _i2itbvog;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_info.dart'
    as _iwuehksv;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_invitation_info.dart'
    as _iublmone;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_join_preview.dart'
    as _i6geq6av;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_key_need.dart'
    as _i8g6rhs5;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_member_info.dart'
    as _i3m85066;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_member_keys.dart'
    as _ipffm0fn;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_role.dart'
    as _ixub4lj0;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_sealed_key.dart'
    as _iw2jzwd9;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// The wait screen's calls (Halkyon's ADR 0021, D23 and D31), with
/// the pass a waiting account's device was handed in place of a session
/// (`AccountWaitingException`), and nothing else: no session opens them.
/// The instance's register keeps the passes (ADR 0016).
/// {@category Endpoint}
class EndpointWaiting extends _isc.EndpointRef {
  EndpointWaiting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.waiting';

  /// Where the account [pass] was handed out for stands: waiting, suspended,
  /// approved (the pass gone with this answer: the person signs in once
  /// more, as before), or unknown.
  _ida.Future<_iafkdepn.WaitingState> look({required String pass}) =>
      caller.callServerEndpoint<_iafkdepn.WaitingState>(
        'halkyone_base.waiting',
        'look',
        {'pass': pass},
      );

  /// Deletes the new account [pass] was handed out for, with all it has;
  /// whether it did: not a suspended one, whose deletion takes its owner's
  /// password and a code (ADR 0017), nor for a pass unknown.
  _ida.Future<bool> deleteAccount({required String pass}) =>
      caller.callServerEndpoint<bool>(
        'halkyone_base.waiting',
        'deleteAccount',
        {'pass': pass},
      );

  /// Forgets [pass], as its device no longer waits with it.
  _ida.Future<void> forget({required String pass}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.waiting',
        'forget',
        {'pass': pass},
      );

  /// The first step of the password's proof for the first authenticator
  /// ([confirmAuthenticator]): its salt and costs, and SRP's B. At most
  /// [changesBegunPerSession] an hour per pass. Refusals as
  /// `beginPasswordChange`'s, and [PasswordRefusal.tooManyAttempts].
  _ida.Future<_isax8cd0.PasswordChallenge> beginChange({
    required String pass,
  }) => caller.callServerEndpoint<_isax8cd0.PasswordChallenge>(
    'halkyone_base.waiting',
    'beginChange',
    {'pass': pass},
  );

  /// A new authenticator called [name] for the account [pass] waits with,
  /// as `authenticator.enrol` makes one. Refusals as `enrolAuthenticator`'s.
  _ida.Future<_ilfahymz.AuthenticatorEnrolment> enrolAuthenticator({
    required String pass,
    required String name,
    required String label,
  }) => caller.callServerEndpoint<_ilfahymz.AuthenticatorEnrolment>(
    'halkyone_base.waiting',
    'enrolAuthenticator',
    {
      'pass': pass,
      'name': name,
      'label': label,
    },
  );

  /// Confirms [authenticator] with a [code] from it and the password's
  /// [proof] (for a challenge [beginChange] gave): the account's recovery
  /// codes, shown once. A wrong password forgets [pass], whose device sent
  /// the one typed moments before: it signs in again. Refusals as
  /// `confirmAuthenticator`'s.
  _ida.Future<List<String>> confirmAuthenticator({
    required String pass,
    required _isc.UuidValue authenticator,
    required String code,
    required _iko14yg1.OwnerProof proof,
  }) => caller.callServerEndpoint<List<String>>(
    'halkyone_base.waiting',
    'confirmAuthenticator',
    {
      'pass': pass,
      'authenticator': authenticator,
      'code': code,
      'proof': proof,
    },
  );
}

/// An agent signing in with its token (Halkyon's ADR 0044, D43): the
/// register checks the token and stamps its use, and this server makes a
/// session lasting a day, as an agent.
/// {@category Endpoint}
class EndpointAgentSignIn extends _isc.EndpointRef {
  EndpointAgentSignIn(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.agentSignIn';

  /// A session for the agent [token] is of. Refused for a token that is
  /// none or lapsed (`AgentRefusal.notValid`), where the operator switched
  /// agents off (`agentsOff`), and past this network's sign-ins this hour
  /// (`tooManyAttempts`).
  _ida.Future<_iacc.AuthSuccess> signIn({required String token}) =>
      caller.callServerEndpoint<_iacc.AuthSuccess>(
        'halkyone_base.agentSignIn',
        'signIn',
        {'token': token},
      );
}

/// A person's agents (Halkyon's ADR 0044, D6, D12, D45), made and taken
/// back from their Profile, and an agent's own keys. Everything goes
/// through the register, which keeps agents.
/// {@category Endpoint}
class EndpointAgents extends _isc.EndpointRef {
  EndpointAgents(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.agents';

  /// Makes an agent called [name] with [handle], with you its owner; its
  /// token is in the answer alone (D45). Refused where the operator
  /// switched agents off (`AgentRefusal.agentsOff`), past 5 agents
  /// (`tooMany`), to an agent (`notForAgents`), and for a handle or name a
  /// profile couldn't have (`ProfileRefusedException`); counts as an
  /// answer about a handle.
  _ida.Future<_icu8wgom.AgentMade> create({
    required String name,
    required String handle,
  }) => caller.callServerEndpoint<_icu8wgom.AgentMade>(
    'halkyone_base.agents',
    'create',
    {
      'name': name,
      'handle': handle,
    },
  );

  /// Your agents, the first made first.
  _ida.Future<List<_i549yq9s.AgentInfo>> mine() =>
      caller.callServerEndpoint<List<_i549yq9s.AgentInfo>>(
        'halkyone_base.agents',
        'mine',
        {},
      );

  /// A new token for your agent [agent], in the answer alone: the one
  /// before ends, and the agent's sessions with it. Refused for an agent
  /// not yours (`noSuchAgent`).
  _ida.Future<_icu8wgom.AgentMade> newToken({required _isc.UuidValue agent}) =>
      caller.callServerEndpoint<_icu8wgom.AgentMade>(
        'halkyone_base.agents',
        'newToken',
        {'agent': agent},
      );

  /// Takes your agent [agent]'s token back: it signs in no more, and its
  /// sessions end. Refused for an agent not yours (`noSuchAgent`).
  _ida.Future<void> revoke({required _isc.UuidValue agent}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.agents',
        'revoke',
        {'agent': agent},
      );

  /// Deletes your agent [agent], as an account is deleted. Refused for an
  /// agent not yours (`noSuchAgent`).
  _ida.Future<void> delete({required _isc.UuidValue agent}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.agents',
        'delete',
        {'agent': agent},
      );

  /// Sets your public keys, as an agent, once (D6): what members seal
  /// shared keys to, pinning them on first sight. Refused for a person
  /// (`notForAgents`) and once set (`keysSet`).
  _ida.Future<void> setKeys({
    required _idt.ByteData encryption,
    required _idt.ByteData signing,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.agents',
    'setKeys',
    {
      'encryption': encryption,
      'signing': signing,
    },
  );
}

/// The operator's assistants as a person uses them (Halkyon's ADR
/// 0021, points 6 to 9): those granted to them, their agreement, their
/// questions with the answers streamed (D35), and their own figures.
/// Refusals are `AssistantRefusedException`s.
/// {@category Endpoint}
class EndpointAssistant extends _isc.EndpointRef {
  EndpointAssistant(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.assistant';

  /// The assistants granted to the caller that are set, with what goes
  /// where and their effort, the caller's budget and what is used of it,
  /// and whether they may add their own keys; none on a member (D43).
  _ida.Future<_iiy4oec4.AssistantsOffered> offered() =>
      caller.callServerEndpoint<_iiy4oec4.AssistantsOffered>(
        'halkyone_base.assistant',
        'offered',
        {},
      );

  /// The caller agrees to what goes where with [assistant], its provider as
  /// it is now (D40); refused without a grant of it
  /// (`AssistantRefusal.notGranted`).
  _ida.Future<void> agree({required String assistant}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.assistant',
        'agree',
        {'assistant': assistant},
      );

  /// Forwards [question] to its assistant and streams the answer: the text
  /// as the model writes it, then the whole turn with what was counted.
  /// Refused before anything goes without a grant, an agreement or room
  /// within the budget, for an effort not offered or a question that can't
  /// be sent, and with more than `maxQuestionsAtOnce` on their way; then for
  /// the provider's failure. Cancelled, the answer is still read to its end
  /// and counted.
  _ida.Stream<_i0t4i0ej.AssistantAnswer> ask({
    required _idj7ehkk.AssistantQuestion question,
  }) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_i0t4i0ej.AssistantAnswer>,
        _i0t4i0ej.AssistantAnswer
      >(
        'halkyone_base.assistant',
        'ask',
        {'question': question},
        {},
      );

  /// The caller's own figures, month by month, the latest first.
  _ida.Future<List<_ibl95v0u.AssistantMonthFigures>> figures() =>
      caller.callServerEndpoint<List<_ibl95v0u.AssistantMonthFigures>>(
        'halkyone_base.assistant',
        'figures',
        {},
      );
}

/// The operator's assistants as the operator grants them (Halkyon's
/// ADR 0021, points 6 and 8, D58): the assistants set, who has which with
/// their budget, and everyone's figures, never what was asked. The
/// operator's scope only the register's sessions carry. Refusals are
/// `OperatorRefusedException`s; nothing changes then.
/// {@category Endpoint}
class EndpointAssistantOperator extends _isc.EndpointRef {
  EndpointAssistantOperator(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.assistantOperator';

  /// The assistants set in `deploy/assistants.env`, without their keys, and
  /// how many people have any.
  _ida.Future<_it5fwqa3.AssistantsSetUp> setUp() =>
      caller.callServerEndpoint<_it5fwqa3.AssistantsSetUp>(
        'halkyone_base.assistantOperator',
        'setUp',
        {},
      );

  /// The people with an assistant granted whose handle starts with
  /// [startingWith], whatever its case, by handle, 50 from [offset] on,
  /// each with their assistants, budget and what they used.
  _ida.Future<List<_i84pze9y.AssistantGrantee>> grantees({
    required String startingWith,
    required int offset,
  }) => caller.callServerEndpoint<List<_i84pze9y.AssistantGrantee>>(
    'halkyone_base.assistantOperator',
    'grantees',
    {
      'startingWith': startingWith,
      'offset': offset,
    },
  );

  /// Those of [accounts] with an assistant or a budget, as [grantees] has
  /// them.
  _ida.Future<List<_i84pze9y.AssistantGrantee>> granteesOf({
    required List<_isc.UuidValue> accounts,
  }) => caller.callServerEndpoint<List<_i84pze9y.AssistantGrantee>>(
    'halkyone_base.assistantOperator',
    'granteesOf',
    {'accounts': accounts},
  );

  /// Grants each of [accounts] each of [assistants] they don't have yet,
  /// keeping the agreements of those they have, and sets each one's budget
  /// to [budget]. Refused for an assistant not set
  /// (`OperatorRefusal.assistantNotSet`), a limit below 0
  /// (`OperatorRefusal.invalidLimit`) and an account unknown
  /// (`OperatorRefusal.notFound`).
  _ida.Future<void> grant({
    required List<_isc.UuidValue> accounts,
    required List<String> assistants,
    required _invbmpvi.AssistantLimits budget,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.assistantOperator',
    'grant',
    {
      'accounts': accounts,
      'assistants': assistants,
      'budget': budget,
    },
  );

  /// Gives [account] exactly [assistants] and [budget], taking back the
  /// assistants left out; with none, the budget goes too. Refused as
  /// [grant] is.
  _ida.Future<void> change({
    required _isc.UuidValue account,
    required List<String> assistants,
    required _invbmpvi.AssistantLimits budget,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.assistantOperator',
    'change',
    {
      'account': account,
      'assistants': assistants,
      'budget': budget,
    },
  );

  /// Takes every assistant and the budget back from [account]; refused for
  /// one with neither (`OperatorRefusal.notFound`).
  _ida.Future<void> revoke({required _isc.UuidValue account}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.assistantOperator',
        'revoke',
        {'account': account},
      );

  /// Everyone's figures of the UTC month [month] is in, per person and
  /// assistant.
  _ida.Future<List<_ibl95v0u.AssistantMonthFigures>> figures({
    required DateTime month,
  }) => caller.callServerEndpoint<List<_ibl95v0u.AssistantMonthFigures>>(
    'halkyone_base.assistantOperator',
    'figures',
    {'month': month},
  );
}

/// The signed-in person's account.
/// {@category Endpoint}
class EndpointAccount extends _isc.EndpointRef {
  EndpointAccount(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.account';

  /// Deletes the caller with everything they have (see [deletePerson]). The
  /// app also calls it for an anonymous account left from before, as it
  /// starts (ADR 0020, D25). Their other devices learn at once that their sessions
  /// ended. An account deletes everywhere (ADR 0016): on a member, the
  /// register deletes it and tells every member, this one deleting its own
  /// data at once; an anonymous person is this service's alone. An account
  /// with a password deletes itself only with [proof] (the password's proof
  /// and a code, `requireOwnerToDelete`), which the register checks, its
  /// base URL the one the device addressed here.
  _ida.Future<void> delete({_iwnk273l.DeletionProof? proof}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.account',
        'delete',
        {'proof': proof},
      );

  /// How the caller signs in besides their sessions ([SignInWays]): with a
  /// password or an email address.
  _ida.Future<_itdfjtvq.SignInWays> signInWays() =>
      caller.callServerEndpoint<_itdfjtvq.SignInWays>(
        'halkyone_base.account',
        'signInWays',
        {},
      );

  /// How many accounts wait for an operator, for the badge on an operator's
  /// Settings (Halkyon's ADR 0021, D34); null where the caller isn't
  /// one. It reads the caller's own role from their own session, which every
  /// operator's call requires (`InstanceOperatorEndpoint`), so the app knows
  /// whether to show the operator's card.
  _ida.Future<int?> operating() => caller.callServerEndpoint<int?>(
    'halkyone_base.account',
    'operating',
    {},
  );
}

/// Codes by mail (ADR 0017): what proves an address for a password's setup,
/// a sign-up, a setup never finished and the resets. A code signs nobody in
/// by itself. Without a session, as signing up and getting back in have
/// none. The instance's register mails the codes and keeps the addresses'
/// hashes (ADR 0016), this server's own database when it holds the
/// register.
/// {@category Endpoint}
class EndpointEmailCode extends _isc.EndpointRef {
  EndpointEmailCode(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.emailCode';

  /// Mails a code for [purpose] to [address], worded in [language] (`en`,
  /// `de`), and returns the request it answers; only [purpose] takes it.
  /// Refusals as in [sendSignInCode].
  _ida.Future<_isc.UuidValue> sendCode({
    required String address,
    required String language,
    required _ifr2n0ol.EmailCodePurpose purpose,
  }) => caller.callServerEndpoint<_isc.UuidValue>(
    'halkyone_base.emailCode',
    'sendCode',
    {
      'address': address,
      'language': language,
      'purpose': purpose,
    },
  );
}

/// People's files (Halkyon's ADR 0043): uploaded into the caller's own
/// space by SHA-256, downloaded by the host's row naming them, the room
/// they take; see `stored_files.dart`. Only on a host that keeps files
/// (`HalkyonBase.files`).
/// {@category Endpoint}
class EndpointFiles extends _isc.EndpointRef {
  EndpointFiles(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.files';

  /// How to upload the caller's file with [sha256] of [byteSize] bytes,
  /// [encrypted] where sealed; null when the server has it already. Throws
  /// a [FileLimitExceededException] when it doesn't fit.
  _ida.Future<String?> startUpload(
    String sha256,
    int byteSize, {
    bool? encrypted,
  }) => caller.callServerEndpoint<String?>(
    'halkyone_base.files',
    'startUpload',
    {
      'sha256': sha256,
      'byteSize': byteSize,
      'encrypted': encrypted,
    },
  );

  /// Completes the upload of the caller's file with [sha256]; whether it is
  /// stored now.
  _ida.Future<bool> finishUpload(
    String sha256, {
    bool? encrypted,
  }) => caller.callServerEndpoint<bool>(
    'halkyone_base.files',
    'finishUpload',
    {
      'sha256': sha256,
      'encrypted': encrypted,
    },
  );

  /// How much room the caller's files take, and may take.
  _ida.Future<_ih4d6c9r.FileUsage> usage() =>
      caller.callServerEndpoint<_ih4d6c9r.FileUsage>(
        'halkyone_base.files',
        'usage',
        {},
      );

  /// The file of the host's row [rowId]. Throws a
  /// [StoredFileNotFoundException] when it can't be had.
  _ida.Future<_idt.ByteData> download(_isc.UuidValue rowId) =>
      caller.callServerEndpoint<_idt.ByteData>(
        'halkyone_base.files',
        'download',
        {'rowId': rowId},
      );
}

/// What every Halkyon instance tells its apps. Public: an app asks before
/// anyone is signed in.
/// {@category Endpoint}
class EndpointInstance extends _isc.EndpointRef {
  EndpointInstance(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.instance';

  /// This instance's basics: the app it serves, email sign-in only where
  /// the register can mail codes (this server, or on a member the register,
  /// ADR 0016), password sign-in where the register holds its keys and can
  /// mail (the only way into an account since ADR 0055; without them there
  /// is none), who may make an account
  /// (Halkyon's ADR 0021, the register's operator's word), whether
  /// people may add assistants of their own keys (none on a member, D43),
  /// where its source is, the oldest app build it works with, where it keeps
  /// people's data and its backups, and the largest file it keeps.
  _ida.Future<_iqrrlxi9.InstanceBasics> basics() =>
      caller.callServerEndpoint<_iqrrlxi9.InstanceBasics>(
        'halkyone_base.instance',
        'basics',
        {},
      );
}

/// What an instance's operators do in the app (Halkyon's ADR 0021,
/// D21, D22 and D34): the accounts that wait, approved or refused,
/// accounts found and suspended, and who else operates. The operator's
/// scope only the register's sessions carry, so a member refuses every
/// call. Refusals are `OperatorRefusedException`s.
/// {@category Endpoint}
class EndpointInstanceOperator extends _isc.EndpointRef {
  EndpointInstanceOperator(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.instanceOperator';

  /// How many wait, operate and have an account (D62).
  _ida.Future<_i4ceinqx.OperatorCounts> counts() =>
      caller.callServerEndpoint<_i4ceinqx.OperatorCounts>(
        'halkyone_base.instanceOperator',
        'counts',
        {},
      );

  /// The accounts that wait, new or suspended, the longest waiting first,
  /// 50 from [offset] on, each with its handle and matching code.
  _ida.Future<List<_ichpfwve.AccountOverview>> waiting({required int offset}) =>
      caller.callServerEndpoint<List<_ichpfwve.AccountOverview>>(
        'halkyone_base.instanceOperator',
        'waiting',
        {'offset': offset},
      );

  /// Approves [account], new or suspended; refused for one that doesn't
  /// wait (`OperatorRefusal.notFound`).
  _ida.Future<void> approve({required _isc.UuidValue account}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.instanceOperator',
        'approve',
        {'account': account},
      );

  /// Refuses [account], new and waiting, deleting it; refused for any other
  /// (`OperatorRefusal.notFound`).
  _ida.Future<void> refuse({required _isc.UuidValue account}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.instanceOperator',
        'refuse',
        {'account': account},
      );

  /// The accounts whose handle starts with [startingWith], whatever its
  /// case, by handle, 50 from [offset] on.
  _ida.Future<List<_ichpfwve.AccountOverview>> accounts({
    required String startingWith,
    required int offset,
  }) => caller.callServerEndpoint<List<_ichpfwve.AccountOverview>>(
    'halkyone_base.instanceOperator',
    'accounts',
    {
      'startingWith': startingWith,
      'offset': offset,
    },
  );

  /// Suspends [account]: its sessions end everywhere, and it waits until
  /// approved anew. Refused for an operator (`OperatorRefusal.isOperator`)
  /// and for one unknown or waiting already (`OperatorRefusal.notFound`).
  _ida.Future<void> suspend({required _isc.UuidValue account}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.instanceOperator',
        'suspend',
        {'account': account},
      );

  /// The instance's operators, by handle.
  _ida.Future<List<_ichpfwve.AccountOverview>> operators() =>
      caller.callServerEndpoint<List<_ichpfwve.AccountOverview>>(
        'halkyone_base.instanceOperator',
        'operators',
        {},
      );

  /// Names the account with [handle] an operator, approving it should it
  /// wait; refused for a handle nobody has (`OperatorRefusal.notFound`).
  _ida.Future<void> appoint({required String handle}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.instanceOperator',
        'appoint',
        {'handle': handle},
      );

  /// Takes the operator's role back from [account]; refused for one that
  /// isn't an operator (`OperatorRefusal.notFound`) and for the last
  /// (`OperatorRefusal.lastOperator`).
  _ida.Future<void> takeBack({required _isc.UuidValue account}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.instanceOperator',
        'takeBack',
        {'account': account},
      );
}

/// The signed-in person's passkeys (ADR 0077; ADR 0084, D15), which the
/// instance's register keeps (ADR 0016). Adding and removing one takes the
/// owner's proof, which counts for the session (`asOwnerProofTry`).
/// {@category Endpoint}
class EndpointPasskey extends _isc.EndpointRef {
  EndpointPasskey(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.passkey';

  /// Begins making a passkey on this instance, which the device addressed by
  /// [instanceUrl]. Refusals as `beginPasskey`'s.
  _ida.Future<_izf8m686.PasskeyOptions> begin({required String instanceUrl}) =>
      caller.callServerEndpoint<_izf8m686.PasskeyOptions>(
        'halkyone_base.passkey',
        'begin',
        {'instanceUrl': instanceUrl},
      );

  /// Keeps the passkey made in [ceremony], with the account's private keys
  /// sealed under it ([keys]), on the owner's [proof]. Refusals as
  /// `addPasskey`'s.
  _ida.Future<_i8uub386.Passkey> add({
    required _isc.UuidValue ceremony,
    required String response,
    required _ipnh8eb0.WrappedKeys keys,
    required _iko14yg1.OwnerProof proof,
  }) => caller.callServerEndpoint<_i8uub386.Passkey>(
    'halkyone_base.passkey',
    'add',
    {
      'ceremony': ceremony,
      'response': response,
      'keys': keys,
      'proof': proof,
    },
  );

  /// The caller's passkeys, the latest added first.
  _ida.Future<List<_i8uub386.Passkey>> list() =>
      caller.callServerEndpoint<List<_i8uub386.Passkey>>(
        'halkyone_base.passkey',
        'list',
        {},
      );

  /// Removes [passkey] on the owner's [proof]. Refusals as `removePasskey`'s.
  _ida.Future<void> remove({
    required _isc.UuidValue passkey,
    required _iko14yg1.OwnerProof proof,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.passkey',
    'remove',
    {
      'passkey': passkey,
      'proof': proof,
    },
  );
}

/// Signing in with a passkey (ADR 0077; ADR 0084, D15), beside the password
/// and a code. Called without a session, as `PasswordSignInEndpoint`; the
/// instance's register checks the answer (ADR 0016), the session is this
/// server's.
/// {@category Endpoint}
class EndpointPasskeySignIn extends _isc.EndpointRef {
  EndpointPasskeySignIn(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.passkeySignIn';

  /// Begins a sign-in on this instance, which the device addressed by
  /// [instanceUrl], with a passkey the person picks. Refusals as
  /// `beginPasskeySignIn`'s.
  _ida.Future<_izf8m686.PasskeyOptions> begin({required String instanceUrl}) =>
      caller.callServerEndpoint<_izf8m686.PasskeyOptions>(
        'halkyone_base.passkeySignIn',
        'begin',
        {'instanceUrl': instanceUrl},
      );

  /// Signs in with the passkey that answered [ceremony] with [response], the
  /// PRF's output taken out of it. Refusals as `completePasskeySignIn`'s, and
  /// `issueSession`'s.
  _ida.Future<_i17udfgh.PasskeySignedIn> complete({
    required _isc.UuidValue ceremony,
    required String response,
    required String instanceUrl,
  }) => caller.callServerEndpoint<_i17udfgh.PasskeySignedIn>(
    'halkyone_base.passkeySignIn',
    'complete',
    {
      'ceremony': ceremony,
      'response': response,
      'instanceUrl': instanceUrl,
    },
  );
}

/// Getting back into an account (ADR 0017): a lost authenticator, a lost
/// password with the recovery phrase, a lost password without it. Called
/// without a session, as the person can't sign in. The instance's register
/// checks every proof (ADR 0016); a session is this server's.
/// {@category Endpoint}
class EndpointAccountRecovery extends _isc.EndpointRef {
  EndpointAccountRecovery(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.accountRecovery';

  /// Asks for the reset of the authenticators of the account at [address]:
  /// the password's proof for [challenge] (`passwordSignIn.begin`), and a
  /// [code] mailed for [request] or the recovery phrase's [signature] for
  /// [keyChallenge] ([beginKeyProof]); codes by mail come from `emailCode.sendCode`. It takes effect 72 hours later
  /// unless the owner signs in with a code meanwhile; a mail in [language]
  /// says so. Refusals as `resetAuthenticator`'s.
  _ida.Future<_ivjhpud2.ResetPending> resetAuthenticator({
    required _isc.UuidValue challenge,
    required _idt.ByteData clientValue,
    required _idt.ByteData clientProof,
    required String address,
    required String language,
    _isc.UuidValue? request,
    String? code,
    _isc.UuidValue? keyChallenge,
    _idt.ByteData? signature,
    required String instanceUrl,
  }) => caller.callServerEndpoint<_ivjhpud2.ResetPending>(
    'halkyone_base.accountRecovery',
    'resetAuthenticator',
    {
      'challenge': challenge,
      'clientValue': clientValue,
      'clientProof': clientProof,
      'address': address,
      'language': language,
      'request': request,
      'code': code,
      'keyChallenge': keyChallenge,
      'signature': signature,
      'instanceUrl': instanceUrl,
    },
  );

  /// The first step of proving the recovery phrase for [address]: the
  /// account's keys wrapped under the phrase and a nonce to sign; alike for
  /// an address nobody has. Refusals as `beginKeyProof`'s.
  _ida.Future<_i4hiblyr.KeyProofChallenge> beginKeyProof({
    required String address,
  }) => caller.callServerEndpoint<_i4hiblyr.KeyProofChallenge>(
    'halkyone_base.accountRecovery',
    'beginKeyProof',
    {'address': address},
  );

  /// Sets a new [password] with the recovery phrase's [signature] for
  /// [challenge] and a [totpCode] or [recoveryCode]; the keys stay. Every
  /// session of the account ends, in every service of the instance, and
  /// this one signs in. [instanceUrl] is the base URL the device addressed
  /// this instance by, which the phrase's proof signs; [address] and [language],
  /// as the device typed them, serve only to tell the account's owner
  /// should codes come to wait. Refusals as `resetPasswordWithPhrase`'s.
  _ida.Future<_iacc.AuthSuccess> resetPassword({
    required _isc.UuidValue challenge,
    required _idt.ByteData signature,
    required _iaf3rycq.NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String instanceUrl,
    required String address,
    required String language,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'halkyone_base.accountRecovery',
    'resetPassword',
    {
      'challenge': challenge,
      'signature': signature,
      'password': password,
      'totpCode': totpCode,
      'recoveryCode': recoveryCode,
      'instanceUrl': instanceUrl,
      'address': address,
      'language': language,
    },
  );

  /// Asks for the reset of the whole account at [address], as a [code]
  /// mailed for [request] proves: new keys, 72 hours later unless the owner
  /// signs in with the password meanwhile; a mail in [language] says so.
  /// Refusals as `startAccountReset`'s.
  _ida.Future<_ivjhpud2.ResetPending> startAccountReset({
    required String address,
    required String language,
    required _isc.UuidValue request,
    required String code,
  }) => caller.callServerEndpoint<_ivjhpud2.ResetPending>(
    'halkyone_base.accountRecovery',
    'startAccountReset',
    {
      'address': address,
      'language': language,
      'request': request,
      'code': code,
    },
  );

  /// Carries out the reset of the whole account at [address] once due, as
  /// a new [code] mailed for [request] proves: [setup] replaces its
  /// password and keys, and an authenticator must be set up again. Every
  /// session of the account ends, in every service of the instance, and
  /// this one signs in. Refusals as `completeAccountReset`'s.
  _ida.Future<_iacc.AuthSuccess> completeAccountReset({
    required String address,
    required _isc.UuidValue request,
    required String code,
    required _ir7fvyoh.PasswordSetup setup,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'halkyone_base.accountRecovery',
    'completeAccountReset',
    {
      'address': address,
      'request': request,
      'code': code,
      'setup': setup,
    },
  );
}

/// The signed-in person's authenticators and recovery codes (ADR 0017),
/// which the instance's register keeps (ADR 0016). Once one is confirmed,
/// every change takes the owner's proof (`OwnerProof`: the password and a
/// code; the third reading), which counts for the session
/// (`asOwnerProofTry`): the tenth wrong in a row ends it
/// ([PasswordRefusal.sessionEnded]).
/// {@category Endpoint}
class EndpointAuthenticator extends _isc.EndpointRef {
  EndpointAuthenticator(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.authenticator';

  /// A new authenticator called [name], for the app to read from the
  /// returned URI (shown once), which names the account [label] (the
  /// address the device signs in with). Refusals as `enrolAuthenticator`'s.
  _ida.Future<_ilfahymz.AuthenticatorEnrolment> enrol({
    required String name,
    required String label,
  }) => caller.callServerEndpoint<_ilfahymz.AuthenticatorEnrolment>(
    'halkyone_base.authenticator',
    'enrol',
    {
      'name': name,
      'label': label,
    },
  );

  /// Confirms [authenticator] with a [code] from it and the owner's [proof]:
  /// the password and a code from a confirmed authenticator, or, for the
  /// account's first, the password alone; the first returns its recovery
  /// codes, shown once. Refusals as `confirmAuthenticator`'s.
  _ida.Future<List<String>> confirm({
    required _isc.UuidValue authenticator,
    required String code,
    _iko14yg1.OwnerProof? proof,
  }) => caller.callServerEndpoint<List<String>>(
    'halkyone_base.authenticator',
    'confirm',
    {
      'authenticator': authenticator,
      'code': code,
      'proof': proof,
    },
  );

  /// The caller's authenticators, the oldest first.
  _ida.Future<List<_i1n4ydoc.Authenticator>> list() =>
      caller.callServerEndpoint<List<_i1n4ydoc.Authenticator>>(
        'halkyone_base.authenticator',
        'list',
        {},
      );

  /// Removes [authenticator]: one never confirmed as it is, a confirmed one
  /// with the owner's [proof], while another stays. Refusals as
  /// `removeAuthenticator`'s.
  _ida.Future<void> remove({
    required _isc.UuidValue authenticator,
    _iko14yg1.OwnerProof? proof,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.authenticator',
    'remove',
    {
      'authenticator': authenticator,
      'proof': proof,
    },
  );

  /// New recovery codes in place of the old, with the owner's [proof]:
  /// shown once. Refusals as `newRecoveryCodes`'.
  _ida.Future<List<String>> newRecoveryCodes({
    required _iko14yg1.OwnerProof proof,
  }) => caller.callServerEndpoint<List<String>>(
    'halkyone_base.authenticator',
    'newRecoveryCodes',
    {'proof': proof},
  );
}

/// Giving the signed-in person a password (ADR 0017): the way someone who
/// signs in with a code by mail moves to a password.
/// The instance's register keeps it (ADR 0016).
/// {@category Endpoint}
class EndpointPassword extends _isc.EndpointRef {
  EndpointPassword(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.password';

  /// Gives the caller the password [setup] describes (all of it made on the
  /// device), with their own address, which [code] proves for [request]
  /// (mailed with `emailCode.sendCode` for
  /// `EmailCodePurpose.firstPassword`). [handle] where the caller has none
  /// (`account.signInWays` says `handle`; ADR 0020, D28), null otherwise,
  /// counted as `profile.checkHandle` counts it. Refusals as
  /// `setPassword`'s. It signs in once an authenticator is confirmed
  /// (`authenticator.confirm`).
  _ida.Future<void> set({
    required _ir7fvyoh.PasswordSetup setup,
    _isc.UuidValue? request,
    String? code,
    String? handle,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.password',
    'set',
    {
      'setup': setup,
      'request': request,
      'code': code,
      'handle': handle,
    },
  );

  /// The first step of the caller proving their password (`OwnerProof`) to
  /// change how their account is secured: its salt and costs, and SRP's B.
  /// At most [changesBegunPerSession] an hour per session, which holds back
  /// no other session, the owner's among them (the third reading's third
  /// finding); the proofs that fail count against the session too
  /// (`asOwnerProofTry`). Refusals as `beginPasswordChange`'s, and
  /// [PasswordRefusal.tooManyAttempts].
  _ida.Future<_isax8cd0.PasswordChallenge> beginChange() =>
      caller.callServerEndpoint<_isax8cd0.PasswordChallenge>(
        'halkyone_base.password',
        'beginChange',
        {},
      );

  /// Changes the caller's password to [password] (the same keys, wrapped
  /// under the new password's key on the device), with the owner's [proof]
  /// (the old password's proof for a challenge [beginChange] gave, and a
  /// TOTP or recovery code). Every other session of theirs ends, in every
  /// service of the instance; this one stays. The proof counts for this
  /// session (`asOwnerProofTry`). Refusals as `changePassword`'s.
  _ida.Future<void> change({
    required _iko14yg1.OwnerProof proof,
    required _iaf3rycq.NewPassword password,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.password',
    'change',
    {
      'proof': proof,
      'password': password,
    },
  );

  /// Calls off every reset of the caller's account waiting, with the
  /// owner's [proof] (ADR 0017, the full reading's H1: a signed-in device
  /// shows the resets, `SignInWays`), even while the account's codes wait;
  /// counted against this session as every owner's proof is. Refusals as
  /// `callOffResets`' ([PasswordRefusedException]).
  _ida.Future<void> callOffResets({required _iko14yg1.OwnerProof proof}) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.password',
        'callOffResets',
        {'proof': proof},
      );

  /// A new recovery phrase: [recoveryKeys], the caller's keys wrapped under
  /// it on the device, replace the old wrapping, and [recoveryProofKey], the
  /// public half of its proof key, the old one, with the owner's [proof], as
  /// [change] takes. Refusals as `setRecoveryKeys`'.
  _ida.Future<void> setRecoveryKeys({
    required _iko14yg1.OwnerProof proof,
    required _ipnh8eb0.WrappedKeys recoveryKeys,
    required _idt.ByteData recoveryProofKey,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.password',
    'setRecoveryKeys',
    {
      'proof': proof,
      'recoveryKeys': recoveryKeys,
      'recoveryProofKey': recoveryProofKey,
    },
  );

  /// Dismisses the caller's warning that a session of theirs was ended for
  /// ten wrong proofs in a row (`account.signInWays`'
  /// `sessionEndedForProofsAt`). Their session alone does: it hides a
  /// warning and changes nothing about how the account is secured.
  _ida.Future<void> dismissSessionEndedWarning() =>
      caller.callServerEndpoint<void>(
        'halkyone_base.password',
        'dismissSessionEndedWarning',
        {},
      );
}

/// Signing in with an address, a password and a code from an authenticator
/// (ADR 0017), in SRP-6a's two steps. Called without a session: Serverpod
/// issues no session for another person inside a signed-in call. The
/// instance's register checks both steps (ADR 0016); the session is this
/// server's.
/// {@category Endpoint}
class EndpointPasswordSignIn extends _isc.EndpointRef {
  EndpointPasswordSignIn(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.passwordSignIn';

  /// The first step for [address]: its salt and costs, which the device
  /// derives the password's keys with, and SRP's B; alike for an address
  /// nobody has. Refusals as `beginPasswordSignIn`'s.
  _ida.Future<_isax8cd0.PasswordChallenge> begin({required String address}) =>
      caller.callServerEndpoint<_isax8cd0.PasswordChallenge>(
        'halkyone_base.passwordSignIn',
        'begin',
        {'address': address},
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
  _ida.Future<_innh0bku.PasswordSignedIn> complete({
    required _isc.UuidValue challenge,
    required _idt.ByteData clientValue,
    required _idt.ByteData clientProof,
    String? totpCode,
    String? recoveryCode,
    _isc.UuidValue? request,
    String? code,
    required String instanceUrl,
    required String address,
    required String language,
  }) => caller.callServerEndpoint<_innh0bku.PasswordSignedIn>(
    'halkyone_base.passwordSignIn',
    'complete',
    {
      'challenge': challenge,
      'clientValue': clientValue,
      'clientProof': clientProof,
      'totpCode': totpCode,
      'recoveryCode': recoveryCode,
      'request': request,
      'code': code,
      'instanceUrl': instanceUrl,
      'address': address,
      'language': language,
    },
  );

  /// Whether someone signing up with the code mailed for [request]
  /// (`emailCode.sendCode`, for `EmailCodePurpose.signUp`) could take
  /// [handle], while the code is on its way (ADR 0020, D29): null where they
  /// could, else why not, as saving a profile would say. For the app to say
  /// so while it is typed; [signUp] checks again. At most 30 for a request
  /// and 60 from a network in an hour, with every other answer about a
  /// handle (`ProfileRefusal.tooManyHandleChecks`, thrown): each tells which
  /// handles exist. Refused (`EmailSignInRefusal.codeExpired`) where no such
  /// code waits, and as `checkSignUpHandle` refuses.
  _ida.Future<_itn7q3lf.ProfileRefusal?> checkHandle({
    required _isc.UuidValue request,
    required String handle,
  }) => caller.callServerEndpoint<_itn7q3lf.ProfileRefusal?>(
    'halkyone_base.passwordSignIn',
    'checkHandle',
    {
      'request': request,
      'handle': handle,
    },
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
  _ida.Future<_iacc.AuthSuccess> signUp({
    required _isc.UuidValue request,
    required String code,
    required _ir7fvyoh.PasswordSetup setup,
    required String handle,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'halkyone_base.passwordSignIn',
    'signUp',
    {
      'request': request,
      'code': code,
      'setup': setup,
      'handle': handle,
    },
  );
}

/// Your public profile (Halkyon's ADR 0005, rule 2; ADR 0016): the
/// handle others find you by, your display name, bio and links, the same in
/// every service of the instance. Only for people with an identity: a profile
/// is for others to see.
///
/// The person always comes from the session, never from the client: a
/// profile is only ever the caller's own.
/// {@category Endpoint}
class EndpointProfile extends _isc.EndpointRef {
  EndpointProfile(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.profile';

  /// Your public profile; null while you have none.
  _ida.Future<_iu1ofgge.Profile?> mine() =>
      caller.callServerEndpoint<_iu1ofgge.Profile?>(
        'halkyone_base.profile',
        'mine',
        {},
      );

  /// Saves your public profile, making it if you have none. Throws
  /// [ProfileRefusedException] when it can't be saved (see
  /// [ProfileRefusal]): a handle someone else has, whatever its case, or a
  /// new handle once yours is fixed. A new handle counts as [checkHandle]
  /// counts it.
  _ida.Future<_iu1ofgge.Profile> save(
    String handle,
    String displayName,
    String bio,
    List<String> links,
  ) => caller.callServerEndpoint<_iu1ofgge.Profile>(
    'halkyone_base.profile',
    'save',
    {
      'handle': handle,
      'displayName': displayName,
      'bio': bio,
      'links': links,
    },
  );

  /// Checks which of your links' pages link back to your profile's page
  /// with `rel="me"` (Halkyon's ADR 0011), and keeps the answer: the
  /// app asks after a link is saved, and on Check again. At most 10 times an
  /// hour, as each check fetches every page linked
  /// ([ProfileRefusal.tooManyLinkChecks]). Throws [ProfileNotFoundException]
  /// while you have no profile.
  _ida.Future<_iu1ofgge.Profile> checkLinks() =>
      caller.callServerEndpoint<_iu1ofgge.Profile>(
        'halkyone_base.profile',
        'checkLinks',
        {},
      );

  /// Why [handle] couldn't be yours, as saving it would refuse it: not a
  /// handle, reserved for the instance, someone else's whatever its case,
  /// or a new one once yours is fixed; null when it can, as your own can. For
  /// the app to say so while it is typed; saving checks again. Handles stay
  /// hidden until their people go public (Halkyon's ADR 0020, D5), so
  /// this tells that an account exists: at most 30 an hour for you and 60
  /// from your network, with every other answer about a new handle (saving
  /// one, signing up with one), refused beyond
  /// ([ProfileRefusal.tooManyHandleChecks], thrown); your own handle and
  /// what is no handle aren't counted.
  _ida.Future<_itn7q3lf.ProfileRefusal?> checkHandle(String handle) =>
      caller.callServerEndpoint<_itn7q3lf.ProfileRefusal?>(
        'halkyone_base.profile',
        'checkHandle',
        {'handle': handle},
      );

  /// Shows [png] as your avatar, in place of any before: a PNG of at most
  /// 1 MB, which the app draws from the picture chosen. Throws
  /// [ProfileRefusedException] for anything else, and
  /// [ProfileNotFoundException] while you have no profile.
  _ida.Future<_iu1ofgge.Profile> setAvatar(_idt.ByteData png) =>
      caller.callServerEndpoint<_iu1ofgge.Profile>(
        'halkyone_base.profile',
        'setAvatar',
        {'png': png},
      );

  /// Shows no avatar any more. Throws [ProfileNotFoundException] while you
  /// have no profile.
  _ida.Future<_iu1ofgge.Profile> removeAvatar() =>
      caller.callServerEndpoint<_iu1ofgge.Profile>(
        'halkyone_base.profile',
        'removeAvatar',
        {},
      );

  /// Removes what your public profile shows (display name, bio, links,
  /// avatar), making it private again: the handle stays yours (Halkyon
  /// Halkyon's ADR 0020, D27). Returns it; null when you have none. Throws
  /// [ProfileRefusedException] once your handle is fixed: others refer to
  /// it.
  _ida.Future<_iu1ofgge.Profile?> remove() =>
      caller.callServerEndpoint<_iu1ofgge.Profile?>(
        'halkyone_base.profile',
        'remove',
        {},
      );
}

/// The public profiles of others, found by their handles. Any signed-in
/// person may read them: they are public.
/// {@category Endpoint}
class EndpointProfiles extends _isc.EndpointRef {
  EndpointProfiles(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.profiles';

  /// The public profile with [handle], whatever its case. Throws
  /// [ProfileNotFoundException] when there is none, and as well while its
  /// person hasn't gone public (Halkyon's ADR 0020, D5): published
  /// nothing and left the rest of the profile empty (display name, bio,
  /// links, avatar).
  _ida.Future<_iu1ofgge.Profile> byHandle(String handle) =>
      caller.callServerEndpoint<_iu1ofgge.Profile>(
        'halkyone_base.profiles',
        'byHandle',
        {'handle': handle},
      );
}

/// Where a signed-in device is woken to sync (Halkyon's ADR 0054): the
/// instance's VAPID key, which a device hands its distributor, and the
/// address the distributor gave it, kept for the device's own session. A
/// device names no session but its own: the session comes from the call.
/// {@category Endpoint}
class EndpointPush extends _isc.EndpointRef {
  EndpointPush(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.push';

  /// The instance's VAPID public key (an uncompressed P-256 point,
  /// base64url without padding), which a device registers with at its
  /// distributor; null where the instance pushes to nobody.
  _ida.Future<String?> vapidKey() => caller.callServerEndpoint<String?>(
    'halkyone_base.push',
    'vapidKey',
    {},
  );

  /// Keeps [registration] as where the caller's device is pushed to, in
  /// place of any it had. Refused ([PushAddressRefusedException]), keeping
  /// nothing, where the instance pushes to nobody, a session isn't a
  /// server-side one, the address is one the server may not push to (D10)
  /// or the keys aren't a device's.
  _ida.Future<void> register(_i2itbvog.PushRegistration registration) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.push',
        'register',
        {'registration': registration},
      );

  /// Tells the caller's running app each time something changed in a space
  /// it syncs (Halkyon's ADR 0054, D12): as it connects, so that it catches
  /// up, then whenever the server would push to its device, but for what
  /// the device wrote itself; each change, unfolded, whether or not the
  /// instance pushes. It lasts until the app closes it.
  _ida.Stream<_icsje152.ChangeNotice> changes() =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_icsje152.ChangeNotice>,
        _icsje152.ChangeNotice
      >(
        'halkyone_base.push',
        'changes',
        {},
        {},
      );

  /// Forgets where the caller's device is pushed to: it signs out, or its
  /// person switched pushes off there; nothing where it had no address.
  _ida.Future<void> forget() => caller.callServerEndpoint<void>(
    'halkyone_base.push',
    'forget',
    {},
  );
}

/// Spaces you share with others (ADR 0044): making one, its members and
/// their roles, inviting by handle, by mail (D37, D38) and by its link
/// (D39), handing it on, leaving and deleting it, and what is new (D40).
/// Only for people with an identity. The person always comes from the
/// session: a space you aren't a member of can't be told from one that
/// doesn't exist ([SharedSpaceNotFoundException]), and members are named
/// by their membership, never by their account's ID.
/// {@category Endpoint}
class EndpointSharedSpace extends _isc.EndpointRef {
  EndpointSharedSpace(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.sharedSpace';

  /// Makes a shared space holding [kind] (the app's word, `studyset`), with
  /// you its Owner.
  _ida.Future<_iwuehksv.SharedSpaceInfo> create(String kind) =>
      caller.callServerEndpoint<_iwuehksv.SharedSpaceInfo>(
        'halkyone_base.sharedSpace',
        'create',
        {'kind': kind},
      );

  /// The shared spaces you are a member of, with your role in each.
  _ida.Future<List<_iwuehksv.SharedSpaceInfo>> mine() =>
      caller.callServerEndpoint<List<_iwuehksv.SharedSpaceInfo>>(
        'halkyone_base.sharedSpace',
        'mine',
        {},
      );

  /// Marks [space] as seen by you (D40): the Inbox no longer lists it, nor
  /// the library marks it New. Nothing for a space you aren't in.
  _ida.Future<void> markSeen(_isc.UuidValue space) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.sharedSpace',
        'markSeen',
        {'space': space},
      );

  /// The members of [space] and those invited, the Owner first, then as
  /// they joined.
  _ida.Future<List<_i3m85066.SharedSpaceMemberInfo>> members(
    _isc.UuidValue space,
  ) => caller.callServerEndpoint<List<_i3m85066.SharedSpaceMemberInfo>>(
    'halkyone_base.sharedSpace',
    'members',
    {'space': space},
  );

  /// Invites the person with [handle] (whatever its case) to [space] as
  /// [role]: the invitation waits for them to join or decline (ADR 0049,
  /// D1, D2), or for its owner where it is an agent; an agent its own owner
  /// invites joins at once (D4), as a Viewer or an Editor (Halkyon's ADR 0044,
  /// D10). The Owner's, or any member's where the
  /// space lets members invite. Counts as an answer about a handle
  /// (`countHandleCheck`), as it tells whether one exists.
  _ida.Future<_i3m85066.SharedSpaceMemberInfo> invite(
    _isc.UuidValue space,
    String handle,
    _ixub4lj0.SharedSpaceRole role,
  ) => caller.callServerEndpoint<_i3m85066.SharedSpaceMemberInfo>(
    'halkyone_base.sharedSpace',
    'invite',
    {
      'space': space,
      'handle': handle,
      'role': role,
    },
  );

  /// The invitations by handle waiting for you, or for an agent of yours
  /// (ADR 0049, D1, D4), the latest first; none for an agent, whose owner
  /// answers.
  _ida.Future<List<_iublmone.SharedSpaceInvitationInfo>> invitations() =>
      caller.callServerEndpoint<List<_iublmone.SharedSpaceInvitationInfo>>(
        'halkyone_base.sharedSpace',
        'invitations',
        {},
      );

  /// Joins the space [invitation] invites you, or your agent, to, as it
  /// says (ADR 0049, D1, D4): a member from now on, the space new to you
  /// (ADR 0044, D40). An invitation that isn't yours to answer is one
  /// that doesn't exist (D8).
  _ida.Future<_iwuehksv.SharedSpaceInfo> join(_isc.UuidValue invitation) =>
      caller.callServerEndpoint<_iwuehksv.SharedSpaceInfo>(
        'halkyone_base.sharedSpace',
        'join',
        {'invitation': invitation},
      );

  /// Declines [invitation] for you, or your agent (ADR 0049, D3): it goes,
  /// and nothing records it. One that isn't yours to answer is one that
  /// doesn't exist (D8).
  _ida.Future<void> decline(_isc.UuidValue invitation) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.sharedSpace',
        'decline',
        {'invitation': invitation},
      );

  /// Mails an invitation to [space] as [role] to [address], worded in
  /// [language] (D37, D38): whoever opens its link and proves the address
  /// with a mailed code joins, within 14 days. Who may invite by handle may
  /// invite so, naming themselves by their handle in the mail
  /// ([SharedSpaceRefusal.handleNeeded] without one). The instance keeps
  /// only the address's keyed hash: the space's members see "invited by
  /// email", and inviting the address again mails a new link, the old one
  /// ending. A mail's refusals are `EmailSignInRefusedException`'s, as a
  /// code's: no address, too many mails, a mail that couldn't be sent.
  _ida.Future<_i3m85066.SharedSpaceMemberInfo> inviteByEmail(
    _isc.UuidValue space,
    String address,
    _ixub4lj0.SharedSpaceRole role,
    String language,
  ) => caller.callServerEndpoint<_i3m85066.SharedSpaceMemberInfo>(
    'halkyone_base.sharedSpace',
    'inviteByEmail',
    {
      'space': space,
      'address': address,
      'role': role,
      'language': language,
    },
  );

  /// What the link of [token] invites to (D39): a mailed invitation still
  /// holding, or a space's own link while it is on; whether you are in it
  /// already. [SharedSpaceNotFoundException] (`invitation`) for neither,
  /// alike for a token that never was, has lapsed or was switched off.
  _ida.Future<_i6geq6av.SharedSpaceJoinPreview> preview(String token) =>
      caller.callServerEndpoint<_i6geq6av.SharedSpaceJoinPreview>(
        'halkyone_base.sharedSpace',
        'preview',
        {'token': token},
      );

  /// Joins the space the invitation mailed with [token] is to, as its role,
  /// once [code], mailed for [request] (`emailCode.sendCode`, for
  /// `EmailCodePurpose.joinSpace`), proves the address it was mailed to
  /// (D37); the invitation goes. Refused for a code proving another address
  /// ([SharedSpaceRefusal.otherAddress]), and as `proveAddressCode` for a
  /// wrong code; [SharedSpaceNotFoundException] (`invitation`) as [preview].
  /// You keep your role where you are a member already.
  _ida.Future<_iwuehksv.SharedSpaceInfo> acceptEmailInvitation(
    String token,
    _isc.UuidValue request,
    String code,
  ) => caller.callServerEndpoint<_iwuehksv.SharedSpaceInfo>(
    'halkyone_base.sharedSpace',
    'acceptEmailInvitation',
    {
      'token': token,
      'request': request,
      'code': code,
    },
  );

  /// The link of [space] while someone may join by it (D39); null while
  /// not. Whoever may invite reads it.
  _ida.Future<String?> joinLink(_isc.UuidValue space) =>
      caller.callServerEndpoint<String?>(
        'halkyone_base.sharedSpace',
        'joinLink',
        {'space': space},
      );

  /// Switches [space]'s link on, with a new token, or off, ending it for
  /// good (D5, D39); the Owner's. Returns the link while on.
  _ida.Future<String?> setJoinLink(
    _isc.UuidValue space,
    bool on,
  ) => caller.callServerEndpoint<String?>(
    'halkyone_base.sharedSpace',
    'setJoinLink',
    {
      'space': space,
      'on': on,
    },
  );

  /// Joins the space whose link [token] is, as a Viewer (D5, D39); you keep
  /// your role where you are a member already.
  /// [SharedSpaceNotFoundException] (`invitation`) for no such link, or one
  /// switched off.
  _ida.Future<_iwuehksv.SharedSpaceInfo> joinByLink(String token) =>
      caller.callServerEndpoint<_iwuehksv.SharedSpaceInfo>(
        'halkyone_base.sharedSpace',
        'joinByLink',
        {'token': token},
      );

  /// Gives the member [member] of [space] the role [role]; the Owner's.
  /// The Owner's own role passes only by handing on ([handOn]).
  _ida.Future<void> setRole(
    _isc.UuidValue space,
    _isc.UuidValue member,
    _ixub4lj0.SharedSpaceRole role,
  ) => caller.callServerEndpoint<void>(
    'halkyone_base.sharedSpace',
    'setRole',
    {
      'space': space,
      'member': member,
      'role': role,
    },
  );

  /// Removes the member or invitation [member] from [space]; the Owner's.
  _ida.Future<void> remove(
    _isc.UuidValue space,
    _isc.UuidValue member,
  ) => caller.callServerEndpoint<void>(
    'halkyone_base.sharedSpace',
    'remove',
    {
      'space': space,
      'member': member,
    },
  );

  /// Makes the member [member] the Owner of [space], and you, its Owner, an
  /// Editor.
  _ida.Future<void> handOn(
    _isc.UuidValue space,
    _isc.UuidValue member,
  ) => caller.callServerEndpoint<void>(
    'halkyone_base.sharedSpace',
    'handOn',
    {
      'space': space,
      'member': member,
    },
  );

  /// Leaves [space]. Its Owner names the member who takes it on
  /// ([nextOwner]) and leaves only then (ADR 0044, D11); its only member
  /// deletes it instead ([delete]).
  _ida.Future<void> leave(
    _isc.UuidValue space, {
    _isc.UuidValue? nextOwner,
  }) => caller.callServerEndpoint<void>(
    'halkyone_base.sharedSpace',
    'leave',
    {
      'space': space,
      'nextOwner': nextOwner,
    },
  );

  /// Deletes [space] with everything in it; its Owner's.
  _ida.Future<void> delete(_isc.UuidValue space) =>
      caller.callServerEndpoint<void>(
        'halkyone_base.sharedSpace',
        'delete',
        {'space': space},
      );
}

/// The data keys of a space you share, each sealed on a device to one
/// member (ADR 0044, D3): the members' public keys to seal to and pin
/// (D18), the keys a member still lacks, sealing them, and your own. The
/// instance keeps what devices sealed and never opens it. Only for people
/// with an identity; a space you aren't a member of can't be told from one
/// that doesn't exist ([SharedSpaceNotFoundException]).
/// {@category Endpoint}
class EndpointSharedSpaceKeys extends _isc.EndpointRef {
  EndpointSharedSpaceKeys(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'halkyone_base.sharedSpaceKeys';

  /// The public keys of [space]'s members who have keys, you among them,
  /// as the register keeps them.
  _ida.Future<List<_ipffm0fn.SharedSpaceMemberKeys>> memberKeys(
    _isc.UuidValue space,
  ) => caller.callServerEndpoint<List<_ipffm0fn.SharedSpaceMemberKeys>>(
    'halkyone_base.sharedSpaceKeys',
    'memberKeys',
    {'space': space},
  );

  /// The keys of [space] you hold that members who have keys lack, for
  /// your device to seal to them; none while you may not seal ([seal]).
  _ida.Future<List<_i8g6rhs5.SharedSpaceKeyNeed>> keysNeeded(
    _isc.UuidValue space,
  ) => caller.callServerEndpoint<List<_i8g6rhs5.SharedSpaceKeyNeed>>(
    'halkyone_base.sharedSpaceKeys',
    'keysNeeded',
    {'space': space},
  );

  /// Keeps [keys], each sealed on your device to the member it names, as
  /// sealed by you; one a member has already stays as it was, as does the
  /// first of two the call names alike. Refused for a
  /// Viewer: only those who write, the Owner and Editors, seal keys, so a
  /// reader can't hand a newcomer a key of their own making.
  /// A key the space never had ends its being due a new one ([rollDue]).
  _ida.Future<void> seal(
    _isc.UuidValue space,
    List<_iw2jzwd9.SharedSpaceSealedKey> keys,
  ) => caller.callServerEndpoint<void>(
    'halkyone_base.sharedSpaceKeys',
    'seal',
    {
      'space': space,
      'keys': keys,
    },
  );

  /// Whether [space] is due a new key, as a member went since its latest
  /// was made (ADR 0044, D22, D33): for your device to make one and seal
  /// it to the members. Never for a Viewer, who seals none ([seal]).
  _ida.Future<bool> rollDue(_isc.UuidValue space) =>
      caller.callServerEndpoint<bool>(
        'halkyone_base.sharedSpaceKeys',
        'rollDue',
        {'space': space},
      );

  /// The keys of [space] sealed to you, each naming who sealed it.
  _ida.Future<List<_iw2jzwd9.SharedSpaceSealedKey>> mine(
    _isc.UuidValue space,
  ) => caller.callServerEndpoint<List<_iw2jzwd9.SharedSpaceSealedKey>>(
    'halkyone_base.sharedSpaceKeys',
    'mine',
    {'space': space},
  );
}

class Caller extends _isc.ModuleEndpointCaller {
  Caller(_isc.ServerpodClientShared client) : super(client);

  late final EndpointWaiting waiting = EndpointWaiting(this);

  late final EndpointAgentSignIn agentSignIn = EndpointAgentSignIn(this);

  late final EndpointAgents agents = EndpointAgents(this);

  late final EndpointAssistant assistant = EndpointAssistant(this);

  late final EndpointAssistantOperator assistantOperator =
      EndpointAssistantOperator(this);

  late final EndpointAccount account = EndpointAccount(this);

  late final EndpointEmailCode emailCode = EndpointEmailCode(this);

  late final EndpointFiles files = EndpointFiles(this);

  late final EndpointInstance instance = EndpointInstance(this);

  late final EndpointInstanceOperator instanceOperator =
      EndpointInstanceOperator(this);

  late final EndpointPasskey passkey = EndpointPasskey(this);

  late final EndpointPasskeySignIn passkeySignIn = EndpointPasskeySignIn(this);

  late final EndpointAccountRecovery accountRecovery = EndpointAccountRecovery(
    this,
  );

  late final EndpointAuthenticator authenticator = EndpointAuthenticator(this);

  late final EndpointPassword password = EndpointPassword(this);

  late final EndpointPasswordSignIn passwordSignIn = EndpointPasswordSignIn(
    this,
  );

  late final EndpointProfile profile = EndpointProfile(this);

  late final EndpointProfiles profiles = EndpointProfiles(this);

  late final EndpointPush push = EndpointPush(this);

  late final EndpointSharedSpace sharedSpace = EndpointSharedSpace(this);

  late final EndpointSharedSpaceKeys sharedSpaceKeys = EndpointSharedSpaceKeys(
    this,
  );

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'halkyone_base.waiting': waiting,
    'halkyone_base.agentSignIn': agentSignIn,
    'halkyone_base.agents': agents,
    'halkyone_base.assistant': assistant,
    'halkyone_base.assistantOperator': assistantOperator,
    'halkyone_base.account': account,
    'halkyone_base.emailCode': emailCode,
    'halkyone_base.files': files,
    'halkyone_base.instance': instance,
    'halkyone_base.instanceOperator': instanceOperator,
    'halkyone_base.passkey': passkey,
    'halkyone_base.passkeySignIn': passkeySignIn,
    'halkyone_base.accountRecovery': accountRecovery,
    'halkyone_base.authenticator': authenticator,
    'halkyone_base.password': password,
    'halkyone_base.passwordSignIn': passwordSignIn,
    'halkyone_base.profile': profile,
    'halkyone_base.profiles': profiles,
    'halkyone_base.push': push,
    'halkyone_base.sharedSpace': sharedSpace,
    'halkyone_base.sharedSpaceKeys': sharedSpaceKeys,
  };
}
