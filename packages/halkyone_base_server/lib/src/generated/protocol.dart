/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:halkyone_base_server/src/generated/agent/agent_info.dart'
    as _irnk0niw;
import 'package:halkyone_base_server/src/generated/assistant/assistant_grantee.dart'
    as _ibsm95rd;
import 'package:halkyone_base_server/src/generated/assistant/assistant_month_figures.dart'
    as _ihorj6hj;
import 'package:halkyone_base_server/src/generated/operator/account_overview.dart'
    as _i1xxhj1r;
import 'package:halkyone_base_server/src/generated/passkey/passkey.dart'
    as _iuskwkai;
import 'package:halkyone_base_server/src/generated/password/authenticator.dart'
    as _i442b39o;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_info.dart'
    as _ix09s39x;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_invitation_info.dart'
    as _io0yhj43;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_key_need.dart'
    as _i0x8k217;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_member_info.dart'
    as _iemc7ngl;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_member_keys.dart'
    as _i0hdtbvc;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_sealed_key.dart'
    as _ijzjhdz2;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;

import 'admission/account_waiting_exception.dart' as _ija8zqhs;
import 'admission/sign_up_mode.dart' as _iws42x5t;
import 'admission/sign_up_refusal.dart' as _i3fmyy9u;
import 'admission/sign_up_refused_exception.dart' as _ihsvd1xl;
import 'admission/waiting_account.dart' as _ixdg8s66;
import 'admission/waiting_pass.dart' as _ixo5pwsy;
import 'admission/waiting_state.dart' as _ia0s7l9v;
import 'agent/agent_account.dart' as _i2mgufl3;
import 'agent/agent_info.dart' as _it87j9ex;
import 'agent/agent_made.dart' as _i4fdujfq;
import 'agent/agent_refusal.dart' as _i4y2xtqd;
import 'agent/agent_refused_exception.dart' as _iuwiiyy0;
import 'agent/agent_token.dart' as _i1i7snyl;
import 'assistant/assistant_answer.dart' as _i4xvagvh;
import 'assistant/assistant_budget.dart' as _isumylu5;
import 'assistant/assistant_effort.dart' as _iy0r1pfb;
import 'assistant/assistant_figures.dart' as _igpui1ur;
import 'assistant/assistant_grant.dart' as _ivp436pr;
import 'assistant/assistant_granted.dart' as _iask2wp0;
import 'assistant/assistant_grantee.dart' as _iv98w8yz;
import 'assistant/assistant_info.dart' as _icgnmpgo;
import 'assistant/assistant_limits.dart' as _izf9yrqz;
import 'assistant/assistant_message.dart' as _ix3wp1gt;
import 'assistant/assistant_month_figures.dart' as _iwtv7nqb;
import 'assistant/assistant_offer.dart' as _ixkxcfp6;
import 'assistant/assistant_part.dart' as _ikru952l;
import 'assistant/assistant_part_kind.dart' as _it9dcs38;
import 'assistant/assistant_question.dart' as _iire53ja;
import 'assistant/assistant_refusal.dart' as _igjphlc0;
import 'assistant/assistant_refused_exception.dart' as _isesir8y;
import 'assistant/assistant_role.dart' as _i03wxav7;
import 'assistant/assistant_stop.dart' as _iar7xpcj;
import 'assistant/assistant_tool.dart' as _ipg2scd3;
import 'assistant/assistant_use.dart' as _i1y5mek2;
import 'assistant/assistants_offered.dart' as _iaf7r0va;
import 'assistant/assistants_set_up.dart' as _i9n90xnx;
import 'auth/email_code_purpose.dart' as _ifpka2on;
import 'auth/email_code_request.dart' as _iqxum1j8;
import 'auth/email_identity.dart' as _id1dpd4g;
import 'auth/email_sign_in_refusal.dart' as _ieyvcag1;
import 'auth/email_sign_in_refused_exception.dart' as _iztfgag5;
import 'auth/sign_in_ways.dart' as _ie6tbh85;
import 'files/file_allowance.dart' as _ieulzhzs;
import 'files/file_limit_exceeded_exception.dart' as _iaz1i85g;
import 'files/file_usage.dart' as _i45yjkiy;
import 'files/stored_file_not_found_exception.dart' as _i8o9pcsj;
import 'instance/instance_basics.dart' as _i8jixqx6;
import 'keys/account_public_keys.dart' as _iiomvou1;
import 'operator/account_overview.dart' as _i80faifx;
import 'operator/operator_counts.dart' as _ipa83975;
import 'operator/operator_refusal.dart' as _i3wnysru;
import 'operator/operator_refused_exception.dart' as _iicg8rjf;
import 'passkey/account_passkey.dart' as _id1d14xt;
import 'passkey/passkey.dart' as _isoytyeu;
import 'passkey/passkey_ceremony.dart' as _i20dqe6q;
import 'passkey/passkey_options.dart' as _i87408qf;
import 'passkey/passkey_proof.dart' as _if29xyy2;
import 'passkey/passkey_relying_party.dart' as _itwqueaf;
import 'passkey/passkey_signed_in.dart' as _ic6jna4j;
import 'password/account_password.dart' as _ip37g5t3;
import 'password/account_reset.dart' as _i3fad0p6;
import 'password/account_reset_kind.dart' as _i91ka1it;
import 'password/authenticator.dart' as _icpzuvvi;
import 'password/authenticator_enrolment.dart' as _iv7tra7v;
import 'password/deletion_proof.dart' as _ix1u7hdq;
import 'password/key_proof_challenge.dart' as _iehtx95q;
import 'password/new_password.dart' as _itvvd6m6;
import 'password/owner_proof.dart' as _i5f4sdg4;
import 'password/password_challenge.dart' as _iuxisac7;
import 'password/password_costs.dart' as _izp492e5;
import 'password/password_proof.dart' as _ionb75gc;
import 'password/password_refusal.dart' as _ibfrwdhm;
import 'password/password_refused_exception.dart' as _i4froq5y;
import 'password/password_setup.dart' as _igpggy1y;
import 'password/password_signed_in.dart' as _ipk7gvzy;
import 'password/recovery_code.dart' as _iart5x0c;
import 'password/reset_pending.dart' as _i3y6qzi3;
import 'password/second_factor_failures.dart' as _i9cg650q;
import 'password/second_factor_path.dart' as _i4ivswjj;
import 'password/session_code_failures.dart' as _iqr11ieo;
import 'password/sign_in_challenge.dart' as _i9rg59hu;
import 'password/sign_in_challenge_purpose.dart' as _izijxzng;
import 'password/totp_authenticator.dart' as _i4d44ram;
import 'password/wrapped_keys.dart' as _i6v10ugm;
import 'profile/profile.dart' as _ia5j8fch;
import 'profile/profile_not_found_exception.dart' as _iim3hfcf;
import 'profile/profile_refusal.dart' as _i6j6efd1;
import 'profile/profile_refused_exception.dart' as _idvc5e7p;
import 'profile/public_profile.dart' as _ioppe2ep;
import 'push/change_notice.dart' as _i45en6qf;
import 'push/push_address.dart' as _ikb849fd;
import 'push/push_address_refusal.dart' as _isml20qq;
import 'push/push_address_refused_exception.dart' as _ivsj4stp;
import 'push/push_registration.dart' as _i35rzppj;
import 'push/push_transport.dart' as _ilfbbxks;
import 'push/space_change.dart' as _ieyabqih;
import 'register/account_deletion_notice.dart' as _i2lyzpm9;
import 'register/sessions_ended_notice.dart' as _io5c3tod;
import 'shared_space/shared_space.dart' as _iampeqql;
import 'shared_space/shared_space_email_invitation.dart' as _i2x2lml3;
import 'shared_space/shared_space_info.dart' as _i1rvc02f;
import 'shared_space/shared_space_invitation.dart' as _i7h4we7t;
import 'shared_space/shared_space_invitation_info.dart' as _i2jnh001;
import 'shared_space/shared_space_join_preview.dart' as _if1ehrh0;
import 'shared_space/shared_space_key.dart' as _i9bjihm2;
import 'shared_space/shared_space_key_need.dart' as _imxqlbwp;
import 'shared_space/shared_space_member.dart' as _iw7ixstr;
import 'shared_space/shared_space_member_info.dart' as _iz8z2oju;
import 'shared_space/shared_space_member_keys.dart' as _iqkqjhh4;
import 'shared_space/shared_space_not_found_exception.dart' as _ixm56fil;
import 'shared_space/shared_space_refusal.dart' as _irg3s7i7;
import 'shared_space/shared_space_refused_exception.dart' as _iooym5cy;
import 'shared_space/shared_space_role.dart' as _i2fude1g;
import 'shared_space/shared_space_sealed_key.dart' as _ifx6y5sl;
export 'admission/account_waiting_exception.dart';
export 'admission/sign_up_mode.dart';
export 'admission/sign_up_refusal.dart';
export 'admission/sign_up_refused_exception.dart';
export 'admission/waiting_account.dart';
export 'admission/waiting_pass.dart';
export 'admission/waiting_state.dart';
export 'agent/agent_account.dart';
export 'agent/agent_info.dart';
export 'agent/agent_made.dart';
export 'agent/agent_refusal.dart';
export 'agent/agent_refused_exception.dart';
export 'agent/agent_token.dart';
export 'assistant/assistant_answer.dart';
export 'assistant/assistant_budget.dart';
export 'assistant/assistant_effort.dart';
export 'assistant/assistant_figures.dart';
export 'assistant/assistant_grant.dart';
export 'assistant/assistant_granted.dart';
export 'assistant/assistant_grantee.dart';
export 'assistant/assistant_info.dart';
export 'assistant/assistant_limits.dart';
export 'assistant/assistant_message.dart';
export 'assistant/assistant_month_figures.dart';
export 'assistant/assistant_offer.dart';
export 'assistant/assistant_part.dart';
export 'assistant/assistant_part_kind.dart';
export 'assistant/assistant_question.dart';
export 'assistant/assistant_refusal.dart';
export 'assistant/assistant_refused_exception.dart';
export 'assistant/assistant_role.dart';
export 'assistant/assistant_stop.dart';
export 'assistant/assistant_tool.dart';
export 'assistant/assistant_use.dart';
export 'assistant/assistants_offered.dart';
export 'assistant/assistants_set_up.dart';
export 'auth/email_code_purpose.dart';
export 'auth/email_code_request.dart';
export 'auth/email_identity.dart';
export 'auth/email_sign_in_refusal.dart';
export 'auth/email_sign_in_refused_exception.dart';
export 'auth/sign_in_ways.dart';
export 'files/file_allowance.dart';
export 'files/file_limit_exceeded_exception.dart';
export 'files/file_usage.dart';
export 'files/stored_file_not_found_exception.dart';
export 'instance/instance_basics.dart';
export 'keys/account_public_keys.dart';
export 'operator/account_overview.dart';
export 'operator/operator_counts.dart';
export 'operator/operator_refusal.dart';
export 'operator/operator_refused_exception.dart';
export 'passkey/account_passkey.dart';
export 'passkey/passkey.dart';
export 'passkey/passkey_ceremony.dart';
export 'passkey/passkey_options.dart';
export 'passkey/passkey_proof.dart';
export 'passkey/passkey_relying_party.dart';
export 'passkey/passkey_signed_in.dart';
export 'password/account_password.dart';
export 'password/account_reset.dart';
export 'password/account_reset_kind.dart';
export 'password/authenticator.dart';
export 'password/authenticator_enrolment.dart';
export 'password/deletion_proof.dart';
export 'password/key_proof_challenge.dart';
export 'password/new_password.dart';
export 'password/owner_proof.dart';
export 'password/password_challenge.dart';
export 'password/password_costs.dart';
export 'password/password_proof.dart';
export 'password/password_refusal.dart';
export 'password/password_refused_exception.dart';
export 'password/password_setup.dart';
export 'password/password_signed_in.dart';
export 'password/recovery_code.dart';
export 'password/reset_pending.dart';
export 'password/second_factor_failures.dart';
export 'password/second_factor_path.dart';
export 'password/session_code_failures.dart';
export 'password/sign_in_challenge.dart';
export 'password/sign_in_challenge_purpose.dart';
export 'password/totp_authenticator.dart';
export 'password/wrapped_keys.dart';
export 'profile/profile.dart';
export 'profile/profile_not_found_exception.dart';
export 'profile/profile_refusal.dart';
export 'profile/profile_refused_exception.dart';
export 'profile/public_profile.dart';
export 'push/change_notice.dart';
export 'push/push_address.dart';
export 'push/push_address_refusal.dart';
export 'push/push_address_refused_exception.dart';
export 'push/push_registration.dart';
export 'push/push_transport.dart';
export 'push/space_change.dart';
export 'register/account_deletion_notice.dart';
export 'register/sessions_ended_notice.dart';
export 'shared_space/shared_space.dart';
export 'shared_space/shared_space_email_invitation.dart';
export 'shared_space/shared_space_info.dart';
export 'shared_space/shared_space_invitation.dart';
export 'shared_space/shared_space_invitation_info.dart';
export 'shared_space/shared_space_join_preview.dart';
export 'shared_space/shared_space_key.dart';
export 'shared_space/shared_space_key_need.dart';
export 'shared_space/shared_space_member.dart';
export 'shared_space/shared_space_member_info.dart';
export 'shared_space/shared_space_member_keys.dart';
export 'shared_space/shared_space_not_found_exception.dart';
export 'shared_space/shared_space_refusal.dart';
export 'shared_space/shared_space_refused_exception.dart';
export 'shared_space/shared_space_role.dart';
export 'shared_space/shared_space_sealed_key.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  final Set<_is.SerializationManager> _hostProtocols = {};

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_ija8zqhs.AccountWaitingException>,
          _is.getType<_iws42x5t.SignUpMode>,
          _is.getType<_i3fmyy9u.SignUpRefusal>,
          _is.getType<_ihsvd1xl.SignUpRefusedException>,
          _is.getType<_ixdg8s66.WaitingAccount>,
          _is.getType<_ixo5pwsy.WaitingPass>,
          _is.getType<_ia0s7l9v.WaitingState>,
          _is.getType<_i2mgufl3.AgentAccount>,
          _is.getType<_it87j9ex.AgentInfo>,
          _is.getType<_i4fdujfq.AgentMade>,
          _is.getType<_i4y2xtqd.AgentRefusal>,
          _is.getType<_iuwiiyy0.AgentRefusedException>,
          _is.getType<_i1i7snyl.AgentToken>,
          _is.getType<_i4xvagvh.AssistantAnswer>,
          _is.getType<_isumylu5.AssistantBudget>,
          _is.getType<_iy0r1pfb.AssistantEffort>,
          _is.getType<_igpui1ur.AssistantFigures>,
          _is.getType<_ivp436pr.AssistantGrant>,
          _is.getType<_iask2wp0.AssistantGranted>,
          _is.getType<_iv98w8yz.AssistantGrantee>,
          _is.getType<_icgnmpgo.AssistantInfo>,
          _is.getType<_izf9yrqz.AssistantLimits>,
          _is.getType<_ix3wp1gt.AssistantMessage>,
          _is.getType<_iwtv7nqb.AssistantMonthFigures>,
          _is.getType<_ixkxcfp6.AssistantOffer>,
          _is.getType<_ikru952l.AssistantPart>,
          _is.getType<_it9dcs38.AssistantPartKind>,
          _is.getType<_iire53ja.AssistantQuestion>,
          _is.getType<_igjphlc0.AssistantRefusal>,
          _is.getType<_isesir8y.AssistantRefusedException>,
          _is.getType<_i03wxav7.AssistantRole>,
          _is.getType<_iar7xpcj.AssistantStop>,
          _is.getType<_ipg2scd3.AssistantTool>,
          _is.getType<_i1y5mek2.AssistantUse>,
          _is.getType<_iaf7r0va.AssistantsOffered>,
          _is.getType<_i9n90xnx.AssistantsSetUp>,
          _is.getType<_ifpka2on.EmailCodePurpose>,
          _is.getType<_iqxum1j8.EmailCodeRequest>,
          _is.getType<_id1dpd4g.EmailIdentity>,
          _is.getType<_ieyvcag1.EmailSignInRefusal>,
          _is.getType<_iztfgag5.EmailSignInRefusedException>,
          _is.getType<_ie6tbh85.SignInWays>,
          _is.getType<_ieulzhzs.FileAllowance>,
          _is.getType<_iaz1i85g.FileLimitExceededException>,
          _is.getType<_i45yjkiy.FileUsage>,
          _is.getType<_i8o9pcsj.StoredFileNotFoundException>,
          _is.getType<_i8jixqx6.InstanceBasics>,
          _is.getType<_iiomvou1.AccountPublicKeys>,
          _is.getType<_i80faifx.AccountOverview>,
          _is.getType<_ipa83975.OperatorCounts>,
          _is.getType<_i3wnysru.OperatorRefusal>,
          _is.getType<_iicg8rjf.OperatorRefusedException>,
          _is.getType<_id1d14xt.AccountPasskey>,
          _is.getType<_isoytyeu.Passkey>,
          _is.getType<_i20dqe6q.PasskeyCeremony>,
          _is.getType<_i87408qf.PasskeyOptions>,
          _is.getType<_if29xyy2.PasskeyProof>,
          _is.getType<_itwqueaf.PasskeyRelyingParty>,
          _is.getType<_ic6jna4j.PasskeySignedIn>,
          _is.getType<_ip37g5t3.AccountPassword>,
          _is.getType<_i3fad0p6.AccountReset>,
          _is.getType<_i91ka1it.AccountResetKind>,
          _is.getType<_icpzuvvi.Authenticator>,
          _is.getType<_iv7tra7v.AuthenticatorEnrolment>,
          _is.getType<_ix1u7hdq.DeletionProof>,
          _is.getType<_iehtx95q.KeyProofChallenge>,
          _is.getType<_itvvd6m6.NewPassword>,
          _is.getType<_i5f4sdg4.OwnerProof>,
          _is.getType<_iuxisac7.PasswordChallenge>,
          _is.getType<_izp492e5.PasswordCosts>,
          _is.getType<_ionb75gc.PasswordProof>,
          _is.getType<_ibfrwdhm.PasswordRefusal>,
          _is.getType<_i4froq5y.PasswordRefusedException>,
          _is.getType<_igpggy1y.PasswordSetup>,
          _is.getType<_ipk7gvzy.PasswordSignedIn>,
          _is.getType<_iart5x0c.RecoveryCode>,
          _is.getType<_i3y6qzi3.ResetPending>,
          _is.getType<_i9cg650q.SecondFactorFailures>,
          _is.getType<_i4ivswjj.SecondFactorPath>,
          _is.getType<_iqr11ieo.SessionCodeFailures>,
          _is.getType<_i9rg59hu.SignInChallenge>,
          _is.getType<_izijxzng.SignInChallengePurpose>,
          _is.getType<_i4d44ram.TotpAuthenticator>,
          _is.getType<_i6v10ugm.WrappedKeys>,
          _is.getType<_ia5j8fch.Profile>,
          _is.getType<_iim3hfcf.ProfileNotFoundException>,
          _is.getType<_i6j6efd1.ProfileRefusal>,
          _is.getType<_idvc5e7p.ProfileRefusedException>,
          _is.getType<_ioppe2ep.PublicProfile>,
          _is.getType<_i45en6qf.ChangeNotice>,
          _is.getType<_ikb849fd.PushAddress>,
          _is.getType<_isml20qq.PushAddressRefusal>,
          _is.getType<_ivsj4stp.PushAddressRefusedException>,
          _is.getType<_i35rzppj.PushRegistration>,
          _is.getType<_ilfbbxks.PushTransport>,
          _is.getType<_ieyabqih.SpaceChange>,
          _is.getType<_i2lyzpm9.AccountDeletionNotice>,
          _is.getType<_io5c3tod.SessionsEndedNotice>,
          _is.getType<_iampeqql.SharedSpace>,
          _is.getType<_i2x2lml3.SharedSpaceEmailInvitation>,
          _is.getType<_i1rvc02f.SharedSpaceInfo>,
          _is.getType<_i7h4we7t.SharedSpaceInvitation>,
          _is.getType<_i2jnh001.SharedSpaceInvitationInfo>,
          _is.getType<_if1ehrh0.SharedSpaceJoinPreview>,
          _is.getType<_i9bjihm2.SharedSpaceKey>,
          _is.getType<_imxqlbwp.SharedSpaceKeyNeed>,
          _is.getType<_iw7ixstr.SharedSpaceMember>,
          _is.getType<_iz8z2oju.SharedSpaceMemberInfo>,
          _is.getType<_iqkqjhh4.SharedSpaceMemberKeys>,
          _is.getType<_ixm56fil.SharedSpaceNotFoundException>,
          _is.getType<_irg3s7i7.SharedSpaceRefusal>,
          _is.getType<_iooym5cy.SharedSpaceRefusedException>,
          _is.getType<_i2fude1g.SharedSpaceRole>,
          _is.getType<_ifx6y5sl.SharedSpaceSealedKey>,
          _is.getType<_ija8zqhs.AccountWaitingException?>,
          _is.getType<_iws42x5t.SignUpMode?>,
          _is.getType<_i3fmyy9u.SignUpRefusal?>,
          _is.getType<_ihsvd1xl.SignUpRefusedException?>,
          _is.getType<_ixdg8s66.WaitingAccount?>,
          _is.getType<_ixo5pwsy.WaitingPass?>,
          _is.getType<_ia0s7l9v.WaitingState?>,
          _is.getType<_i2mgufl3.AgentAccount?>,
          _is.getType<_it87j9ex.AgentInfo?>,
          _is.getType<_i4fdujfq.AgentMade?>,
          _is.getType<_i4y2xtqd.AgentRefusal?>,
          _is.getType<_iuwiiyy0.AgentRefusedException?>,
          _is.getType<_i1i7snyl.AgentToken?>,
          _is.getType<_i4xvagvh.AssistantAnswer?>,
          _is.getType<_isumylu5.AssistantBudget?>,
          _is.getType<_iy0r1pfb.AssistantEffort?>,
          _is.getType<_igpui1ur.AssistantFigures?>,
          _is.getType<_ivp436pr.AssistantGrant?>,
          _is.getType<_iask2wp0.AssistantGranted?>,
          _is.getType<_iv98w8yz.AssistantGrantee?>,
          _is.getType<_icgnmpgo.AssistantInfo?>,
          _is.getType<_izf9yrqz.AssistantLimits?>,
          _is.getType<_ix3wp1gt.AssistantMessage?>,
          _is.getType<_iwtv7nqb.AssistantMonthFigures?>,
          _is.getType<_ixkxcfp6.AssistantOffer?>,
          _is.getType<_ikru952l.AssistantPart?>,
          _is.getType<_it9dcs38.AssistantPartKind?>,
          _is.getType<_iire53ja.AssistantQuestion?>,
          _is.getType<_igjphlc0.AssistantRefusal?>,
          _is.getType<_isesir8y.AssistantRefusedException?>,
          _is.getType<_i03wxav7.AssistantRole?>,
          _is.getType<_iar7xpcj.AssistantStop?>,
          _is.getType<_ipg2scd3.AssistantTool?>,
          _is.getType<_i1y5mek2.AssistantUse?>,
          _is.getType<_iaf7r0va.AssistantsOffered?>,
          _is.getType<_i9n90xnx.AssistantsSetUp?>,
          _is.getType<_ifpka2on.EmailCodePurpose?>,
          _is.getType<_iqxum1j8.EmailCodeRequest?>,
          _is.getType<_id1dpd4g.EmailIdentity?>,
          _is.getType<_ieyvcag1.EmailSignInRefusal?>,
          _is.getType<_iztfgag5.EmailSignInRefusedException?>,
          _is.getType<_ie6tbh85.SignInWays?>,
          _is.getType<_ieulzhzs.FileAllowance?>,
          _is.getType<_iaz1i85g.FileLimitExceededException?>,
          _is.getType<_i45yjkiy.FileUsage?>,
          _is.getType<_i8o9pcsj.StoredFileNotFoundException?>,
          _is.getType<_i8jixqx6.InstanceBasics?>,
          _is.getType<_iiomvou1.AccountPublicKeys?>,
          _is.getType<_i80faifx.AccountOverview?>,
          _is.getType<_ipa83975.OperatorCounts?>,
          _is.getType<_i3wnysru.OperatorRefusal?>,
          _is.getType<_iicg8rjf.OperatorRefusedException?>,
          _is.getType<_id1d14xt.AccountPasskey?>,
          _is.getType<_isoytyeu.Passkey?>,
          _is.getType<_i20dqe6q.PasskeyCeremony?>,
          _is.getType<_i87408qf.PasskeyOptions?>,
          _is.getType<_if29xyy2.PasskeyProof?>,
          _is.getType<_itwqueaf.PasskeyRelyingParty?>,
          _is.getType<_ic6jna4j.PasskeySignedIn?>,
          _is.getType<_ip37g5t3.AccountPassword?>,
          _is.getType<_i3fad0p6.AccountReset?>,
          _is.getType<_i91ka1it.AccountResetKind?>,
          _is.getType<_icpzuvvi.Authenticator?>,
          _is.getType<_iv7tra7v.AuthenticatorEnrolment?>,
          _is.getType<_ix1u7hdq.DeletionProof?>,
          _is.getType<_iehtx95q.KeyProofChallenge?>,
          _is.getType<_itvvd6m6.NewPassword?>,
          _is.getType<_i5f4sdg4.OwnerProof?>,
          _is.getType<_iuxisac7.PasswordChallenge?>,
          _is.getType<_izp492e5.PasswordCosts?>,
          _is.getType<_ionb75gc.PasswordProof?>,
          _is.getType<_ibfrwdhm.PasswordRefusal?>,
          _is.getType<_i4froq5y.PasswordRefusedException?>,
          _is.getType<_igpggy1y.PasswordSetup?>,
          _is.getType<_ipk7gvzy.PasswordSignedIn?>,
          _is.getType<_iart5x0c.RecoveryCode?>,
          _is.getType<_i3y6qzi3.ResetPending?>,
          _is.getType<_i9cg650q.SecondFactorFailures?>,
          _is.getType<_i4ivswjj.SecondFactorPath?>,
          _is.getType<_iqr11ieo.SessionCodeFailures?>,
          _is.getType<_i9rg59hu.SignInChallenge?>,
          _is.getType<_izijxzng.SignInChallengePurpose?>,
          _is.getType<_i4d44ram.TotpAuthenticator?>,
          _is.getType<_i6v10ugm.WrappedKeys?>,
          _is.getType<_ia5j8fch.Profile?>,
          _is.getType<_iim3hfcf.ProfileNotFoundException?>,
          _is.getType<_i6j6efd1.ProfileRefusal?>,
          _is.getType<_idvc5e7p.ProfileRefusedException?>,
          _is.getType<_ioppe2ep.PublicProfile?>,
          _is.getType<_i45en6qf.ChangeNotice?>,
          _is.getType<_ikb849fd.PushAddress?>,
          _is.getType<_isml20qq.PushAddressRefusal?>,
          _is.getType<_ivsj4stp.PushAddressRefusedException?>,
          _is.getType<_i35rzppj.PushRegistration?>,
          _is.getType<_ilfbbxks.PushTransport?>,
          _is.getType<_ieyabqih.SpaceChange?>,
          _is.getType<_i2lyzpm9.AccountDeletionNotice?>,
          _is.getType<_io5c3tod.SessionsEndedNotice?>,
          _is.getType<_iampeqql.SharedSpace?>,
          _is.getType<_i2x2lml3.SharedSpaceEmailInvitation?>,
          _is.getType<_i1rvc02f.SharedSpaceInfo?>,
          _is.getType<_i7h4we7t.SharedSpaceInvitation?>,
          _is.getType<_i2jnh001.SharedSpaceInvitationInfo?>,
          _is.getType<_if1ehrh0.SharedSpaceJoinPreview?>,
          _is.getType<_i9bjihm2.SharedSpaceKey?>,
          _is.getType<_imxqlbwp.SharedSpaceKeyNeed?>,
          _is.getType<_iw7ixstr.SharedSpaceMember?>,
          _is.getType<_iz8z2oju.SharedSpaceMemberInfo?>,
          _is.getType<_iqkqjhh4.SharedSpaceMemberKeys?>,
          _is.getType<_ixm56fil.SharedSpaceNotFoundException?>,
          _is.getType<_irg3s7i7.SharedSpaceRefusal?>,
          _is.getType<_iooym5cy.SharedSpaceRefusedException?>,
          _is.getType<_i2fude1g.SharedSpaceRole?>,
          _is.getType<_ifx6y5sl.SharedSpaceSealedKey?>,
          _is.getType<List<String>>,
          _is.getType<List<_iask2wp0.AssistantGranted>>,
          _is.getType<List<_ikru952l.AssistantPart>>,
          _is.getType<List<_iy0r1pfb.AssistantEffort>>,
          _is.getType<List<_ix3wp1gt.AssistantMessage>>,
          _is.getType<List<_ipg2scd3.AssistantTool>>,
          _is.getType<List<_ixkxcfp6.AssistantOffer>>,
          _is.getType<List<_icgnmpgo.AssistantInfo>>,
          _is.getType<List<String>?>,
          _is.getType<Set<String>>,
          _is.getType<List<String>>,
          _is.getType<List<_irnk0niw.AgentInfo>>,
          _is.getType<List<_ihorj6hj.AssistantMonthFigures>>,
          _is.getType<List<_ibsm95rd.AssistantGrantee>>,
          _is.getType<List<_is.UuidValue>>,
          _is.getType<List<_i1xxhj1r.AccountOverview>>,
          _is.getType<List<_iuskwkai.Passkey>>,
          _is.getType<List<_i442b39o.Authenticator>>,
          _is.getType<List<_ix09s39x.SharedSpaceInfo>>,
          _is.getType<List<_iemc7ngl.SharedSpaceMemberInfo>>,
          _is.getType<List<_io0yhj43.SharedSpaceInvitationInfo>>,
          _is.getType<List<_i0hdtbvc.SharedSpaceMemberKeys>>,
          _is.getType<List<_i0x8k217.SharedSpaceKeyNeed>>,
          _is.getType<List<_ijzjhdz2.SharedSpaceSealedKey>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'AccountWaitingException',
          'SignUpMode',
          'SignUpRefusal',
          'SignUpRefusedException',
          'WaitingAccount',
          'WaitingPass',
          'WaitingState',
          'AgentAccount',
          'AgentInfo',
          'AgentMade',
          'AgentRefusal',
          'AgentRefusedException',
          'AgentToken',
          'AssistantAnswer',
          'AssistantBudget',
          'AssistantEffort',
          'AssistantFigures',
          'AssistantGrant',
          'AssistantGranted',
          'AssistantGrantee',
          'AssistantInfo',
          'AssistantLimits',
          'AssistantMessage',
          'AssistantMonthFigures',
          'AssistantOffer',
          'AssistantPart',
          'AssistantPartKind',
          'AssistantQuestion',
          'AssistantRefusal',
          'AssistantRefusedException',
          'AssistantRole',
          'AssistantStop',
          'AssistantTool',
          'AssistantUse',
          'AssistantsOffered',
          'AssistantsSetUp',
          'EmailCodePurpose',
          'EmailCodeRequest',
          'EmailIdentity',
          'EmailSignInRefusal',
          'EmailSignInRefusedException',
          'SignInWays',
          'FileAllowance',
          'FileLimitExceededException',
          'FileUsage',
          'StoredFileNotFoundException',
          'InstanceBasics',
          'AccountPublicKeys',
          'AccountOverview',
          'OperatorCounts',
          'OperatorRefusal',
          'OperatorRefusedException',
          'AccountPasskey',
          'Passkey',
          'PasskeyCeremony',
          'PasskeyOptions',
          'PasskeyProof',
          'PasskeyRelyingParty',
          'PasskeySignedIn',
          'AccountPassword',
          'AccountReset',
          'AccountResetKind',
          'Authenticator',
          'AuthenticatorEnrolment',
          'DeletionProof',
          'KeyProofChallenge',
          'NewPassword',
          'OwnerProof',
          'PasswordChallenge',
          'PasswordCosts',
          'PasswordProof',
          'PasswordRefusal',
          'PasswordRefusedException',
          'PasswordSetup',
          'PasswordSignedIn',
          'RecoveryCode',
          'ResetPending',
          'SecondFactorFailures',
          'SecondFactorPath',
          'SessionCodeFailures',
          'SignInChallenge',
          'SignInChallengePurpose',
          'TotpAuthenticator',
          'WrappedKeys',
          'Profile',
          'ProfileNotFoundException',
          'ProfileRefusal',
          'ProfileRefusedException',
          'PublicProfile',
          'ChangeNotice',
          'PushAddress',
          'PushAddressRefusal',
          'PushAddressRefusedException',
          'PushRegistration',
          'PushTransport',
          'SpaceChange',
          'AccountDeletionNotice',
          'SessionsEndedNotice',
          'SharedSpace',
          'SharedSpaceEmailInvitation',
          'SharedSpaceInfo',
          'SharedSpaceInvitation',
          'SharedSpaceInvitationInfo',
          'SharedSpaceJoinPreview',
          'SharedSpaceKey',
          'SharedSpaceKeyNeed',
          'SharedSpaceMember',
          'SharedSpaceMemberInfo',
          'SharedSpaceMemberKeys',
          'SharedSpaceNotFoundException',
          'SharedSpaceRefusal',
          'SharedSpaceRefusedException',
          'SharedSpaceRole',
          'SharedSpaceSealedKey',
        ],
        classNamePrefix: 'halkyone_base.',
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'account_deletion_notice',
      dartName: 'AccountDeletionNotice',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'account',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'member',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'attempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'lastAttemptAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'account_deletion_notice_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'account',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'member',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'account_passkey',
      dartName: 'AccountPasskey',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'relyingParty',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'credentialId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'publicKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'signCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'backupEligible',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'aaguid',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'keysNonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'keysCipherText',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'lastUsedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'account_passkey_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'account_passkey_credential_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'credentialId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'account_password',
      dartName: 'AccountPassword',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'salt',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'kdfAlgorithm',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kdfOpsLimit',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'kdfMemLimit',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'verifier',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'encryptionPublicKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'signingPublicKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'passwordKeysNonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'passwordKeysCipherText',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'recoveryKeysNonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'recoveryKeysCipherText',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'recoveryProofKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
        _isp.ColumnDefinition(
          name: 'sessionEndedForProofsAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'account_password_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'account_reset',
      dartName: 'AccountReset',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:AccountResetKind',
        ),
        _isp.ColumnDefinition(
          name: 'takesEffectAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'heldOutUntil',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'account_reset_person_kind_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'agent_account',
      dartName: 'AgentAccount',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'ownerId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'encryptionPublicKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
        _isp.ColumnDefinition(
          name: 'signingPublicKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_account_agent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agentId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'agent_account_owner_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'ownerId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'agent_token',
      dartName: 'AgentToken',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'tokenHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'lastUsedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_token_agent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agentId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'agent_token_hash_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'tokenHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'assistant_budget',
      dartName: 'AssistantBudget',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'dailyCostMicros',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'monthlyCostMicros',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'dailyTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'monthlyTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'assistant_budget_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'assistant_figures',
      dartName: 'AssistantFigures',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'assistant',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'day',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'requests',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'inputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'outputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'costMicros',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'assistant_figures_day_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'assistant',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'assistant_figures_age_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'day',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'assistant_grant',
      dartName: 'AssistantGrant',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'assistant',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'grantedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'agreedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'agreedTo',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'assistant_grant_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'assistant',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'email_code_request',
      dartName: 'EmailCodeRequest',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'addressHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'challengeId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'switchChallengeId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'protocol:EmailCodePurpose?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'email_code_request_fk_0',
          columns: ['challengeId'],
          referenceTable: 'serverpod_auth_idp_secret_challenge',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'email_code_request_fk_1',
          columns: ['switchChallengeId'],
          referenceTable: 'serverpod_auth_idp_secret_challenge',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'email_code_request_address_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'addressHash',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'email_identity',
      dartName: 'EmailIdentity',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'addressHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'email_identity_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'email_identity_address_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'addressHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'file_allowance',
      dartName: 'FileAllowance',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'maxBytes',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'note',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'file_allowance_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'passkey_ceremony',
      dartName: 'PasskeyCeremony',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'relyingParty',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'challenge',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'passkey_ceremony_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'public_profile',
      dartName: 'PublicProfile',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'handle',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'handleKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'displayName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'bio',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'links',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'verifiedLinks',
          columnType: _isp.ColumnType.json,
          isNullable: true,
          dartType: 'List<String>?',
        ),
        _isp.ColumnDefinition(
          name: 'avatarHash',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'firstPublishedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'public_profile_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'public_profile_handle_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'handleKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'push_address',
      dartName: 'PushAddress',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'sessionId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'transport',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:PushTransport',
        ),
        _isp.ColumnDefinition(
          name: 'address',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'p256dh',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'auth',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'pushedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'push_address_session_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sessionId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'push_address_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'recovery_code',
      dartName: 'RecoveryCode',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'hash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'recovery_code_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'second_factor_failures',
      dartName: 'SecondFactorFailures',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'path',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:SecondFactorPath',
          columnDefault: '\'password\'',
        ),
        _isp.ColumnDefinition(
          name: 'failures',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'waits',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'waitUntil',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'second_factor_failures_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'path',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'session_code_failures',
      dartName: 'SessionCodeFailures',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'sessionId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'failures',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'session_code_failures_session_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sessionId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'sessions_ended_notice',
      dartName: 'SessionsEndedNotice',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'account',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'member',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'endedBefore',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'keepSession',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'attempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'lastAttemptAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'sessions_ended_notice_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'account',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'member',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'shared_space',
      dartName: 'SharedSpace',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'joinByLink',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'joinToken',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'membersInvite',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'keyRollDue',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'shared_space_join_token_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'joinToken',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'shared_space_email_invitation',
      dartName: 'SharedSpaceEmailInvitation',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'sharedSpaceId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'addressHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'tokenHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:SharedSpaceRole',
        ),
        _isp.ColumnDefinition(
          name: 'invitedBy',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'invitedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'shared_space_email_invitation_fk_0',
          columns: ['sharedSpaceId'],
          referenceTable: 'shared_space',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'shared_space_email_invitation_address_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sharedSpaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'addressHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'shared_space_email_invitation_token_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'tokenHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'shared_space_invitation',
      dartName: 'SharedSpaceInvitation',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'sharedSpaceId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:SharedSpaceRole',
        ),
        _isp.ColumnDefinition(
          name: 'invitedBy',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'invitedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'shared_space_invitation_fk_0',
          columns: ['sharedSpaceId'],
          referenceTable: 'shared_space',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'shared_space_invitation_space_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sharedSpaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'shared_space_invitation_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'shared_space_key',
      dartName: 'SharedSpaceKey',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'sharedSpaceId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'recipientId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'sealedKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'sealedBy',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'shared_space_key_fk_0',
          columns: ['sharedSpaceId'],
          referenceTable: 'shared_space',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'shared_space_key_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sharedSpaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'keyId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'recipientId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'shared_space_key_recipient_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'recipientId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'shared_space_member',
      dartName: 'SharedSpaceMember',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'sharedSpaceId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'role',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:SharedSpaceRole',
        ),
        _isp.ColumnDefinition(
          name: 'joinedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'addedBy',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'isNew',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'shared_space_member_fk_0',
          columns: ['sharedSpaceId'],
          referenceTable: 'shared_space',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'shared_space_member_space_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sharedSpaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'shared_space_member_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'sign_in_challenge',
      dartName: 'SignInChallenge',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'protocol:SignInChallengePurpose',
        ),
        _isp.ColumnDefinition(
          name: 'addressHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'secret',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'serverValue',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'sign_in_challenge_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'totp_authenticator',
      dartName: 'TotpAuthenticator',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'secret',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'confirmedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'lastStep',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'totp_authenticator_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'waiting_account',
      dartName: 'WaitingAccount',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'since',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'words',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'suspendedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'waiting_account_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'waiting_pass',
      dartName: 'WaitingPass',
      schema: 'public',
      module: 'halkyone_base',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'passHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'madeAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'waiting_pass_hash_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'passHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'waiting_pass_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  void registerHostProtocol(
    String projectName,
    _is.SerializationManager protocol,
  ) {
    _hostProtocols.add(protocol);
  }

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.normalizeClassName(
        _is.ProtocolDeserialization.readClassName(data),
        prefix: 'halkyone_base.',
      );

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = _is.ProtocolDeserialization.normalizeClassName(
      rawDataClassName,
      prefix: 'halkyone_base.',
    );
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ija8zqhs.AccountWaitingException) {
      return _ija8zqhs.AccountWaitingException.fromJson(data) as T;
    }
    if (t == _iws42x5t.SignUpMode) {
      return _iws42x5t.SignUpMode.fromJson(data) as T;
    }
    if (t == _i3fmyy9u.SignUpRefusal) {
      return _i3fmyy9u.SignUpRefusal.fromJson(data) as T;
    }
    if (t == _ihsvd1xl.SignUpRefusedException) {
      return _ihsvd1xl.SignUpRefusedException.fromJson(data) as T;
    }
    if (t == _ixdg8s66.WaitingAccount) {
      return _ixdg8s66.WaitingAccount.fromJson(data) as T;
    }
    if (t == _ixo5pwsy.WaitingPass) {
      return _ixo5pwsy.WaitingPass.fromJson(data) as T;
    }
    if (t == _ia0s7l9v.WaitingState) {
      return _ia0s7l9v.WaitingState.fromJson(data) as T;
    }
    if (t == _i2mgufl3.AgentAccount) {
      return _i2mgufl3.AgentAccount.fromJson(data) as T;
    }
    if (t == _it87j9ex.AgentInfo) {
      return _it87j9ex.AgentInfo.fromJson(data) as T;
    }
    if (t == _i4fdujfq.AgentMade) {
      return _i4fdujfq.AgentMade.fromJson(data) as T;
    }
    if (t == _i4y2xtqd.AgentRefusal) {
      return _i4y2xtqd.AgentRefusal.fromJson(data) as T;
    }
    if (t == _iuwiiyy0.AgentRefusedException) {
      return _iuwiiyy0.AgentRefusedException.fromJson(data) as T;
    }
    if (t == _i1i7snyl.AgentToken) {
      return _i1i7snyl.AgentToken.fromJson(data) as T;
    }
    if (t == _i4xvagvh.AssistantAnswer) {
      return _i4xvagvh.AssistantAnswer.fromJson(data) as T;
    }
    if (t == _isumylu5.AssistantBudget) {
      return _isumylu5.AssistantBudget.fromJson(data) as T;
    }
    if (t == _iy0r1pfb.AssistantEffort) {
      return _iy0r1pfb.AssistantEffort.fromJson(data) as T;
    }
    if (t == _igpui1ur.AssistantFigures) {
      return _igpui1ur.AssistantFigures.fromJson(data) as T;
    }
    if (t == _ivp436pr.AssistantGrant) {
      return _ivp436pr.AssistantGrant.fromJson(data) as T;
    }
    if (t == _iask2wp0.AssistantGranted) {
      return _iask2wp0.AssistantGranted.fromJson(data) as T;
    }
    if (t == _iv98w8yz.AssistantGrantee) {
      return _iv98w8yz.AssistantGrantee.fromJson(data) as T;
    }
    if (t == _icgnmpgo.AssistantInfo) {
      return _icgnmpgo.AssistantInfo.fromJson(data) as T;
    }
    if (t == _izf9yrqz.AssistantLimits) {
      return _izf9yrqz.AssistantLimits.fromJson(data) as T;
    }
    if (t == _ix3wp1gt.AssistantMessage) {
      return _ix3wp1gt.AssistantMessage.fromJson(data) as T;
    }
    if (t == _iwtv7nqb.AssistantMonthFigures) {
      return _iwtv7nqb.AssistantMonthFigures.fromJson(data) as T;
    }
    if (t == _ixkxcfp6.AssistantOffer) {
      return _ixkxcfp6.AssistantOffer.fromJson(data) as T;
    }
    if (t == _ikru952l.AssistantPart) {
      return _ikru952l.AssistantPart.fromJson(data) as T;
    }
    if (t == _it9dcs38.AssistantPartKind) {
      return _it9dcs38.AssistantPartKind.fromJson(data) as T;
    }
    if (t == _iire53ja.AssistantQuestion) {
      return _iire53ja.AssistantQuestion.fromJson(data) as T;
    }
    if (t == _igjphlc0.AssistantRefusal) {
      return _igjphlc0.AssistantRefusal.fromJson(data) as T;
    }
    if (t == _isesir8y.AssistantRefusedException) {
      return _isesir8y.AssistantRefusedException.fromJson(data) as T;
    }
    if (t == _i03wxav7.AssistantRole) {
      return _i03wxav7.AssistantRole.fromJson(data) as T;
    }
    if (t == _iar7xpcj.AssistantStop) {
      return _iar7xpcj.AssistantStop.fromJson(data) as T;
    }
    if (t == _ipg2scd3.AssistantTool) {
      return _ipg2scd3.AssistantTool.fromJson(data) as T;
    }
    if (t == _i1y5mek2.AssistantUse) {
      return _i1y5mek2.AssistantUse.fromJson(data) as T;
    }
    if (t == _iaf7r0va.AssistantsOffered) {
      return _iaf7r0va.AssistantsOffered.fromJson(data) as T;
    }
    if (t == _i9n90xnx.AssistantsSetUp) {
      return _i9n90xnx.AssistantsSetUp.fromJson(data) as T;
    }
    if (t == _ifpka2on.EmailCodePurpose) {
      return _ifpka2on.EmailCodePurpose.fromJson(data) as T;
    }
    if (t == _iqxum1j8.EmailCodeRequest) {
      return _iqxum1j8.EmailCodeRequest.fromJson(data) as T;
    }
    if (t == _id1dpd4g.EmailIdentity) {
      return _id1dpd4g.EmailIdentity.fromJson(data) as T;
    }
    if (t == _ieyvcag1.EmailSignInRefusal) {
      return _ieyvcag1.EmailSignInRefusal.fromJson(data) as T;
    }
    if (t == _iztfgag5.EmailSignInRefusedException) {
      return _iztfgag5.EmailSignInRefusedException.fromJson(data) as T;
    }
    if (t == _ie6tbh85.SignInWays) {
      return _ie6tbh85.SignInWays.fromJson(data) as T;
    }
    if (t == _ieulzhzs.FileAllowance) {
      return _ieulzhzs.FileAllowance.fromJson(data) as T;
    }
    if (t == _iaz1i85g.FileLimitExceededException) {
      return _iaz1i85g.FileLimitExceededException.fromJson(data) as T;
    }
    if (t == _i45yjkiy.FileUsage) {
      return _i45yjkiy.FileUsage.fromJson(data) as T;
    }
    if (t == _i8o9pcsj.StoredFileNotFoundException) {
      return _i8o9pcsj.StoredFileNotFoundException.fromJson(data) as T;
    }
    if (t == _i8jixqx6.InstanceBasics) {
      return _i8jixqx6.InstanceBasics.fromJson(data) as T;
    }
    if (t == _iiomvou1.AccountPublicKeys) {
      return _iiomvou1.AccountPublicKeys.fromJson(data) as T;
    }
    if (t == _i80faifx.AccountOverview) {
      return _i80faifx.AccountOverview.fromJson(data) as T;
    }
    if (t == _ipa83975.OperatorCounts) {
      return _ipa83975.OperatorCounts.fromJson(data) as T;
    }
    if (t == _i3wnysru.OperatorRefusal) {
      return _i3wnysru.OperatorRefusal.fromJson(data) as T;
    }
    if (t == _iicg8rjf.OperatorRefusedException) {
      return _iicg8rjf.OperatorRefusedException.fromJson(data) as T;
    }
    if (t == _id1d14xt.AccountPasskey) {
      return _id1d14xt.AccountPasskey.fromJson(data) as T;
    }
    if (t == _isoytyeu.Passkey) {
      return _isoytyeu.Passkey.fromJson(data) as T;
    }
    if (t == _i20dqe6q.PasskeyCeremony) {
      return _i20dqe6q.PasskeyCeremony.fromJson(data) as T;
    }
    if (t == _i87408qf.PasskeyOptions) {
      return _i87408qf.PasskeyOptions.fromJson(data) as T;
    }
    if (t == _if29xyy2.PasskeyProof) {
      return _if29xyy2.PasskeyProof.fromJson(data) as T;
    }
    if (t == _itwqueaf.PasskeyRelyingParty) {
      return _itwqueaf.PasskeyRelyingParty.fromJson(data) as T;
    }
    if (t == _ic6jna4j.PasskeySignedIn) {
      return _ic6jna4j.PasskeySignedIn.fromJson(data) as T;
    }
    if (t == _ip37g5t3.AccountPassword) {
      return _ip37g5t3.AccountPassword.fromJson(data) as T;
    }
    if (t == _i3fad0p6.AccountReset) {
      return _i3fad0p6.AccountReset.fromJson(data) as T;
    }
    if (t == _i91ka1it.AccountResetKind) {
      return _i91ka1it.AccountResetKind.fromJson(data) as T;
    }
    if (t == _icpzuvvi.Authenticator) {
      return _icpzuvvi.Authenticator.fromJson(data) as T;
    }
    if (t == _iv7tra7v.AuthenticatorEnrolment) {
      return _iv7tra7v.AuthenticatorEnrolment.fromJson(data) as T;
    }
    if (t == _ix1u7hdq.DeletionProof) {
      return _ix1u7hdq.DeletionProof.fromJson(data) as T;
    }
    if (t == _iehtx95q.KeyProofChallenge) {
      return _iehtx95q.KeyProofChallenge.fromJson(data) as T;
    }
    if (t == _itvvd6m6.NewPassword) {
      return _itvvd6m6.NewPassword.fromJson(data) as T;
    }
    if (t == _i5f4sdg4.OwnerProof) {
      return _i5f4sdg4.OwnerProof.fromJson(data) as T;
    }
    if (t == _iuxisac7.PasswordChallenge) {
      return _iuxisac7.PasswordChallenge.fromJson(data) as T;
    }
    if (t == _izp492e5.PasswordCosts) {
      return _izp492e5.PasswordCosts.fromJson(data) as T;
    }
    if (t == _ionb75gc.PasswordProof) {
      return _ionb75gc.PasswordProof.fromJson(data) as T;
    }
    if (t == _ibfrwdhm.PasswordRefusal) {
      return _ibfrwdhm.PasswordRefusal.fromJson(data) as T;
    }
    if (t == _i4froq5y.PasswordRefusedException) {
      return _i4froq5y.PasswordRefusedException.fromJson(data) as T;
    }
    if (t == _igpggy1y.PasswordSetup) {
      return _igpggy1y.PasswordSetup.fromJson(data) as T;
    }
    if (t == _ipk7gvzy.PasswordSignedIn) {
      return _ipk7gvzy.PasswordSignedIn.fromJson(data) as T;
    }
    if (t == _iart5x0c.RecoveryCode) {
      return _iart5x0c.RecoveryCode.fromJson(data) as T;
    }
    if (t == _i3y6qzi3.ResetPending) {
      return _i3y6qzi3.ResetPending.fromJson(data) as T;
    }
    if (t == _i9cg650q.SecondFactorFailures) {
      return _i9cg650q.SecondFactorFailures.fromJson(data) as T;
    }
    if (t == _i4ivswjj.SecondFactorPath) {
      return _i4ivswjj.SecondFactorPath.fromJson(data) as T;
    }
    if (t == _iqr11ieo.SessionCodeFailures) {
      return _iqr11ieo.SessionCodeFailures.fromJson(data) as T;
    }
    if (t == _i9rg59hu.SignInChallenge) {
      return _i9rg59hu.SignInChallenge.fromJson(data) as T;
    }
    if (t == _izijxzng.SignInChallengePurpose) {
      return _izijxzng.SignInChallengePurpose.fromJson(data) as T;
    }
    if (t == _i4d44ram.TotpAuthenticator) {
      return _i4d44ram.TotpAuthenticator.fromJson(data) as T;
    }
    if (t == _i6v10ugm.WrappedKeys) {
      return _i6v10ugm.WrappedKeys.fromJson(data) as T;
    }
    if (t == _ia5j8fch.Profile) {
      return _ia5j8fch.Profile.fromJson(data) as T;
    }
    if (t == _iim3hfcf.ProfileNotFoundException) {
      return _iim3hfcf.ProfileNotFoundException.fromJson(data) as T;
    }
    if (t == _i6j6efd1.ProfileRefusal) {
      return _i6j6efd1.ProfileRefusal.fromJson(data) as T;
    }
    if (t == _idvc5e7p.ProfileRefusedException) {
      return _idvc5e7p.ProfileRefusedException.fromJson(data) as T;
    }
    if (t == _ioppe2ep.PublicProfile) {
      return _ioppe2ep.PublicProfile.fromJson(data) as T;
    }
    if (t == _i45en6qf.ChangeNotice) {
      return _i45en6qf.ChangeNotice.fromJson(data) as T;
    }
    if (t == _ikb849fd.PushAddress) {
      return _ikb849fd.PushAddress.fromJson(data) as T;
    }
    if (t == _isml20qq.PushAddressRefusal) {
      return _isml20qq.PushAddressRefusal.fromJson(data) as T;
    }
    if (t == _ivsj4stp.PushAddressRefusedException) {
      return _ivsj4stp.PushAddressRefusedException.fromJson(data) as T;
    }
    if (t == _i35rzppj.PushRegistration) {
      return _i35rzppj.PushRegistration.fromJson(data) as T;
    }
    if (t == _ilfbbxks.PushTransport) {
      return _ilfbbxks.PushTransport.fromJson(data) as T;
    }
    if (t == _ieyabqih.SpaceChange) {
      return _ieyabqih.SpaceChange.fromJson(data) as T;
    }
    if (t == _i2lyzpm9.AccountDeletionNotice) {
      return _i2lyzpm9.AccountDeletionNotice.fromJson(data) as T;
    }
    if (t == _io5c3tod.SessionsEndedNotice) {
      return _io5c3tod.SessionsEndedNotice.fromJson(data) as T;
    }
    if (t == _iampeqql.SharedSpace) {
      return _iampeqql.SharedSpace.fromJson(data) as T;
    }
    if (t == _i2x2lml3.SharedSpaceEmailInvitation) {
      return _i2x2lml3.SharedSpaceEmailInvitation.fromJson(data) as T;
    }
    if (t == _i1rvc02f.SharedSpaceInfo) {
      return _i1rvc02f.SharedSpaceInfo.fromJson(data) as T;
    }
    if (t == _i7h4we7t.SharedSpaceInvitation) {
      return _i7h4we7t.SharedSpaceInvitation.fromJson(data) as T;
    }
    if (t == _i2jnh001.SharedSpaceInvitationInfo) {
      return _i2jnh001.SharedSpaceInvitationInfo.fromJson(data) as T;
    }
    if (t == _if1ehrh0.SharedSpaceJoinPreview) {
      return _if1ehrh0.SharedSpaceJoinPreview.fromJson(data) as T;
    }
    if (t == _i9bjihm2.SharedSpaceKey) {
      return _i9bjihm2.SharedSpaceKey.fromJson(data) as T;
    }
    if (t == _imxqlbwp.SharedSpaceKeyNeed) {
      return _imxqlbwp.SharedSpaceKeyNeed.fromJson(data) as T;
    }
    if (t == _iw7ixstr.SharedSpaceMember) {
      return _iw7ixstr.SharedSpaceMember.fromJson(data) as T;
    }
    if (t == _iz8z2oju.SharedSpaceMemberInfo) {
      return _iz8z2oju.SharedSpaceMemberInfo.fromJson(data) as T;
    }
    if (t == _iqkqjhh4.SharedSpaceMemberKeys) {
      return _iqkqjhh4.SharedSpaceMemberKeys.fromJson(data) as T;
    }
    if (t == _ixm56fil.SharedSpaceNotFoundException) {
      return _ixm56fil.SharedSpaceNotFoundException.fromJson(data) as T;
    }
    if (t == _irg3s7i7.SharedSpaceRefusal) {
      return _irg3s7i7.SharedSpaceRefusal.fromJson(data) as T;
    }
    if (t == _iooym5cy.SharedSpaceRefusedException) {
      return _iooym5cy.SharedSpaceRefusedException.fromJson(data) as T;
    }
    if (t == _i2fude1g.SharedSpaceRole) {
      return _i2fude1g.SharedSpaceRole.fromJson(data) as T;
    }
    if (t == _ifx6y5sl.SharedSpaceSealedKey) {
      return _ifx6y5sl.SharedSpaceSealedKey.fromJson(data) as T;
    }
    if (t == _is.getType<_ija8zqhs.AccountWaitingException?>()) {
      return (data != null
              ? _ija8zqhs.AccountWaitingException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iws42x5t.SignUpMode?>()) {
      return (data != null ? _iws42x5t.SignUpMode.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i3fmyy9u.SignUpRefusal?>()) {
      return (data != null ? _i3fmyy9u.SignUpRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ihsvd1xl.SignUpRefusedException?>()) {
      return (data != null
              ? _ihsvd1xl.SignUpRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixdg8s66.WaitingAccount?>()) {
      return (data != null ? _ixdg8s66.WaitingAccount.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixo5pwsy.WaitingPass?>()) {
      return (data != null ? _ixo5pwsy.WaitingPass.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia0s7l9v.WaitingState?>()) {
      return (data != null ? _ia0s7l9v.WaitingState.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2mgufl3.AgentAccount?>()) {
      return (data != null ? _i2mgufl3.AgentAccount.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_it87j9ex.AgentInfo?>()) {
      return (data != null ? _it87j9ex.AgentInfo.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i4fdujfq.AgentMade?>()) {
      return (data != null ? _i4fdujfq.AgentMade.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i4y2xtqd.AgentRefusal?>()) {
      return (data != null ? _i4y2xtqd.AgentRefusal.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iuwiiyy0.AgentRefusedException?>()) {
      return (data != null
              ? _iuwiiyy0.AgentRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i1i7snyl.AgentToken?>()) {
      return (data != null ? _i1i7snyl.AgentToken.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i4xvagvh.AssistantAnswer?>()) {
      return (data != null ? _i4xvagvh.AssistantAnswer.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isumylu5.AssistantBudget?>()) {
      return (data != null ? _isumylu5.AssistantBudget.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iy0r1pfb.AssistantEffort?>()) {
      return (data != null ? _iy0r1pfb.AssistantEffort.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_igpui1ur.AssistantFigures?>()) {
      return (data != null ? _igpui1ur.AssistantFigures.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ivp436pr.AssistantGrant?>()) {
      return (data != null ? _ivp436pr.AssistantGrant.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iask2wp0.AssistantGranted?>()) {
      return (data != null ? _iask2wp0.AssistantGranted.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iv98w8yz.AssistantGrantee?>()) {
      return (data != null ? _iv98w8yz.AssistantGrantee.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_icgnmpgo.AssistantInfo?>()) {
      return (data != null ? _icgnmpgo.AssistantInfo.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izf9yrqz.AssistantLimits?>()) {
      return (data != null ? _izf9yrqz.AssistantLimits.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ix3wp1gt.AssistantMessage?>()) {
      return (data != null ? _ix3wp1gt.AssistantMessage.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iwtv7nqb.AssistantMonthFigures?>()) {
      return (data != null
              ? _iwtv7nqb.AssistantMonthFigures.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixkxcfp6.AssistantOffer?>()) {
      return (data != null ? _ixkxcfp6.AssistantOffer.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ikru952l.AssistantPart?>()) {
      return (data != null ? _ikru952l.AssistantPart.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_it9dcs38.AssistantPartKind?>()) {
      return (data != null ? _it9dcs38.AssistantPartKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iire53ja.AssistantQuestion?>()) {
      return (data != null ? _iire53ja.AssistantQuestion.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_igjphlc0.AssistantRefusal?>()) {
      return (data != null ? _igjphlc0.AssistantRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isesir8y.AssistantRefusedException?>()) {
      return (data != null
              ? _isesir8y.AssistantRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i03wxav7.AssistantRole?>()) {
      return (data != null ? _i03wxav7.AssistantRole.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iar7xpcj.AssistantStop?>()) {
      return (data != null ? _iar7xpcj.AssistantStop.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ipg2scd3.AssistantTool?>()) {
      return (data != null ? _ipg2scd3.AssistantTool.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1y5mek2.AssistantUse?>()) {
      return (data != null ? _i1y5mek2.AssistantUse.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iaf7r0va.AssistantsOffered?>()) {
      return (data != null ? _iaf7r0va.AssistantsOffered.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i9n90xnx.AssistantsSetUp?>()) {
      return (data != null ? _i9n90xnx.AssistantsSetUp.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ifpka2on.EmailCodePurpose?>()) {
      return (data != null ? _ifpka2on.EmailCodePurpose.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iqxum1j8.EmailCodeRequest?>()) {
      return (data != null ? _iqxum1j8.EmailCodeRequest.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_id1dpd4g.EmailIdentity?>()) {
      return (data != null ? _id1dpd4g.EmailIdentity.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ieyvcag1.EmailSignInRefusal?>()) {
      return (data != null ? _ieyvcag1.EmailSignInRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iztfgag5.EmailSignInRefusedException?>()) {
      return (data != null
              ? _iztfgag5.EmailSignInRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ie6tbh85.SignInWays?>()) {
      return (data != null ? _ie6tbh85.SignInWays.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ieulzhzs.FileAllowance?>()) {
      return (data != null ? _ieulzhzs.FileAllowance.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iaz1i85g.FileLimitExceededException?>()) {
      return (data != null
              ? _iaz1i85g.FileLimitExceededException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i45yjkiy.FileUsage?>()) {
      return (data != null ? _i45yjkiy.FileUsage.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i8o9pcsj.StoredFileNotFoundException?>()) {
      return (data != null
              ? _i8o9pcsj.StoredFileNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8jixqx6.InstanceBasics?>()) {
      return (data != null ? _i8jixqx6.InstanceBasics.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iiomvou1.AccountPublicKeys?>()) {
      return (data != null ? _iiomvou1.AccountPublicKeys.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i80faifx.AccountOverview?>()) {
      return (data != null ? _i80faifx.AccountOverview.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ipa83975.OperatorCounts?>()) {
      return (data != null ? _ipa83975.OperatorCounts.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3wnysru.OperatorRefusal?>()) {
      return (data != null ? _i3wnysru.OperatorRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iicg8rjf.OperatorRefusedException?>()) {
      return (data != null
              ? _iicg8rjf.OperatorRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_id1d14xt.AccountPasskey?>()) {
      return (data != null ? _id1d14xt.AccountPasskey.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_isoytyeu.Passkey?>()) {
      return (data != null ? _isoytyeu.Passkey.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i20dqe6q.PasskeyCeremony?>()) {
      return (data != null ? _i20dqe6q.PasskeyCeremony.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i87408qf.PasskeyOptions?>()) {
      return (data != null ? _i87408qf.PasskeyOptions.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_if29xyy2.PasskeyProof?>()) {
      return (data != null ? _if29xyy2.PasskeyProof.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_itwqueaf.PasskeyRelyingParty?>()) {
      return (data != null
              ? _itwqueaf.PasskeyRelyingParty.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ic6jna4j.PasskeySignedIn?>()) {
      return (data != null ? _ic6jna4j.PasskeySignedIn.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ip37g5t3.AccountPassword?>()) {
      return (data != null ? _ip37g5t3.AccountPassword.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3fad0p6.AccountReset?>()) {
      return (data != null ? _i3fad0p6.AccountReset.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i91ka1it.AccountResetKind?>()) {
      return (data != null ? _i91ka1it.AccountResetKind.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_icpzuvvi.Authenticator?>()) {
      return (data != null ? _icpzuvvi.Authenticator.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iv7tra7v.AuthenticatorEnrolment?>()) {
      return (data != null
              ? _iv7tra7v.AuthenticatorEnrolment.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ix1u7hdq.DeletionProof?>()) {
      return (data != null ? _ix1u7hdq.DeletionProof.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iehtx95q.KeyProofChallenge?>()) {
      return (data != null ? _iehtx95q.KeyProofChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_itvvd6m6.NewPassword?>()) {
      return (data != null ? _itvvd6m6.NewPassword.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i5f4sdg4.OwnerProof?>()) {
      return (data != null ? _i5f4sdg4.OwnerProof.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iuxisac7.PasswordChallenge?>()) {
      return (data != null ? _iuxisac7.PasswordChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izp492e5.PasswordCosts?>()) {
      return (data != null ? _izp492e5.PasswordCosts.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ionb75gc.PasswordProof?>()) {
      return (data != null ? _ionb75gc.PasswordProof.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ibfrwdhm.PasswordRefusal?>()) {
      return (data != null ? _ibfrwdhm.PasswordRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4froq5y.PasswordRefusedException?>()) {
      return (data != null
              ? _i4froq5y.PasswordRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_igpggy1y.PasswordSetup?>()) {
      return (data != null ? _igpggy1y.PasswordSetup.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ipk7gvzy.PasswordSignedIn?>()) {
      return (data != null ? _ipk7gvzy.PasswordSignedIn.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iart5x0c.RecoveryCode?>()) {
      return (data != null ? _iart5x0c.RecoveryCode.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i3y6qzi3.ResetPending?>()) {
      return (data != null ? _i3y6qzi3.ResetPending.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9cg650q.SecondFactorFailures?>()) {
      return (data != null
              ? _i9cg650q.SecondFactorFailures.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4ivswjj.SecondFactorPath?>()) {
      return (data != null ? _i4ivswjj.SecondFactorPath.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iqr11ieo.SessionCodeFailures?>()) {
      return (data != null
              ? _iqr11ieo.SessionCodeFailures.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i9rg59hu.SignInChallenge?>()) {
      return (data != null ? _i9rg59hu.SignInChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izijxzng.SignInChallengePurpose?>()) {
      return (data != null
              ? _izijxzng.SignInChallengePurpose.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i4d44ram.TotpAuthenticator?>()) {
      return (data != null ? _i4d44ram.TotpAuthenticator.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i6v10ugm.WrappedKeys?>()) {
      return (data != null ? _i6v10ugm.WrappedKeys.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia5j8fch.Profile?>()) {
      return (data != null ? _ia5j8fch.Profile.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iim3hfcf.ProfileNotFoundException?>()) {
      return (data != null
              ? _iim3hfcf.ProfileNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i6j6efd1.ProfileRefusal?>()) {
      return (data != null ? _i6j6efd1.ProfileRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idvc5e7p.ProfileRefusedException?>()) {
      return (data != null
              ? _idvc5e7p.ProfileRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ioppe2ep.PublicProfile?>()) {
      return (data != null ? _ioppe2ep.PublicProfile.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i45en6qf.ChangeNotice?>()) {
      return (data != null ? _i45en6qf.ChangeNotice.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ikb849fd.PushAddress?>()) {
      return (data != null ? _ikb849fd.PushAddress.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_isml20qq.PushAddressRefusal?>()) {
      return (data != null ? _isml20qq.PushAddressRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ivsj4stp.PushAddressRefusedException?>()) {
      return (data != null
              ? _ivsj4stp.PushAddressRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i35rzppj.PushRegistration?>()) {
      return (data != null ? _i35rzppj.PushRegistration.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ilfbbxks.PushTransport?>()) {
      return (data != null ? _ilfbbxks.PushTransport.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ieyabqih.SpaceChange?>()) {
      return (data != null ? _ieyabqih.SpaceChange.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2lyzpm9.AccountDeletionNotice?>()) {
      return (data != null
              ? _i2lyzpm9.AccountDeletionNotice.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_io5c3tod.SessionsEndedNotice?>()) {
      return (data != null
              ? _io5c3tod.SessionsEndedNotice.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iampeqql.SharedSpace?>()) {
      return (data != null ? _iampeqql.SharedSpace.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2x2lml3.SharedSpaceEmailInvitation?>()) {
      return (data != null
              ? _i2x2lml3.SharedSpaceEmailInvitation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i1rvc02f.SharedSpaceInfo?>()) {
      return (data != null ? _i1rvc02f.SharedSpaceInfo.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i7h4we7t.SharedSpaceInvitation?>()) {
      return (data != null
              ? _i7h4we7t.SharedSpaceInvitation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i2jnh001.SharedSpaceInvitationInfo?>()) {
      return (data != null
              ? _i2jnh001.SharedSpaceInvitationInfo.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_if1ehrh0.SharedSpaceJoinPreview?>()) {
      return (data != null
              ? _if1ehrh0.SharedSpaceJoinPreview.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i9bjihm2.SharedSpaceKey?>()) {
      return (data != null ? _i9bjihm2.SharedSpaceKey.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_imxqlbwp.SharedSpaceKeyNeed?>()) {
      return (data != null ? _imxqlbwp.SharedSpaceKeyNeed.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iw7ixstr.SharedSpaceMember?>()) {
      return (data != null ? _iw7ixstr.SharedSpaceMember.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iz8z2oju.SharedSpaceMemberInfo?>()) {
      return (data != null
              ? _iz8z2oju.SharedSpaceMemberInfo.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iqkqjhh4.SharedSpaceMemberKeys?>()) {
      return (data != null
              ? _iqkqjhh4.SharedSpaceMemberKeys.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ixm56fil.SharedSpaceNotFoundException?>()) {
      return (data != null
              ? _ixm56fil.SharedSpaceNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_irg3s7i7.SharedSpaceRefusal?>()) {
      return (data != null ? _irg3s7i7.SharedSpaceRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iooym5cy.SharedSpaceRefusedException?>()) {
      return (data != null
              ? _iooym5cy.SharedSpaceRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i2fude1g.SharedSpaceRole?>()) {
      return (data != null ? _i2fude1g.SharedSpaceRole.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ifx6y5sl.SharedSpaceSealedKey?>()) {
      return (data != null
              ? _ifx6y5sl.SharedSpaceSealedKey.fromJson(data)
              : null)
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_iask2wp0.AssistantGranted>) {
      return (data as List)
              .map((e) => deserialize<_iask2wp0.AssistantGranted>(e))
              .toList()
          as T;
    }
    if (t == List<_ikru952l.AssistantPart>) {
      return (data as List)
              .map((e) => deserialize<_ikru952l.AssistantPart>(e))
              .toList()
          as T;
    }
    if (t == List<_iy0r1pfb.AssistantEffort>) {
      return (data as List)
              .map((e) => deserialize<_iy0r1pfb.AssistantEffort>(e))
              .toList()
          as T;
    }
    if (t == List<_ix3wp1gt.AssistantMessage>) {
      return (data as List)
              .map((e) => deserialize<_ix3wp1gt.AssistantMessage>(e))
              .toList()
          as T;
    }
    if (t == List<_ipg2scd3.AssistantTool>) {
      return (data as List)
              .map((e) => deserialize<_ipg2scd3.AssistantTool>(e))
              .toList()
          as T;
    }
    if (t == List<_ixkxcfp6.AssistantOffer>) {
      return (data as List)
              .map((e) => deserialize<_ixkxcfp6.AssistantOffer>(e))
              .toList()
          as T;
    }
    if (t == List<_icgnmpgo.AssistantInfo>) {
      return (data as List)
              .map((e) => deserialize<_icgnmpgo.AssistantInfo>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == Set<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toSet() as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_irnk0niw.AgentInfo>) {
      return (data as List)
              .map((e) => deserialize<_irnk0niw.AgentInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_ihorj6hj.AssistantMonthFigures>) {
      return (data as List)
              .map((e) => deserialize<_ihorj6hj.AssistantMonthFigures>(e))
              .toList()
          as T;
    }
    if (t == List<_ibsm95rd.AssistantGrantee>) {
      return (data as List)
              .map((e) => deserialize<_ibsm95rd.AssistantGrantee>(e))
              .toList()
          as T;
    }
    if (t == List<_is.UuidValue>) {
      return (data as List).map((e) => deserialize<_is.UuidValue>(e)).toList()
          as T;
    }
    if (t == List<_i1xxhj1r.AccountOverview>) {
      return (data as List)
              .map((e) => deserialize<_i1xxhj1r.AccountOverview>(e))
              .toList()
          as T;
    }
    if (t == List<_iuskwkai.Passkey>) {
      return (data as List)
              .map((e) => deserialize<_iuskwkai.Passkey>(e))
              .toList()
          as T;
    }
    if (t == List<_i442b39o.Authenticator>) {
      return (data as List)
              .map((e) => deserialize<_i442b39o.Authenticator>(e))
              .toList()
          as T;
    }
    if (t == List<_ix09s39x.SharedSpaceInfo>) {
      return (data as List)
              .map((e) => deserialize<_ix09s39x.SharedSpaceInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_iemc7ngl.SharedSpaceMemberInfo>) {
      return (data as List)
              .map((e) => deserialize<_iemc7ngl.SharedSpaceMemberInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_io0yhj43.SharedSpaceInvitationInfo>) {
      return (data as List)
              .map((e) => deserialize<_io0yhj43.SharedSpaceInvitationInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_i0hdtbvc.SharedSpaceMemberKeys>) {
      return (data as List)
              .map((e) => deserialize<_i0hdtbvc.SharedSpaceMemberKeys>(e))
              .toList()
          as T;
    }
    if (t == List<_i0x8k217.SharedSpaceKeyNeed>) {
      return (data as List)
              .map((e) => deserialize<_i0x8k217.SharedSpaceKeyNeed>(e))
              .toList()
          as T;
    }
    if (t == List<_ijzjhdz2.SharedSpaceSealedKey>) {
      return (data as List)
              .map((e) => deserialize<_ijzjhdz2.SharedSpaceSealedKey>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ija8zqhs.AccountWaitingException => 'AccountWaitingException',
      _iws42x5t.SignUpMode => 'SignUpMode',
      _i3fmyy9u.SignUpRefusal => 'SignUpRefusal',
      _ihsvd1xl.SignUpRefusedException => 'SignUpRefusedException',
      _ixdg8s66.WaitingAccount => 'WaitingAccount',
      _ixo5pwsy.WaitingPass => 'WaitingPass',
      _ia0s7l9v.WaitingState => 'WaitingState',
      _i2mgufl3.AgentAccount => 'AgentAccount',
      _it87j9ex.AgentInfo => 'AgentInfo',
      _i4fdujfq.AgentMade => 'AgentMade',
      _i4y2xtqd.AgentRefusal => 'AgentRefusal',
      _iuwiiyy0.AgentRefusedException => 'AgentRefusedException',
      _i1i7snyl.AgentToken => 'AgentToken',
      _i4xvagvh.AssistantAnswer => 'AssistantAnswer',
      _isumylu5.AssistantBudget => 'AssistantBudget',
      _iy0r1pfb.AssistantEffort => 'AssistantEffort',
      _igpui1ur.AssistantFigures => 'AssistantFigures',
      _ivp436pr.AssistantGrant => 'AssistantGrant',
      _iask2wp0.AssistantGranted => 'AssistantGranted',
      _iv98w8yz.AssistantGrantee => 'AssistantGrantee',
      _icgnmpgo.AssistantInfo => 'AssistantInfo',
      _izf9yrqz.AssistantLimits => 'AssistantLimits',
      _ix3wp1gt.AssistantMessage => 'AssistantMessage',
      _iwtv7nqb.AssistantMonthFigures => 'AssistantMonthFigures',
      _ixkxcfp6.AssistantOffer => 'AssistantOffer',
      _ikru952l.AssistantPart => 'AssistantPart',
      _it9dcs38.AssistantPartKind => 'AssistantPartKind',
      _iire53ja.AssistantQuestion => 'AssistantQuestion',
      _igjphlc0.AssistantRefusal => 'AssistantRefusal',
      _isesir8y.AssistantRefusedException => 'AssistantRefusedException',
      _i03wxav7.AssistantRole => 'AssistantRole',
      _iar7xpcj.AssistantStop => 'AssistantStop',
      _ipg2scd3.AssistantTool => 'AssistantTool',
      _i1y5mek2.AssistantUse => 'AssistantUse',
      _iaf7r0va.AssistantsOffered => 'AssistantsOffered',
      _i9n90xnx.AssistantsSetUp => 'AssistantsSetUp',
      _ifpka2on.EmailCodePurpose => 'EmailCodePurpose',
      _iqxum1j8.EmailCodeRequest => 'EmailCodeRequest',
      _id1dpd4g.EmailIdentity => 'EmailIdentity',
      _ieyvcag1.EmailSignInRefusal => 'EmailSignInRefusal',
      _iztfgag5.EmailSignInRefusedException => 'EmailSignInRefusedException',
      _ie6tbh85.SignInWays => 'SignInWays',
      _ieulzhzs.FileAllowance => 'FileAllowance',
      _iaz1i85g.FileLimitExceededException => 'FileLimitExceededException',
      _i45yjkiy.FileUsage => 'FileUsage',
      _i8o9pcsj.StoredFileNotFoundException => 'StoredFileNotFoundException',
      _i8jixqx6.InstanceBasics => 'InstanceBasics',
      _iiomvou1.AccountPublicKeys => 'AccountPublicKeys',
      _i80faifx.AccountOverview => 'AccountOverview',
      _ipa83975.OperatorCounts => 'OperatorCounts',
      _i3wnysru.OperatorRefusal => 'OperatorRefusal',
      _iicg8rjf.OperatorRefusedException => 'OperatorRefusedException',
      _id1d14xt.AccountPasskey => 'AccountPasskey',
      _isoytyeu.Passkey => 'Passkey',
      _i20dqe6q.PasskeyCeremony => 'PasskeyCeremony',
      _i87408qf.PasskeyOptions => 'PasskeyOptions',
      _if29xyy2.PasskeyProof => 'PasskeyProof',
      _itwqueaf.PasskeyRelyingParty => 'PasskeyRelyingParty',
      _ic6jna4j.PasskeySignedIn => 'PasskeySignedIn',
      _ip37g5t3.AccountPassword => 'AccountPassword',
      _i3fad0p6.AccountReset => 'AccountReset',
      _i91ka1it.AccountResetKind => 'AccountResetKind',
      _icpzuvvi.Authenticator => 'Authenticator',
      _iv7tra7v.AuthenticatorEnrolment => 'AuthenticatorEnrolment',
      _ix1u7hdq.DeletionProof => 'DeletionProof',
      _iehtx95q.KeyProofChallenge => 'KeyProofChallenge',
      _itvvd6m6.NewPassword => 'NewPassword',
      _i5f4sdg4.OwnerProof => 'OwnerProof',
      _iuxisac7.PasswordChallenge => 'PasswordChallenge',
      _izp492e5.PasswordCosts => 'PasswordCosts',
      _ionb75gc.PasswordProof => 'PasswordProof',
      _ibfrwdhm.PasswordRefusal => 'PasswordRefusal',
      _i4froq5y.PasswordRefusedException => 'PasswordRefusedException',
      _igpggy1y.PasswordSetup => 'PasswordSetup',
      _ipk7gvzy.PasswordSignedIn => 'PasswordSignedIn',
      _iart5x0c.RecoveryCode => 'RecoveryCode',
      _i3y6qzi3.ResetPending => 'ResetPending',
      _i9cg650q.SecondFactorFailures => 'SecondFactorFailures',
      _i4ivswjj.SecondFactorPath => 'SecondFactorPath',
      _iqr11ieo.SessionCodeFailures => 'SessionCodeFailures',
      _i9rg59hu.SignInChallenge => 'SignInChallenge',
      _izijxzng.SignInChallengePurpose => 'SignInChallengePurpose',
      _i4d44ram.TotpAuthenticator => 'TotpAuthenticator',
      _i6v10ugm.WrappedKeys => 'WrappedKeys',
      _ia5j8fch.Profile => 'Profile',
      _iim3hfcf.ProfileNotFoundException => 'ProfileNotFoundException',
      _i6j6efd1.ProfileRefusal => 'ProfileRefusal',
      _idvc5e7p.ProfileRefusedException => 'ProfileRefusedException',
      _ioppe2ep.PublicProfile => 'PublicProfile',
      _i45en6qf.ChangeNotice => 'ChangeNotice',
      _ikb849fd.PushAddress => 'PushAddress',
      _isml20qq.PushAddressRefusal => 'PushAddressRefusal',
      _ivsj4stp.PushAddressRefusedException => 'PushAddressRefusedException',
      _i35rzppj.PushRegistration => 'PushRegistration',
      _ilfbbxks.PushTransport => 'PushTransport',
      _ieyabqih.SpaceChange => 'SpaceChange',
      _i2lyzpm9.AccountDeletionNotice => 'AccountDeletionNotice',
      _io5c3tod.SessionsEndedNotice => 'SessionsEndedNotice',
      _iampeqql.SharedSpace => 'SharedSpace',
      _i2x2lml3.SharedSpaceEmailInvitation => 'SharedSpaceEmailInvitation',
      _i1rvc02f.SharedSpaceInfo => 'SharedSpaceInfo',
      _i7h4we7t.SharedSpaceInvitation => 'SharedSpaceInvitation',
      _i2jnh001.SharedSpaceInvitationInfo => 'SharedSpaceInvitationInfo',
      _if1ehrh0.SharedSpaceJoinPreview => 'SharedSpaceJoinPreview',
      _i9bjihm2.SharedSpaceKey => 'SharedSpaceKey',
      _imxqlbwp.SharedSpaceKeyNeed => 'SharedSpaceKeyNeed',
      _iw7ixstr.SharedSpaceMember => 'SharedSpaceMember',
      _iz8z2oju.SharedSpaceMemberInfo => 'SharedSpaceMemberInfo',
      _iqkqjhh4.SharedSpaceMemberKeys => 'SharedSpaceMemberKeys',
      _ixm56fil.SharedSpaceNotFoundException => 'SharedSpaceNotFoundException',
      _irg3s7i7.SharedSpaceRefusal => 'SharedSpaceRefusal',
      _iooym5cy.SharedSpaceRefusedException => 'SharedSpaceRefusedException',
      _i2fude1g.SharedSpaceRole => 'SharedSpaceRole',
      _ifx6y5sl.SharedSpaceSealedKey => 'SharedSpaceSealedKey',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_base.',
        '',
      );
    }

    switch (data) {
      case _ija8zqhs.AccountWaitingException():
        return 'AccountWaitingException';
      case _iws42x5t.SignUpMode():
        return 'SignUpMode';
      case _i3fmyy9u.SignUpRefusal():
        return 'SignUpRefusal';
      case _ihsvd1xl.SignUpRefusedException():
        return 'SignUpRefusedException';
      case _ixdg8s66.WaitingAccount():
        return 'WaitingAccount';
      case _ixo5pwsy.WaitingPass():
        return 'WaitingPass';
      case _ia0s7l9v.WaitingState():
        return 'WaitingState';
      case _i2mgufl3.AgentAccount():
        return 'AgentAccount';
      case _it87j9ex.AgentInfo():
        return 'AgentInfo';
      case _i4fdujfq.AgentMade():
        return 'AgentMade';
      case _i4y2xtqd.AgentRefusal():
        return 'AgentRefusal';
      case _iuwiiyy0.AgentRefusedException():
        return 'AgentRefusedException';
      case _i1i7snyl.AgentToken():
        return 'AgentToken';
      case _i4xvagvh.AssistantAnswer():
        return 'AssistantAnswer';
      case _isumylu5.AssistantBudget():
        return 'AssistantBudget';
      case _iy0r1pfb.AssistantEffort():
        return 'AssistantEffort';
      case _igpui1ur.AssistantFigures():
        return 'AssistantFigures';
      case _ivp436pr.AssistantGrant():
        return 'AssistantGrant';
      case _iask2wp0.AssistantGranted():
        return 'AssistantGranted';
      case _iv98w8yz.AssistantGrantee():
        return 'AssistantGrantee';
      case _icgnmpgo.AssistantInfo():
        return 'AssistantInfo';
      case _izf9yrqz.AssistantLimits():
        return 'AssistantLimits';
      case _ix3wp1gt.AssistantMessage():
        return 'AssistantMessage';
      case _iwtv7nqb.AssistantMonthFigures():
        return 'AssistantMonthFigures';
      case _ixkxcfp6.AssistantOffer():
        return 'AssistantOffer';
      case _ikru952l.AssistantPart():
        return 'AssistantPart';
      case _it9dcs38.AssistantPartKind():
        return 'AssistantPartKind';
      case _iire53ja.AssistantQuestion():
        return 'AssistantQuestion';
      case _igjphlc0.AssistantRefusal():
        return 'AssistantRefusal';
      case _isesir8y.AssistantRefusedException():
        return 'AssistantRefusedException';
      case _i03wxav7.AssistantRole():
        return 'AssistantRole';
      case _iar7xpcj.AssistantStop():
        return 'AssistantStop';
      case _ipg2scd3.AssistantTool():
        return 'AssistantTool';
      case _i1y5mek2.AssistantUse():
        return 'AssistantUse';
      case _iaf7r0va.AssistantsOffered():
        return 'AssistantsOffered';
      case _i9n90xnx.AssistantsSetUp():
        return 'AssistantsSetUp';
      case _ifpka2on.EmailCodePurpose():
        return 'EmailCodePurpose';
      case _iqxum1j8.EmailCodeRequest():
        return 'EmailCodeRequest';
      case _id1dpd4g.EmailIdentity():
        return 'EmailIdentity';
      case _ieyvcag1.EmailSignInRefusal():
        return 'EmailSignInRefusal';
      case _iztfgag5.EmailSignInRefusedException():
        return 'EmailSignInRefusedException';
      case _ie6tbh85.SignInWays():
        return 'SignInWays';
      case _ieulzhzs.FileAllowance():
        return 'FileAllowance';
      case _iaz1i85g.FileLimitExceededException():
        return 'FileLimitExceededException';
      case _i45yjkiy.FileUsage():
        return 'FileUsage';
      case _i8o9pcsj.StoredFileNotFoundException():
        return 'StoredFileNotFoundException';
      case _i8jixqx6.InstanceBasics():
        return 'InstanceBasics';
      case _iiomvou1.AccountPublicKeys():
        return 'AccountPublicKeys';
      case _i80faifx.AccountOverview():
        return 'AccountOverview';
      case _ipa83975.OperatorCounts():
        return 'OperatorCounts';
      case _i3wnysru.OperatorRefusal():
        return 'OperatorRefusal';
      case _iicg8rjf.OperatorRefusedException():
        return 'OperatorRefusedException';
      case _id1d14xt.AccountPasskey():
        return 'AccountPasskey';
      case _isoytyeu.Passkey():
        return 'Passkey';
      case _i20dqe6q.PasskeyCeremony():
        return 'PasskeyCeremony';
      case _i87408qf.PasskeyOptions():
        return 'PasskeyOptions';
      case _if29xyy2.PasskeyProof():
        return 'PasskeyProof';
      case _itwqueaf.PasskeyRelyingParty():
        return 'PasskeyRelyingParty';
      case _ic6jna4j.PasskeySignedIn():
        return 'PasskeySignedIn';
      case _ip37g5t3.AccountPassword():
        return 'AccountPassword';
      case _i3fad0p6.AccountReset():
        return 'AccountReset';
      case _i91ka1it.AccountResetKind():
        return 'AccountResetKind';
      case _icpzuvvi.Authenticator():
        return 'Authenticator';
      case _iv7tra7v.AuthenticatorEnrolment():
        return 'AuthenticatorEnrolment';
      case _ix1u7hdq.DeletionProof():
        return 'DeletionProof';
      case _iehtx95q.KeyProofChallenge():
        return 'KeyProofChallenge';
      case _itvvd6m6.NewPassword():
        return 'NewPassword';
      case _i5f4sdg4.OwnerProof():
        return 'OwnerProof';
      case _iuxisac7.PasswordChallenge():
        return 'PasswordChallenge';
      case _izp492e5.PasswordCosts():
        return 'PasswordCosts';
      case _ionb75gc.PasswordProof():
        return 'PasswordProof';
      case _ibfrwdhm.PasswordRefusal():
        return 'PasswordRefusal';
      case _i4froq5y.PasswordRefusedException():
        return 'PasswordRefusedException';
      case _igpggy1y.PasswordSetup():
        return 'PasswordSetup';
      case _ipk7gvzy.PasswordSignedIn():
        return 'PasswordSignedIn';
      case _iart5x0c.RecoveryCode():
        return 'RecoveryCode';
      case _i3y6qzi3.ResetPending():
        return 'ResetPending';
      case _i9cg650q.SecondFactorFailures():
        return 'SecondFactorFailures';
      case _i4ivswjj.SecondFactorPath():
        return 'SecondFactorPath';
      case _iqr11ieo.SessionCodeFailures():
        return 'SessionCodeFailures';
      case _i9rg59hu.SignInChallenge():
        return 'SignInChallenge';
      case _izijxzng.SignInChallengePurpose():
        return 'SignInChallengePurpose';
      case _i4d44ram.TotpAuthenticator():
        return 'TotpAuthenticator';
      case _i6v10ugm.WrappedKeys():
        return 'WrappedKeys';
      case _ia5j8fch.Profile():
        return 'Profile';
      case _iim3hfcf.ProfileNotFoundException():
        return 'ProfileNotFoundException';
      case _i6j6efd1.ProfileRefusal():
        return 'ProfileRefusal';
      case _idvc5e7p.ProfileRefusedException():
        return 'ProfileRefusedException';
      case _ioppe2ep.PublicProfile():
        return 'PublicProfile';
      case _i45en6qf.ChangeNotice():
        return 'ChangeNotice';
      case _ikb849fd.PushAddress():
        return 'PushAddress';
      case _isml20qq.PushAddressRefusal():
        return 'PushAddressRefusal';
      case _ivsj4stp.PushAddressRefusedException():
        return 'PushAddressRefusedException';
      case _i35rzppj.PushRegistration():
        return 'PushRegistration';
      case _ilfbbxks.PushTransport():
        return 'PushTransport';
      case _ieyabqih.SpaceChange():
        return 'SpaceChange';
      case _i2lyzpm9.AccountDeletionNotice():
        return 'AccountDeletionNotice';
      case _io5c3tod.SessionsEndedNotice():
        return 'SessionsEndedNotice';
      case _iampeqql.SharedSpace():
        return 'SharedSpace';
      case _i2x2lml3.SharedSpaceEmailInvitation():
        return 'SharedSpaceEmailInvitation';
      case _i1rvc02f.SharedSpaceInfo():
        return 'SharedSpaceInfo';
      case _i7h4we7t.SharedSpaceInvitation():
        return 'SharedSpaceInvitation';
      case _i2jnh001.SharedSpaceInvitationInfo():
        return 'SharedSpaceInvitationInfo';
      case _if1ehrh0.SharedSpaceJoinPreview():
        return 'SharedSpaceJoinPreview';
      case _i9bjihm2.SharedSpaceKey():
        return 'SharedSpaceKey';
      case _imxqlbwp.SharedSpaceKeyNeed():
        return 'SharedSpaceKeyNeed';
      case _iw7ixstr.SharedSpaceMember():
        return 'SharedSpaceMember';
      case _iz8z2oju.SharedSpaceMemberInfo():
        return 'SharedSpaceMemberInfo';
      case _iqkqjhh4.SharedSpaceMemberKeys():
        return 'SharedSpaceMemberKeys';
      case _ixm56fil.SharedSpaceNotFoundException():
        return 'SharedSpaceNotFoundException';
      case _irg3s7i7.SharedSpaceRefusal():
        return 'SharedSpaceRefusal';
      case _iooym5cy.SharedSpaceRefusedException():
        return 'SharedSpaceRefusedException';
      case _i2fude1g.SharedSpaceRole():
        return 'SharedSpaceRole';
      case _ifx6y5sl.SharedSpaceSealedKey():
        return 'SharedSpaceSealedKey';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'AccountWaitingException') {
      return deserialize<_ija8zqhs.AccountWaitingException>(data['data']);
    }
    if (dataClassName == 'SignUpMode') {
      return deserialize<_iws42x5t.SignUpMode>(data['data']);
    }
    if (dataClassName == 'SignUpRefusal') {
      return deserialize<_i3fmyy9u.SignUpRefusal>(data['data']);
    }
    if (dataClassName == 'SignUpRefusedException') {
      return deserialize<_ihsvd1xl.SignUpRefusedException>(data['data']);
    }
    if (dataClassName == 'WaitingAccount') {
      return deserialize<_ixdg8s66.WaitingAccount>(data['data']);
    }
    if (dataClassName == 'WaitingPass') {
      return deserialize<_ixo5pwsy.WaitingPass>(data['data']);
    }
    if (dataClassName == 'WaitingState') {
      return deserialize<_ia0s7l9v.WaitingState>(data['data']);
    }
    if (dataClassName == 'AgentAccount') {
      return deserialize<_i2mgufl3.AgentAccount>(data['data']);
    }
    if (dataClassName == 'AgentInfo') {
      return deserialize<_it87j9ex.AgentInfo>(data['data']);
    }
    if (dataClassName == 'AgentMade') {
      return deserialize<_i4fdujfq.AgentMade>(data['data']);
    }
    if (dataClassName == 'AgentRefusal') {
      return deserialize<_i4y2xtqd.AgentRefusal>(data['data']);
    }
    if (dataClassName == 'AgentRefusedException') {
      return deserialize<_iuwiiyy0.AgentRefusedException>(data['data']);
    }
    if (dataClassName == 'AgentToken') {
      return deserialize<_i1i7snyl.AgentToken>(data['data']);
    }
    if (dataClassName == 'AssistantAnswer') {
      return deserialize<_i4xvagvh.AssistantAnswer>(data['data']);
    }
    if (dataClassName == 'AssistantBudget') {
      return deserialize<_isumylu5.AssistantBudget>(data['data']);
    }
    if (dataClassName == 'AssistantEffort') {
      return deserialize<_iy0r1pfb.AssistantEffort>(data['data']);
    }
    if (dataClassName == 'AssistantFigures') {
      return deserialize<_igpui1ur.AssistantFigures>(data['data']);
    }
    if (dataClassName == 'AssistantGrant') {
      return deserialize<_ivp436pr.AssistantGrant>(data['data']);
    }
    if (dataClassName == 'AssistantGranted') {
      return deserialize<_iask2wp0.AssistantGranted>(data['data']);
    }
    if (dataClassName == 'AssistantGrantee') {
      return deserialize<_iv98w8yz.AssistantGrantee>(data['data']);
    }
    if (dataClassName == 'AssistantInfo') {
      return deserialize<_icgnmpgo.AssistantInfo>(data['data']);
    }
    if (dataClassName == 'AssistantLimits') {
      return deserialize<_izf9yrqz.AssistantLimits>(data['data']);
    }
    if (dataClassName == 'AssistantMessage') {
      return deserialize<_ix3wp1gt.AssistantMessage>(data['data']);
    }
    if (dataClassName == 'AssistantMonthFigures') {
      return deserialize<_iwtv7nqb.AssistantMonthFigures>(data['data']);
    }
    if (dataClassName == 'AssistantOffer') {
      return deserialize<_ixkxcfp6.AssistantOffer>(data['data']);
    }
    if (dataClassName == 'AssistantPart') {
      return deserialize<_ikru952l.AssistantPart>(data['data']);
    }
    if (dataClassName == 'AssistantPartKind') {
      return deserialize<_it9dcs38.AssistantPartKind>(data['data']);
    }
    if (dataClassName == 'AssistantQuestion') {
      return deserialize<_iire53ja.AssistantQuestion>(data['data']);
    }
    if (dataClassName == 'AssistantRefusal') {
      return deserialize<_igjphlc0.AssistantRefusal>(data['data']);
    }
    if (dataClassName == 'AssistantRefusedException') {
      return deserialize<_isesir8y.AssistantRefusedException>(data['data']);
    }
    if (dataClassName == 'AssistantRole') {
      return deserialize<_i03wxav7.AssistantRole>(data['data']);
    }
    if (dataClassName == 'AssistantStop') {
      return deserialize<_iar7xpcj.AssistantStop>(data['data']);
    }
    if (dataClassName == 'AssistantTool') {
      return deserialize<_ipg2scd3.AssistantTool>(data['data']);
    }
    if (dataClassName == 'AssistantUse') {
      return deserialize<_i1y5mek2.AssistantUse>(data['data']);
    }
    if (dataClassName == 'AssistantsOffered') {
      return deserialize<_iaf7r0va.AssistantsOffered>(data['data']);
    }
    if (dataClassName == 'AssistantsSetUp') {
      return deserialize<_i9n90xnx.AssistantsSetUp>(data['data']);
    }
    if (dataClassName == 'EmailCodePurpose') {
      return deserialize<_ifpka2on.EmailCodePurpose>(data['data']);
    }
    if (dataClassName == 'EmailCodeRequest') {
      return deserialize<_iqxum1j8.EmailCodeRequest>(data['data']);
    }
    if (dataClassName == 'EmailIdentity') {
      return deserialize<_id1dpd4g.EmailIdentity>(data['data']);
    }
    if (dataClassName == 'EmailSignInRefusal') {
      return deserialize<_ieyvcag1.EmailSignInRefusal>(data['data']);
    }
    if (dataClassName == 'EmailSignInRefusedException') {
      return deserialize<_iztfgag5.EmailSignInRefusedException>(data['data']);
    }
    if (dataClassName == 'SignInWays') {
      return deserialize<_ie6tbh85.SignInWays>(data['data']);
    }
    if (dataClassName == 'FileAllowance') {
      return deserialize<_ieulzhzs.FileAllowance>(data['data']);
    }
    if (dataClassName == 'FileLimitExceededException') {
      return deserialize<_iaz1i85g.FileLimitExceededException>(data['data']);
    }
    if (dataClassName == 'FileUsage') {
      return deserialize<_i45yjkiy.FileUsage>(data['data']);
    }
    if (dataClassName == 'StoredFileNotFoundException') {
      return deserialize<_i8o9pcsj.StoredFileNotFoundException>(data['data']);
    }
    if (dataClassName == 'InstanceBasics') {
      return deserialize<_i8jixqx6.InstanceBasics>(data['data']);
    }
    if (dataClassName == 'AccountPublicKeys') {
      return deserialize<_iiomvou1.AccountPublicKeys>(data['data']);
    }
    if (dataClassName == 'AccountOverview') {
      return deserialize<_i80faifx.AccountOverview>(data['data']);
    }
    if (dataClassName == 'OperatorCounts') {
      return deserialize<_ipa83975.OperatorCounts>(data['data']);
    }
    if (dataClassName == 'OperatorRefusal') {
      return deserialize<_i3wnysru.OperatorRefusal>(data['data']);
    }
    if (dataClassName == 'OperatorRefusedException') {
      return deserialize<_iicg8rjf.OperatorRefusedException>(data['data']);
    }
    if (dataClassName == 'AccountPasskey') {
      return deserialize<_id1d14xt.AccountPasskey>(data['data']);
    }
    if (dataClassName == 'Passkey') {
      return deserialize<_isoytyeu.Passkey>(data['data']);
    }
    if (dataClassName == 'PasskeyCeremony') {
      return deserialize<_i20dqe6q.PasskeyCeremony>(data['data']);
    }
    if (dataClassName == 'PasskeyOptions') {
      return deserialize<_i87408qf.PasskeyOptions>(data['data']);
    }
    if (dataClassName == 'PasskeyProof') {
      return deserialize<_if29xyy2.PasskeyProof>(data['data']);
    }
    if (dataClassName == 'PasskeyRelyingParty') {
      return deserialize<_itwqueaf.PasskeyRelyingParty>(data['data']);
    }
    if (dataClassName == 'PasskeySignedIn') {
      return deserialize<_ic6jna4j.PasskeySignedIn>(data['data']);
    }
    if (dataClassName == 'AccountPassword') {
      return deserialize<_ip37g5t3.AccountPassword>(data['data']);
    }
    if (dataClassName == 'AccountReset') {
      return deserialize<_i3fad0p6.AccountReset>(data['data']);
    }
    if (dataClassName == 'AccountResetKind') {
      return deserialize<_i91ka1it.AccountResetKind>(data['data']);
    }
    if (dataClassName == 'Authenticator') {
      return deserialize<_icpzuvvi.Authenticator>(data['data']);
    }
    if (dataClassName == 'AuthenticatorEnrolment') {
      return deserialize<_iv7tra7v.AuthenticatorEnrolment>(data['data']);
    }
    if (dataClassName == 'DeletionProof') {
      return deserialize<_ix1u7hdq.DeletionProof>(data['data']);
    }
    if (dataClassName == 'KeyProofChallenge') {
      return deserialize<_iehtx95q.KeyProofChallenge>(data['data']);
    }
    if (dataClassName == 'NewPassword') {
      return deserialize<_itvvd6m6.NewPassword>(data['data']);
    }
    if (dataClassName == 'OwnerProof') {
      return deserialize<_i5f4sdg4.OwnerProof>(data['data']);
    }
    if (dataClassName == 'PasswordChallenge') {
      return deserialize<_iuxisac7.PasswordChallenge>(data['data']);
    }
    if (dataClassName == 'PasswordCosts') {
      return deserialize<_izp492e5.PasswordCosts>(data['data']);
    }
    if (dataClassName == 'PasswordProof') {
      return deserialize<_ionb75gc.PasswordProof>(data['data']);
    }
    if (dataClassName == 'PasswordRefusal') {
      return deserialize<_ibfrwdhm.PasswordRefusal>(data['data']);
    }
    if (dataClassName == 'PasswordRefusedException') {
      return deserialize<_i4froq5y.PasswordRefusedException>(data['data']);
    }
    if (dataClassName == 'PasswordSetup') {
      return deserialize<_igpggy1y.PasswordSetup>(data['data']);
    }
    if (dataClassName == 'PasswordSignedIn') {
      return deserialize<_ipk7gvzy.PasswordSignedIn>(data['data']);
    }
    if (dataClassName == 'RecoveryCode') {
      return deserialize<_iart5x0c.RecoveryCode>(data['data']);
    }
    if (dataClassName == 'ResetPending') {
      return deserialize<_i3y6qzi3.ResetPending>(data['data']);
    }
    if (dataClassName == 'SecondFactorFailures') {
      return deserialize<_i9cg650q.SecondFactorFailures>(data['data']);
    }
    if (dataClassName == 'SecondFactorPath') {
      return deserialize<_i4ivswjj.SecondFactorPath>(data['data']);
    }
    if (dataClassName == 'SessionCodeFailures') {
      return deserialize<_iqr11ieo.SessionCodeFailures>(data['data']);
    }
    if (dataClassName == 'SignInChallenge') {
      return deserialize<_i9rg59hu.SignInChallenge>(data['data']);
    }
    if (dataClassName == 'SignInChallengePurpose') {
      return deserialize<_izijxzng.SignInChallengePurpose>(data['data']);
    }
    if (dataClassName == 'TotpAuthenticator') {
      return deserialize<_i4d44ram.TotpAuthenticator>(data['data']);
    }
    if (dataClassName == 'WrappedKeys') {
      return deserialize<_i6v10ugm.WrappedKeys>(data['data']);
    }
    if (dataClassName == 'Profile') {
      return deserialize<_ia5j8fch.Profile>(data['data']);
    }
    if (dataClassName == 'ProfileNotFoundException') {
      return deserialize<_iim3hfcf.ProfileNotFoundException>(data['data']);
    }
    if (dataClassName == 'ProfileRefusal') {
      return deserialize<_i6j6efd1.ProfileRefusal>(data['data']);
    }
    if (dataClassName == 'ProfileRefusedException') {
      return deserialize<_idvc5e7p.ProfileRefusedException>(data['data']);
    }
    if (dataClassName == 'PublicProfile') {
      return deserialize<_ioppe2ep.PublicProfile>(data['data']);
    }
    if (dataClassName == 'ChangeNotice') {
      return deserialize<_i45en6qf.ChangeNotice>(data['data']);
    }
    if (dataClassName == 'PushAddress') {
      return deserialize<_ikb849fd.PushAddress>(data['data']);
    }
    if (dataClassName == 'PushAddressRefusal') {
      return deserialize<_isml20qq.PushAddressRefusal>(data['data']);
    }
    if (dataClassName == 'PushAddressRefusedException') {
      return deserialize<_ivsj4stp.PushAddressRefusedException>(data['data']);
    }
    if (dataClassName == 'PushRegistration') {
      return deserialize<_i35rzppj.PushRegistration>(data['data']);
    }
    if (dataClassName == 'PushTransport') {
      return deserialize<_ilfbbxks.PushTransport>(data['data']);
    }
    if (dataClassName == 'SpaceChange') {
      return deserialize<_ieyabqih.SpaceChange>(data['data']);
    }
    if (dataClassName == 'AccountDeletionNotice') {
      return deserialize<_i2lyzpm9.AccountDeletionNotice>(data['data']);
    }
    if (dataClassName == 'SessionsEndedNotice') {
      return deserialize<_io5c3tod.SessionsEndedNotice>(data['data']);
    }
    if (dataClassName == 'SharedSpace') {
      return deserialize<_iampeqql.SharedSpace>(data['data']);
    }
    if (dataClassName == 'SharedSpaceEmailInvitation') {
      return deserialize<_i2x2lml3.SharedSpaceEmailInvitation>(data['data']);
    }
    if (dataClassName == 'SharedSpaceInfo') {
      return deserialize<_i1rvc02f.SharedSpaceInfo>(data['data']);
    }
    if (dataClassName == 'SharedSpaceInvitation') {
      return deserialize<_i7h4we7t.SharedSpaceInvitation>(data['data']);
    }
    if (dataClassName == 'SharedSpaceInvitationInfo') {
      return deserialize<_i2jnh001.SharedSpaceInvitationInfo>(data['data']);
    }
    if (dataClassName == 'SharedSpaceJoinPreview') {
      return deserialize<_if1ehrh0.SharedSpaceJoinPreview>(data['data']);
    }
    if (dataClassName == 'SharedSpaceKey') {
      return deserialize<_i9bjihm2.SharedSpaceKey>(data['data']);
    }
    if (dataClassName == 'SharedSpaceKeyNeed') {
      return deserialize<_imxqlbwp.SharedSpaceKeyNeed>(data['data']);
    }
    if (dataClassName == 'SharedSpaceMember') {
      return deserialize<_iw7ixstr.SharedSpaceMember>(data['data']);
    }
    if (dataClassName == 'SharedSpaceMemberInfo') {
      return deserialize<_iz8z2oju.SharedSpaceMemberInfo>(data['data']);
    }
    if (dataClassName == 'SharedSpaceMemberKeys') {
      return deserialize<_iqkqjhh4.SharedSpaceMemberKeys>(data['data']);
    }
    if (dataClassName == 'SharedSpaceNotFoundException') {
      return deserialize<_ixm56fil.SharedSpaceNotFoundException>(data['data']);
    }
    if (dataClassName == 'SharedSpaceRefusal') {
      return deserialize<_irg3s7i7.SharedSpaceRefusal>(data['data']);
    }
    if (dataClassName == 'SharedSpaceRefusedException') {
      return deserialize<_iooym5cy.SharedSpaceRefusedException>(data['data']);
    }
    if (dataClassName == 'SharedSpaceRole') {
      return deserialize<_i2fude1g.SharedSpaceRole>(data['data']);
    }
    if (dataClassName == 'SharedSpaceSealedKey') {
      return deserialize<_ifx6y5sl.SharedSpaceSealedKey>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  @override
  Object? dynamicFieldToJson(
    Object? object, {
    bool forProtocol = false,
  }) {
    if ((object is List || object is Set || object is Map) ||
        getClassNameForObject(object) != null) {
      return super.dynamicFieldToJson(object, forProtocol: forProtocol);
    }
    for (final protocol in _hostProtocols) {
      final className = protocol.getClassNameForObject(object);
      if (className == null) continue;
      final host = protocol.getModuleName();
      final wrapped = {
        'className': className.contains('.') ? className : '$host.$className',
        'data': object,
      };
      return forProtocol
          ? _is.SerializationManager.toEncodableForProtocol(wrapped)
          : _is.SerializationManager.toEncodable(wrapped);
    }
    return super.dynamicFieldToJson(object, forProtocol: forProtocol);
  }

  @override
  dynamic deserializeDynamicFieldValue(Object? value) {
    if (value == null) return null;
    if (value is! Map<String, dynamic> || value['className'] is! String) {
      throw FormatException(
        'Dynamic fields are encoded as a Map with className and data, but got '
        '${value.runtimeType} instead.',
      );
    }
    final className = value['className'] as String;
    for (final protocol in _hostProtocols) {
      final host = protocol.getModuleName();
      final hostPrefix = '$host.';
      if (className.startsWith(hostPrefix)) {
        final strippedClassName = className.substring(hostPrefix.length);
        if (strippedClassName.contains('.')) {
          throw FormatException(
            'Dynamic field className must not use multiple prefixes: $className',
          );
        }
        final hostData = Map<String, dynamic>.from(value);
        hostData['className'] = strippedClassName;
        return protocol.deserializeByClassName(hostData);
      }
    }
    if (className.contains('.')) {
      for (final protocol in _hostProtocols) {
        try {
          return protocol.deserializeByClassName(value);
        } on _is.DeserializationClassNameNotFoundException catch (_) {}
      }
    }
    return deserializeByClassName(value);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _ixdg8s66.WaitingAccount:
        return _ixdg8s66.WaitingAccount.t;
      case _ixo5pwsy.WaitingPass:
        return _ixo5pwsy.WaitingPass.t;
      case _i2mgufl3.AgentAccount:
        return _i2mgufl3.AgentAccount.t;
      case _i1i7snyl.AgentToken:
        return _i1i7snyl.AgentToken.t;
      case _isumylu5.AssistantBudget:
        return _isumylu5.AssistantBudget.t;
      case _igpui1ur.AssistantFigures:
        return _igpui1ur.AssistantFigures.t;
      case _ivp436pr.AssistantGrant:
        return _ivp436pr.AssistantGrant.t;
      case _iqxum1j8.EmailCodeRequest:
        return _iqxum1j8.EmailCodeRequest.t;
      case _id1dpd4g.EmailIdentity:
        return _id1dpd4g.EmailIdentity.t;
      case _ieulzhzs.FileAllowance:
        return _ieulzhzs.FileAllowance.t;
      case _id1d14xt.AccountPasskey:
        return _id1d14xt.AccountPasskey.t;
      case _i20dqe6q.PasskeyCeremony:
        return _i20dqe6q.PasskeyCeremony.t;
      case _ip37g5t3.AccountPassword:
        return _ip37g5t3.AccountPassword.t;
      case _i3fad0p6.AccountReset:
        return _i3fad0p6.AccountReset.t;
      case _iart5x0c.RecoveryCode:
        return _iart5x0c.RecoveryCode.t;
      case _i9cg650q.SecondFactorFailures:
        return _i9cg650q.SecondFactorFailures.t;
      case _iqr11ieo.SessionCodeFailures:
        return _iqr11ieo.SessionCodeFailures.t;
      case _i9rg59hu.SignInChallenge:
        return _i9rg59hu.SignInChallenge.t;
      case _i4d44ram.TotpAuthenticator:
        return _i4d44ram.TotpAuthenticator.t;
      case _ioppe2ep.PublicProfile:
        return _ioppe2ep.PublicProfile.t;
      case _ikb849fd.PushAddress:
        return _ikb849fd.PushAddress.t;
      case _i2lyzpm9.AccountDeletionNotice:
        return _i2lyzpm9.AccountDeletionNotice.t;
      case _io5c3tod.SessionsEndedNotice:
        return _io5c3tod.SessionsEndedNotice.t;
      case _iampeqql.SharedSpace:
        return _iampeqql.SharedSpace.t;
      case _i2x2lml3.SharedSpaceEmailInvitation:
        return _i2x2lml3.SharedSpaceEmailInvitation.t;
      case _i7h4we7t.SharedSpaceInvitation:
        return _i7h4we7t.SharedSpaceInvitation.t;
      case _i9bjihm2.SharedSpaceKey:
        return _i9bjihm2.SharedSpaceKey.t;
      case _iw7ixstr.SharedSpaceMember:
        return _iw7ixstr.SharedSpaceMember.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_base';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
