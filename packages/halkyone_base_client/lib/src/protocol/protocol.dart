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
import 'package:halkyone_base_client/src/protocol/agent/agent_info.dart'
    as _i549yq9s;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_grantee.dart'
    as _i84pze9y;
import 'package:halkyone_base_client/src/protocol/assistant/assistant_month_figures.dart'
    as _ibl95v0u;
import 'package:halkyone_base_client/src/protocol/operator/account_overview.dart'
    as _ichpfwve;
import 'package:halkyone_base_client/src/protocol/passkey/passkey.dart'
    as _i8uub386;
import 'package:halkyone_base_client/src/protocol/password/authenticator.dart'
    as _i1n4ydoc;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_info.dart'
    as _iwuehksv;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_invitation_info.dart'
    as _iublmone;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_key_need.dart'
    as _i8g6rhs5;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_member_info.dart'
    as _i3m85066;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_member_keys.dart'
    as _ipffm0fn;
import 'package:halkyone_base_client/src/protocol/shared_space/shared_space_sealed_key.dart'
    as _iw2jzwd9;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import 'admission/account_waiting_exception.dart' as _ija8zqhs;
import 'admission/sign_up_mode.dart' as _iws42x5t;
import 'admission/sign_up_refusal.dart' as _i3fmyy9u;
import 'admission/sign_up_refused_exception.dart' as _ihsvd1xl;
import 'admission/waiting_state.dart' as _ia0s7l9v;
import 'agent/agent_info.dart' as _it87j9ex;
import 'agent/agent_made.dart' as _i4fdujfq;
import 'agent/agent_refusal.dart' as _i4y2xtqd;
import 'agent/agent_refused_exception.dart' as _iuwiiyy0;
import 'assistant/assistant_answer.dart' as _i4xvagvh;
import 'assistant/assistant_effort.dart' as _iy0r1pfb;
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
import 'auth/email_sign_in_refusal.dart' as _ieyvcag1;
import 'auth/email_sign_in_refused_exception.dart' as _iztfgag5;
import 'auth/sign_in_ways.dart' as _ie6tbh85;
import 'files/file_allowance.dart' as _ieulzhzs;
import 'files/file_limit_exceeded_exception.dart' as _iaz1i85g;
import 'files/file_usage.dart' as _i45yjkiy;
import 'files/stored_file_not_found_exception.dart' as _i8o9pcsj;
import 'instance/instance_basics.dart' as _i8jixqx6;
import 'operator/account_overview.dart' as _i80faifx;
import 'operator/operator_counts.dart' as _ipa83975;
import 'operator/operator_refusal.dart' as _i3wnysru;
import 'operator/operator_refused_exception.dart' as _iicg8rjf;
import 'passkey/passkey.dart' as _isoytyeu;
import 'passkey/passkey_options.dart' as _i87408qf;
import 'passkey/passkey_signed_in.dart' as _ic6jna4j;
import 'password/account_reset_kind.dart' as _i91ka1it;
import 'password/authenticator.dart' as _icpzuvvi;
import 'password/authenticator_enrolment.dart' as _iv7tra7v;
import 'password/deletion_proof.dart' as _ix1u7hdq;
import 'password/key_proof_challenge.dart' as _iehtx95q;
import 'password/new_password.dart' as _itvvd6m6;
import 'password/owner_proof.dart' as _i5f4sdg4;
import 'password/password_challenge.dart' as _iuxisac7;
import 'password/password_costs.dart' as _izp492e5;
import 'password/password_refusal.dart' as _ibfrwdhm;
import 'password/password_refused_exception.dart' as _i4froq5y;
import 'password/password_setup.dart' as _igpggy1y;
import 'password/password_signed_in.dart' as _ipk7gvzy;
import 'password/reset_pending.dart' as _i3y6qzi3;
import 'password/second_factor_path.dart' as _i4ivswjj;
import 'password/sign_in_challenge_purpose.dart' as _izijxzng;
import 'password/wrapped_keys.dart' as _i6v10ugm;
import 'profile/profile.dart' as _ia5j8fch;
import 'profile/profile_not_found_exception.dart' as _iim3hfcf;
import 'profile/profile_refusal.dart' as _i6j6efd1;
import 'profile/profile_refused_exception.dart' as _idvc5e7p;
import 'push/change_notice.dart' as _i45en6qf;
import 'push/push_address_refusal.dart' as _isml20qq;
import 'push/push_address_refused_exception.dart' as _ivsj4stp;
import 'push/push_registration.dart' as _i35rzppj;
import 'push/push_transport.dart' as _ilfbbxks;
import 'shared_space/shared_space_info.dart' as _i1rvc02f;
import 'shared_space/shared_space_invitation_info.dart' as _i2jnh001;
import 'shared_space/shared_space_join_preview.dart' as _if1ehrh0;
import 'shared_space/shared_space_key_need.dart' as _imxqlbwp;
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
export 'admission/waiting_state.dart';
export 'agent/agent_info.dart';
export 'agent/agent_made.dart';
export 'agent/agent_refusal.dart';
export 'agent/agent_refused_exception.dart';
export 'assistant/assistant_answer.dart';
export 'assistant/assistant_effort.dart';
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
export 'auth/email_sign_in_refusal.dart';
export 'auth/email_sign_in_refused_exception.dart';
export 'auth/sign_in_ways.dart';
export 'files/file_allowance.dart';
export 'files/file_limit_exceeded_exception.dart';
export 'files/file_usage.dart';
export 'files/stored_file_not_found_exception.dart';
export 'instance/instance_basics.dart';
export 'operator/account_overview.dart';
export 'operator/operator_counts.dart';
export 'operator/operator_refusal.dart';
export 'operator/operator_refused_exception.dart';
export 'passkey/passkey.dart';
export 'passkey/passkey_options.dart';
export 'passkey/passkey_signed_in.dart';
export 'password/account_reset_kind.dart';
export 'password/authenticator.dart';
export 'password/authenticator_enrolment.dart';
export 'password/deletion_proof.dart';
export 'password/key_proof_challenge.dart';
export 'password/new_password.dart';
export 'password/owner_proof.dart';
export 'password/password_challenge.dart';
export 'password/password_costs.dart';
export 'password/password_refusal.dart';
export 'password/password_refused_exception.dart';
export 'password/password_setup.dart';
export 'password/password_signed_in.dart';
export 'password/reset_pending.dart';
export 'password/second_factor_path.dart';
export 'password/sign_in_challenge_purpose.dart';
export 'password/wrapped_keys.dart';
export 'profile/profile.dart';
export 'profile/profile_not_found_exception.dart';
export 'profile/profile_refusal.dart';
export 'profile/profile_refused_exception.dart';
export 'push/change_notice.dart';
export 'push/push_address_refusal.dart';
export 'push/push_address_refused_exception.dart';
export 'push/push_registration.dart';
export 'push/push_transport.dart';
export 'shared_space/shared_space_info.dart';
export 'shared_space/shared_space_invitation_info.dart';
export 'shared_space/shared_space_join_preview.dart';
export 'shared_space/shared_space_key_need.dart';
export 'shared_space/shared_space_member_info.dart';
export 'shared_space/shared_space_member_keys.dart';
export 'shared_space/shared_space_not_found_exception.dart';
export 'shared_space/shared_space_refusal.dart';
export 'shared_space/shared_space_refused_exception.dart';
export 'shared_space/shared_space_role.dart';
export 'shared_space/shared_space_sealed_key.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  final Set<_isc.SerializationManager> _hostProtocols = {};

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_ija8zqhs.AccountWaitingException>,
          _isc.getType<_iws42x5t.SignUpMode>,
          _isc.getType<_i3fmyy9u.SignUpRefusal>,
          _isc.getType<_ihsvd1xl.SignUpRefusedException>,
          _isc.getType<_ia0s7l9v.WaitingState>,
          _isc.getType<_it87j9ex.AgentInfo>,
          _isc.getType<_i4fdujfq.AgentMade>,
          _isc.getType<_i4y2xtqd.AgentRefusal>,
          _isc.getType<_iuwiiyy0.AgentRefusedException>,
          _isc.getType<_i4xvagvh.AssistantAnswer>,
          _isc.getType<_iy0r1pfb.AssistantEffort>,
          _isc.getType<_iask2wp0.AssistantGranted>,
          _isc.getType<_iv98w8yz.AssistantGrantee>,
          _isc.getType<_icgnmpgo.AssistantInfo>,
          _isc.getType<_izf9yrqz.AssistantLimits>,
          _isc.getType<_ix3wp1gt.AssistantMessage>,
          _isc.getType<_iwtv7nqb.AssistantMonthFigures>,
          _isc.getType<_ixkxcfp6.AssistantOffer>,
          _isc.getType<_ikru952l.AssistantPart>,
          _isc.getType<_it9dcs38.AssistantPartKind>,
          _isc.getType<_iire53ja.AssistantQuestion>,
          _isc.getType<_igjphlc0.AssistantRefusal>,
          _isc.getType<_isesir8y.AssistantRefusedException>,
          _isc.getType<_i03wxav7.AssistantRole>,
          _isc.getType<_iar7xpcj.AssistantStop>,
          _isc.getType<_ipg2scd3.AssistantTool>,
          _isc.getType<_i1y5mek2.AssistantUse>,
          _isc.getType<_iaf7r0va.AssistantsOffered>,
          _isc.getType<_i9n90xnx.AssistantsSetUp>,
          _isc.getType<_ifpka2on.EmailCodePurpose>,
          _isc.getType<_ieyvcag1.EmailSignInRefusal>,
          _isc.getType<_iztfgag5.EmailSignInRefusedException>,
          _isc.getType<_ie6tbh85.SignInWays>,
          _isc.getType<_ieulzhzs.FileAllowance>,
          _isc.getType<_iaz1i85g.FileLimitExceededException>,
          _isc.getType<_i45yjkiy.FileUsage>,
          _isc.getType<_i8o9pcsj.StoredFileNotFoundException>,
          _isc.getType<_i8jixqx6.InstanceBasics>,
          _isc.getType<_i80faifx.AccountOverview>,
          _isc.getType<_ipa83975.OperatorCounts>,
          _isc.getType<_i3wnysru.OperatorRefusal>,
          _isc.getType<_iicg8rjf.OperatorRefusedException>,
          _isc.getType<_isoytyeu.Passkey>,
          _isc.getType<_i87408qf.PasskeyOptions>,
          _isc.getType<_ic6jna4j.PasskeySignedIn>,
          _isc.getType<_i91ka1it.AccountResetKind>,
          _isc.getType<_icpzuvvi.Authenticator>,
          _isc.getType<_iv7tra7v.AuthenticatorEnrolment>,
          _isc.getType<_ix1u7hdq.DeletionProof>,
          _isc.getType<_iehtx95q.KeyProofChallenge>,
          _isc.getType<_itvvd6m6.NewPassword>,
          _isc.getType<_i5f4sdg4.OwnerProof>,
          _isc.getType<_iuxisac7.PasswordChallenge>,
          _isc.getType<_izp492e5.PasswordCosts>,
          _isc.getType<_ibfrwdhm.PasswordRefusal>,
          _isc.getType<_i4froq5y.PasswordRefusedException>,
          _isc.getType<_igpggy1y.PasswordSetup>,
          _isc.getType<_ipk7gvzy.PasswordSignedIn>,
          _isc.getType<_i3y6qzi3.ResetPending>,
          _isc.getType<_i4ivswjj.SecondFactorPath>,
          _isc.getType<_izijxzng.SignInChallengePurpose>,
          _isc.getType<_i6v10ugm.WrappedKeys>,
          _isc.getType<_ia5j8fch.Profile>,
          _isc.getType<_iim3hfcf.ProfileNotFoundException>,
          _isc.getType<_i6j6efd1.ProfileRefusal>,
          _isc.getType<_idvc5e7p.ProfileRefusedException>,
          _isc.getType<_i45en6qf.ChangeNotice>,
          _isc.getType<_isml20qq.PushAddressRefusal>,
          _isc.getType<_ivsj4stp.PushAddressRefusedException>,
          _isc.getType<_i35rzppj.PushRegistration>,
          _isc.getType<_ilfbbxks.PushTransport>,
          _isc.getType<_i1rvc02f.SharedSpaceInfo>,
          _isc.getType<_i2jnh001.SharedSpaceInvitationInfo>,
          _isc.getType<_if1ehrh0.SharedSpaceJoinPreview>,
          _isc.getType<_imxqlbwp.SharedSpaceKeyNeed>,
          _isc.getType<_iz8z2oju.SharedSpaceMemberInfo>,
          _isc.getType<_iqkqjhh4.SharedSpaceMemberKeys>,
          _isc.getType<_ixm56fil.SharedSpaceNotFoundException>,
          _isc.getType<_irg3s7i7.SharedSpaceRefusal>,
          _isc.getType<_iooym5cy.SharedSpaceRefusedException>,
          _isc.getType<_i2fude1g.SharedSpaceRole>,
          _isc.getType<_ifx6y5sl.SharedSpaceSealedKey>,
          _isc.getType<_ija8zqhs.AccountWaitingException?>,
          _isc.getType<_iws42x5t.SignUpMode?>,
          _isc.getType<_i3fmyy9u.SignUpRefusal?>,
          _isc.getType<_ihsvd1xl.SignUpRefusedException?>,
          _isc.getType<_ia0s7l9v.WaitingState?>,
          _isc.getType<_it87j9ex.AgentInfo?>,
          _isc.getType<_i4fdujfq.AgentMade?>,
          _isc.getType<_i4y2xtqd.AgentRefusal?>,
          _isc.getType<_iuwiiyy0.AgentRefusedException?>,
          _isc.getType<_i4xvagvh.AssistantAnswer?>,
          _isc.getType<_iy0r1pfb.AssistantEffort?>,
          _isc.getType<_iask2wp0.AssistantGranted?>,
          _isc.getType<_iv98w8yz.AssistantGrantee?>,
          _isc.getType<_icgnmpgo.AssistantInfo?>,
          _isc.getType<_izf9yrqz.AssistantLimits?>,
          _isc.getType<_ix3wp1gt.AssistantMessage?>,
          _isc.getType<_iwtv7nqb.AssistantMonthFigures?>,
          _isc.getType<_ixkxcfp6.AssistantOffer?>,
          _isc.getType<_ikru952l.AssistantPart?>,
          _isc.getType<_it9dcs38.AssistantPartKind?>,
          _isc.getType<_iire53ja.AssistantQuestion?>,
          _isc.getType<_igjphlc0.AssistantRefusal?>,
          _isc.getType<_isesir8y.AssistantRefusedException?>,
          _isc.getType<_i03wxav7.AssistantRole?>,
          _isc.getType<_iar7xpcj.AssistantStop?>,
          _isc.getType<_ipg2scd3.AssistantTool?>,
          _isc.getType<_i1y5mek2.AssistantUse?>,
          _isc.getType<_iaf7r0va.AssistantsOffered?>,
          _isc.getType<_i9n90xnx.AssistantsSetUp?>,
          _isc.getType<_ifpka2on.EmailCodePurpose?>,
          _isc.getType<_ieyvcag1.EmailSignInRefusal?>,
          _isc.getType<_iztfgag5.EmailSignInRefusedException?>,
          _isc.getType<_ie6tbh85.SignInWays?>,
          _isc.getType<_ieulzhzs.FileAllowance?>,
          _isc.getType<_iaz1i85g.FileLimitExceededException?>,
          _isc.getType<_i45yjkiy.FileUsage?>,
          _isc.getType<_i8o9pcsj.StoredFileNotFoundException?>,
          _isc.getType<_i8jixqx6.InstanceBasics?>,
          _isc.getType<_i80faifx.AccountOverview?>,
          _isc.getType<_ipa83975.OperatorCounts?>,
          _isc.getType<_i3wnysru.OperatorRefusal?>,
          _isc.getType<_iicg8rjf.OperatorRefusedException?>,
          _isc.getType<_isoytyeu.Passkey?>,
          _isc.getType<_i87408qf.PasskeyOptions?>,
          _isc.getType<_ic6jna4j.PasskeySignedIn?>,
          _isc.getType<_i91ka1it.AccountResetKind?>,
          _isc.getType<_icpzuvvi.Authenticator?>,
          _isc.getType<_iv7tra7v.AuthenticatorEnrolment?>,
          _isc.getType<_ix1u7hdq.DeletionProof?>,
          _isc.getType<_iehtx95q.KeyProofChallenge?>,
          _isc.getType<_itvvd6m6.NewPassword?>,
          _isc.getType<_i5f4sdg4.OwnerProof?>,
          _isc.getType<_iuxisac7.PasswordChallenge?>,
          _isc.getType<_izp492e5.PasswordCosts?>,
          _isc.getType<_ibfrwdhm.PasswordRefusal?>,
          _isc.getType<_i4froq5y.PasswordRefusedException?>,
          _isc.getType<_igpggy1y.PasswordSetup?>,
          _isc.getType<_ipk7gvzy.PasswordSignedIn?>,
          _isc.getType<_i3y6qzi3.ResetPending?>,
          _isc.getType<_i4ivswjj.SecondFactorPath?>,
          _isc.getType<_izijxzng.SignInChallengePurpose?>,
          _isc.getType<_i6v10ugm.WrappedKeys?>,
          _isc.getType<_ia5j8fch.Profile?>,
          _isc.getType<_iim3hfcf.ProfileNotFoundException?>,
          _isc.getType<_i6j6efd1.ProfileRefusal?>,
          _isc.getType<_idvc5e7p.ProfileRefusedException?>,
          _isc.getType<_i45en6qf.ChangeNotice?>,
          _isc.getType<_isml20qq.PushAddressRefusal?>,
          _isc.getType<_ivsj4stp.PushAddressRefusedException?>,
          _isc.getType<_i35rzppj.PushRegistration?>,
          _isc.getType<_ilfbbxks.PushTransport?>,
          _isc.getType<_i1rvc02f.SharedSpaceInfo?>,
          _isc.getType<_i2jnh001.SharedSpaceInvitationInfo?>,
          _isc.getType<_if1ehrh0.SharedSpaceJoinPreview?>,
          _isc.getType<_imxqlbwp.SharedSpaceKeyNeed?>,
          _isc.getType<_iz8z2oju.SharedSpaceMemberInfo?>,
          _isc.getType<_iqkqjhh4.SharedSpaceMemberKeys?>,
          _isc.getType<_ixm56fil.SharedSpaceNotFoundException?>,
          _isc.getType<_irg3s7i7.SharedSpaceRefusal?>,
          _isc.getType<_iooym5cy.SharedSpaceRefusedException?>,
          _isc.getType<_i2fude1g.SharedSpaceRole?>,
          _isc.getType<_ifx6y5sl.SharedSpaceSealedKey?>,
          _isc.getType<List<String>>,
          _isc.getType<List<_iask2wp0.AssistantGranted>>,
          _isc.getType<List<_ikru952l.AssistantPart>>,
          _isc.getType<List<_iy0r1pfb.AssistantEffort>>,
          _isc.getType<List<_ix3wp1gt.AssistantMessage>>,
          _isc.getType<List<_ipg2scd3.AssistantTool>>,
          _isc.getType<List<_ixkxcfp6.AssistantOffer>>,
          _isc.getType<List<_icgnmpgo.AssistantInfo>>,
          _isc.getType<List<String>?>,
          _isc.getType<Set<String>>,
          _isc.getType<List<String>>,
          _isc.getType<List<_i549yq9s.AgentInfo>>,
          _isc.getType<List<_ibl95v0u.AssistantMonthFigures>>,
          _isc.getType<List<_i84pze9y.AssistantGrantee>>,
          _isc.getType<List<_isc.UuidValue>>,
          _isc.getType<List<_ichpfwve.AccountOverview>>,
          _isc.getType<List<_i8uub386.Passkey>>,
          _isc.getType<List<_i1n4ydoc.Authenticator>>,
          _isc.getType<List<_iwuehksv.SharedSpaceInfo>>,
          _isc.getType<List<_i3m85066.SharedSpaceMemberInfo>>,
          _isc.getType<List<_iublmone.SharedSpaceInvitationInfo>>,
          _isc.getType<List<_ipffm0fn.SharedSpaceMemberKeys>>,
          _isc.getType<List<_i8g6rhs5.SharedSpaceKeyNeed>>,
          _isc.getType<List<_iw2jzwd9.SharedSpaceSealedKey>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'AccountWaitingException',
          'SignUpMode',
          'SignUpRefusal',
          'SignUpRefusedException',
          'WaitingState',
          'AgentInfo',
          'AgentMade',
          'AgentRefusal',
          'AgentRefusedException',
          'AssistantAnswer',
          'AssistantEffort',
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
          'EmailSignInRefusal',
          'EmailSignInRefusedException',
          'SignInWays',
          'FileAllowance',
          'FileLimitExceededException',
          'FileUsage',
          'StoredFileNotFoundException',
          'InstanceBasics',
          'AccountOverview',
          'OperatorCounts',
          'OperatorRefusal',
          'OperatorRefusedException',
          'Passkey',
          'PasskeyOptions',
          'PasskeySignedIn',
          'AccountResetKind',
          'Authenticator',
          'AuthenticatorEnrolment',
          'DeletionProof',
          'KeyProofChallenge',
          'NewPassword',
          'OwnerProof',
          'PasswordChallenge',
          'PasswordCosts',
          'PasswordRefusal',
          'PasswordRefusedException',
          'PasswordSetup',
          'PasswordSignedIn',
          'ResetPending',
          'SecondFactorPath',
          'SignInChallengePurpose',
          'WrappedKeys',
          'Profile',
          'ProfileNotFoundException',
          'ProfileRefusal',
          'ProfileRefusedException',
          'ChangeNotice',
          'PushAddressRefusal',
          'PushAddressRefusedException',
          'PushRegistration',
          'PushTransport',
          'SharedSpaceInfo',
          'SharedSpaceInvitationInfo',
          'SharedSpaceJoinPreview',
          'SharedSpaceKeyNeed',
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

  void registerHostProtocol(
    String projectName,
    _isc.SerializationManager protocol,
  ) {
    _hostProtocols.add(protocol);
  }

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.normalizeClassName(
        _isc.ProtocolDeserialization.readClassName(data),
        prefix: 'halkyone_base.',
      );

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = _isc.ProtocolDeserialization.normalizeClassName(
      rawDataClassName,
      prefix: 'halkyone_base.',
    );
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _ia0s7l9v.WaitingState) {
      return _ia0s7l9v.WaitingState.fromJson(data) as T;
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
    if (t == _i4xvagvh.AssistantAnswer) {
      return _i4xvagvh.AssistantAnswer.fromJson(data) as T;
    }
    if (t == _iy0r1pfb.AssistantEffort) {
      return _iy0r1pfb.AssistantEffort.fromJson(data) as T;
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
    if (t == _isoytyeu.Passkey) {
      return _isoytyeu.Passkey.fromJson(data) as T;
    }
    if (t == _i87408qf.PasskeyOptions) {
      return _i87408qf.PasskeyOptions.fromJson(data) as T;
    }
    if (t == _ic6jna4j.PasskeySignedIn) {
      return _ic6jna4j.PasskeySignedIn.fromJson(data) as T;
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
    if (t == _i3y6qzi3.ResetPending) {
      return _i3y6qzi3.ResetPending.fromJson(data) as T;
    }
    if (t == _i4ivswjj.SecondFactorPath) {
      return _i4ivswjj.SecondFactorPath.fromJson(data) as T;
    }
    if (t == _izijxzng.SignInChallengePurpose) {
      return _izijxzng.SignInChallengePurpose.fromJson(data) as T;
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
    if (t == _i45en6qf.ChangeNotice) {
      return _i45en6qf.ChangeNotice.fromJson(data) as T;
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
    if (t == _i1rvc02f.SharedSpaceInfo) {
      return _i1rvc02f.SharedSpaceInfo.fromJson(data) as T;
    }
    if (t == _i2jnh001.SharedSpaceInvitationInfo) {
      return _i2jnh001.SharedSpaceInvitationInfo.fromJson(data) as T;
    }
    if (t == _if1ehrh0.SharedSpaceJoinPreview) {
      return _if1ehrh0.SharedSpaceJoinPreview.fromJson(data) as T;
    }
    if (t == _imxqlbwp.SharedSpaceKeyNeed) {
      return _imxqlbwp.SharedSpaceKeyNeed.fromJson(data) as T;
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
    if (t == _isc.getType<_ija8zqhs.AccountWaitingException?>()) {
      return (data != null
              ? _ija8zqhs.AccountWaitingException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iws42x5t.SignUpMode?>()) {
      return (data != null ? _iws42x5t.SignUpMode.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i3fmyy9u.SignUpRefusal?>()) {
      return (data != null ? _i3fmyy9u.SignUpRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ihsvd1xl.SignUpRefusedException?>()) {
      return (data != null
              ? _ihsvd1xl.SignUpRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ia0s7l9v.WaitingState?>()) {
      return (data != null ? _ia0s7l9v.WaitingState.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_it87j9ex.AgentInfo?>()) {
      return (data != null ? _it87j9ex.AgentInfo.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i4fdujfq.AgentMade?>()) {
      return (data != null ? _i4fdujfq.AgentMade.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i4y2xtqd.AgentRefusal?>()) {
      return (data != null ? _i4y2xtqd.AgentRefusal.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iuwiiyy0.AgentRefusedException?>()) {
      return (data != null
              ? _iuwiiyy0.AgentRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i4xvagvh.AssistantAnswer?>()) {
      return (data != null ? _i4xvagvh.AssistantAnswer.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iy0r1pfb.AssistantEffort?>()) {
      return (data != null ? _iy0r1pfb.AssistantEffort.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iask2wp0.AssistantGranted?>()) {
      return (data != null ? _iask2wp0.AssistantGranted.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iv98w8yz.AssistantGrantee?>()) {
      return (data != null ? _iv98w8yz.AssistantGrantee.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_icgnmpgo.AssistantInfo?>()) {
      return (data != null ? _icgnmpgo.AssistantInfo.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izf9yrqz.AssistantLimits?>()) {
      return (data != null ? _izf9yrqz.AssistantLimits.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ix3wp1gt.AssistantMessage?>()) {
      return (data != null ? _ix3wp1gt.AssistantMessage.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iwtv7nqb.AssistantMonthFigures?>()) {
      return (data != null
              ? _iwtv7nqb.AssistantMonthFigures.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ixkxcfp6.AssistantOffer?>()) {
      return (data != null ? _ixkxcfp6.AssistantOffer.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ikru952l.AssistantPart?>()) {
      return (data != null ? _ikru952l.AssistantPart.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_it9dcs38.AssistantPartKind?>()) {
      return (data != null ? _it9dcs38.AssistantPartKind.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iire53ja.AssistantQuestion?>()) {
      return (data != null ? _iire53ja.AssistantQuestion.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_igjphlc0.AssistantRefusal?>()) {
      return (data != null ? _igjphlc0.AssistantRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_isesir8y.AssistantRefusedException?>()) {
      return (data != null
              ? _isesir8y.AssistantRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i03wxav7.AssistantRole?>()) {
      return (data != null ? _i03wxav7.AssistantRole.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iar7xpcj.AssistantStop?>()) {
      return (data != null ? _iar7xpcj.AssistantStop.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ipg2scd3.AssistantTool?>()) {
      return (data != null ? _ipg2scd3.AssistantTool.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1y5mek2.AssistantUse?>()) {
      return (data != null ? _i1y5mek2.AssistantUse.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iaf7r0va.AssistantsOffered?>()) {
      return (data != null ? _iaf7r0va.AssistantsOffered.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i9n90xnx.AssistantsSetUp?>()) {
      return (data != null ? _i9n90xnx.AssistantsSetUp.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ifpka2on.EmailCodePurpose?>()) {
      return (data != null ? _ifpka2on.EmailCodePurpose.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ieyvcag1.EmailSignInRefusal?>()) {
      return (data != null ? _ieyvcag1.EmailSignInRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iztfgag5.EmailSignInRefusedException?>()) {
      return (data != null
              ? _iztfgag5.EmailSignInRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ie6tbh85.SignInWays?>()) {
      return (data != null ? _ie6tbh85.SignInWays.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ieulzhzs.FileAllowance?>()) {
      return (data != null ? _ieulzhzs.FileAllowance.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iaz1i85g.FileLimitExceededException?>()) {
      return (data != null
              ? _iaz1i85g.FileLimitExceededException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i45yjkiy.FileUsage?>()) {
      return (data != null ? _i45yjkiy.FileUsage.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i8o9pcsj.StoredFileNotFoundException?>()) {
      return (data != null
              ? _i8o9pcsj.StoredFileNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i8jixqx6.InstanceBasics?>()) {
      return (data != null ? _i8jixqx6.InstanceBasics.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i80faifx.AccountOverview?>()) {
      return (data != null ? _i80faifx.AccountOverview.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ipa83975.OperatorCounts?>()) {
      return (data != null ? _ipa83975.OperatorCounts.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i3wnysru.OperatorRefusal?>()) {
      return (data != null ? _i3wnysru.OperatorRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iicg8rjf.OperatorRefusedException?>()) {
      return (data != null
              ? _iicg8rjf.OperatorRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_isoytyeu.Passkey?>()) {
      return (data != null ? _isoytyeu.Passkey.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i87408qf.PasskeyOptions?>()) {
      return (data != null ? _i87408qf.PasskeyOptions.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ic6jna4j.PasskeySignedIn?>()) {
      return (data != null ? _ic6jna4j.PasskeySignedIn.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i91ka1it.AccountResetKind?>()) {
      return (data != null ? _i91ka1it.AccountResetKind.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_icpzuvvi.Authenticator?>()) {
      return (data != null ? _icpzuvvi.Authenticator.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iv7tra7v.AuthenticatorEnrolment?>()) {
      return (data != null
              ? _iv7tra7v.AuthenticatorEnrolment.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ix1u7hdq.DeletionProof?>()) {
      return (data != null ? _ix1u7hdq.DeletionProof.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iehtx95q.KeyProofChallenge?>()) {
      return (data != null ? _iehtx95q.KeyProofChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_itvvd6m6.NewPassword?>()) {
      return (data != null ? _itvvd6m6.NewPassword.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i5f4sdg4.OwnerProof?>()) {
      return (data != null ? _i5f4sdg4.OwnerProof.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iuxisac7.PasswordChallenge?>()) {
      return (data != null ? _iuxisac7.PasswordChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izp492e5.PasswordCosts?>()) {
      return (data != null ? _izp492e5.PasswordCosts.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ibfrwdhm.PasswordRefusal?>()) {
      return (data != null ? _ibfrwdhm.PasswordRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4froq5y.PasswordRefusedException?>()) {
      return (data != null
              ? _i4froq5y.PasswordRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_igpggy1y.PasswordSetup?>()) {
      return (data != null ? _igpggy1y.PasswordSetup.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ipk7gvzy.PasswordSignedIn?>()) {
      return (data != null ? _ipk7gvzy.PasswordSignedIn.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i3y6qzi3.ResetPending?>()) {
      return (data != null ? _i3y6qzi3.ResetPending.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i4ivswjj.SecondFactorPath?>()) {
      return (data != null ? _i4ivswjj.SecondFactorPath.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izijxzng.SignInChallengePurpose?>()) {
      return (data != null
              ? _izijxzng.SignInChallengePurpose.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i6v10ugm.WrappedKeys?>()) {
      return (data != null ? _i6v10ugm.WrappedKeys.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ia5j8fch.Profile?>()) {
      return (data != null ? _ia5j8fch.Profile.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iim3hfcf.ProfileNotFoundException?>()) {
      return (data != null
              ? _iim3hfcf.ProfileNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i6j6efd1.ProfileRefusal?>()) {
      return (data != null ? _i6j6efd1.ProfileRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_idvc5e7p.ProfileRefusedException?>()) {
      return (data != null
              ? _idvc5e7p.ProfileRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i45en6qf.ChangeNotice?>()) {
      return (data != null ? _i45en6qf.ChangeNotice.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_isml20qq.PushAddressRefusal?>()) {
      return (data != null ? _isml20qq.PushAddressRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ivsj4stp.PushAddressRefusedException?>()) {
      return (data != null
              ? _ivsj4stp.PushAddressRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i35rzppj.PushRegistration?>()) {
      return (data != null ? _i35rzppj.PushRegistration.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ilfbbxks.PushTransport?>()) {
      return (data != null ? _ilfbbxks.PushTransport.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1rvc02f.SharedSpaceInfo?>()) {
      return (data != null ? _i1rvc02f.SharedSpaceInfo.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i2jnh001.SharedSpaceInvitationInfo?>()) {
      return (data != null
              ? _i2jnh001.SharedSpaceInvitationInfo.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_if1ehrh0.SharedSpaceJoinPreview?>()) {
      return (data != null
              ? _if1ehrh0.SharedSpaceJoinPreview.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_imxqlbwp.SharedSpaceKeyNeed?>()) {
      return (data != null ? _imxqlbwp.SharedSpaceKeyNeed.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iz8z2oju.SharedSpaceMemberInfo?>()) {
      return (data != null
              ? _iz8z2oju.SharedSpaceMemberInfo.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iqkqjhh4.SharedSpaceMemberKeys?>()) {
      return (data != null
              ? _iqkqjhh4.SharedSpaceMemberKeys.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ixm56fil.SharedSpaceNotFoundException?>()) {
      return (data != null
              ? _ixm56fil.SharedSpaceNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_irg3s7i7.SharedSpaceRefusal?>()) {
      return (data != null ? _irg3s7i7.SharedSpaceRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iooym5cy.SharedSpaceRefusedException?>()) {
      return (data != null
              ? _iooym5cy.SharedSpaceRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i2fude1g.SharedSpaceRole?>()) {
      return (data != null ? _i2fude1g.SharedSpaceRole.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ifx6y5sl.SharedSpaceSealedKey?>()) {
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
    if (t == _isc.getType<List<String>?>()) {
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
    if (t == List<_i549yq9s.AgentInfo>) {
      return (data as List)
              .map((e) => deserialize<_i549yq9s.AgentInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_ibl95v0u.AssistantMonthFigures>) {
      return (data as List)
              .map((e) => deserialize<_ibl95v0u.AssistantMonthFigures>(e))
              .toList()
          as T;
    }
    if (t == List<_i84pze9y.AssistantGrantee>) {
      return (data as List)
              .map((e) => deserialize<_i84pze9y.AssistantGrantee>(e))
              .toList()
          as T;
    }
    if (t == List<_isc.UuidValue>) {
      return (data as List).map((e) => deserialize<_isc.UuidValue>(e)).toList()
          as T;
    }
    if (t == List<_ichpfwve.AccountOverview>) {
      return (data as List)
              .map((e) => deserialize<_ichpfwve.AccountOverview>(e))
              .toList()
          as T;
    }
    if (t == List<_i8uub386.Passkey>) {
      return (data as List)
              .map((e) => deserialize<_i8uub386.Passkey>(e))
              .toList()
          as T;
    }
    if (t == List<_i1n4ydoc.Authenticator>) {
      return (data as List)
              .map((e) => deserialize<_i1n4ydoc.Authenticator>(e))
              .toList()
          as T;
    }
    if (t == List<_iwuehksv.SharedSpaceInfo>) {
      return (data as List)
              .map((e) => deserialize<_iwuehksv.SharedSpaceInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_i3m85066.SharedSpaceMemberInfo>) {
      return (data as List)
              .map((e) => deserialize<_i3m85066.SharedSpaceMemberInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_iublmone.SharedSpaceInvitationInfo>) {
      return (data as List)
              .map((e) => deserialize<_iublmone.SharedSpaceInvitationInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_ipffm0fn.SharedSpaceMemberKeys>) {
      return (data as List)
              .map((e) => deserialize<_ipffm0fn.SharedSpaceMemberKeys>(e))
              .toList()
          as T;
    }
    if (t == List<_i8g6rhs5.SharedSpaceKeyNeed>) {
      return (data as List)
              .map((e) => deserialize<_i8g6rhs5.SharedSpaceKeyNeed>(e))
              .toList()
          as T;
    }
    if (t == List<_iw2jzwd9.SharedSpaceSealedKey>) {
      return (data as List)
              .map((e) => deserialize<_iw2jzwd9.SharedSpaceSealedKey>(e))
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
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ija8zqhs.AccountWaitingException => 'AccountWaitingException',
      _iws42x5t.SignUpMode => 'SignUpMode',
      _i3fmyy9u.SignUpRefusal => 'SignUpRefusal',
      _ihsvd1xl.SignUpRefusedException => 'SignUpRefusedException',
      _ia0s7l9v.WaitingState => 'WaitingState',
      _it87j9ex.AgentInfo => 'AgentInfo',
      _i4fdujfq.AgentMade => 'AgentMade',
      _i4y2xtqd.AgentRefusal => 'AgentRefusal',
      _iuwiiyy0.AgentRefusedException => 'AgentRefusedException',
      _i4xvagvh.AssistantAnswer => 'AssistantAnswer',
      _iy0r1pfb.AssistantEffort => 'AssistantEffort',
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
      _ieyvcag1.EmailSignInRefusal => 'EmailSignInRefusal',
      _iztfgag5.EmailSignInRefusedException => 'EmailSignInRefusedException',
      _ie6tbh85.SignInWays => 'SignInWays',
      _ieulzhzs.FileAllowance => 'FileAllowance',
      _iaz1i85g.FileLimitExceededException => 'FileLimitExceededException',
      _i45yjkiy.FileUsage => 'FileUsage',
      _i8o9pcsj.StoredFileNotFoundException => 'StoredFileNotFoundException',
      _i8jixqx6.InstanceBasics => 'InstanceBasics',
      _i80faifx.AccountOverview => 'AccountOverview',
      _ipa83975.OperatorCounts => 'OperatorCounts',
      _i3wnysru.OperatorRefusal => 'OperatorRefusal',
      _iicg8rjf.OperatorRefusedException => 'OperatorRefusedException',
      _isoytyeu.Passkey => 'Passkey',
      _i87408qf.PasskeyOptions => 'PasskeyOptions',
      _ic6jna4j.PasskeySignedIn => 'PasskeySignedIn',
      _i91ka1it.AccountResetKind => 'AccountResetKind',
      _icpzuvvi.Authenticator => 'Authenticator',
      _iv7tra7v.AuthenticatorEnrolment => 'AuthenticatorEnrolment',
      _ix1u7hdq.DeletionProof => 'DeletionProof',
      _iehtx95q.KeyProofChallenge => 'KeyProofChallenge',
      _itvvd6m6.NewPassword => 'NewPassword',
      _i5f4sdg4.OwnerProof => 'OwnerProof',
      _iuxisac7.PasswordChallenge => 'PasswordChallenge',
      _izp492e5.PasswordCosts => 'PasswordCosts',
      _ibfrwdhm.PasswordRefusal => 'PasswordRefusal',
      _i4froq5y.PasswordRefusedException => 'PasswordRefusedException',
      _igpggy1y.PasswordSetup => 'PasswordSetup',
      _ipk7gvzy.PasswordSignedIn => 'PasswordSignedIn',
      _i3y6qzi3.ResetPending => 'ResetPending',
      _i4ivswjj.SecondFactorPath => 'SecondFactorPath',
      _izijxzng.SignInChallengePurpose => 'SignInChallengePurpose',
      _i6v10ugm.WrappedKeys => 'WrappedKeys',
      _ia5j8fch.Profile => 'Profile',
      _iim3hfcf.ProfileNotFoundException => 'ProfileNotFoundException',
      _i6j6efd1.ProfileRefusal => 'ProfileRefusal',
      _idvc5e7p.ProfileRefusedException => 'ProfileRefusedException',
      _i45en6qf.ChangeNotice => 'ChangeNotice',
      _isml20qq.PushAddressRefusal => 'PushAddressRefusal',
      _ivsj4stp.PushAddressRefusedException => 'PushAddressRefusedException',
      _i35rzppj.PushRegistration => 'PushRegistration',
      _ilfbbxks.PushTransport => 'PushTransport',
      _i1rvc02f.SharedSpaceInfo => 'SharedSpaceInfo',
      _i2jnh001.SharedSpaceInvitationInfo => 'SharedSpaceInvitationInfo',
      _if1ehrh0.SharedSpaceJoinPreview => 'SharedSpaceJoinPreview',
      _imxqlbwp.SharedSpaceKeyNeed => 'SharedSpaceKeyNeed',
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
      case _ia0s7l9v.WaitingState():
        return 'WaitingState';
      case _it87j9ex.AgentInfo():
        return 'AgentInfo';
      case _i4fdujfq.AgentMade():
        return 'AgentMade';
      case _i4y2xtqd.AgentRefusal():
        return 'AgentRefusal';
      case _iuwiiyy0.AgentRefusedException():
        return 'AgentRefusedException';
      case _i4xvagvh.AssistantAnswer():
        return 'AssistantAnswer';
      case _iy0r1pfb.AssistantEffort():
        return 'AssistantEffort';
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
      case _i80faifx.AccountOverview():
        return 'AccountOverview';
      case _ipa83975.OperatorCounts():
        return 'OperatorCounts';
      case _i3wnysru.OperatorRefusal():
        return 'OperatorRefusal';
      case _iicg8rjf.OperatorRefusedException():
        return 'OperatorRefusedException';
      case _isoytyeu.Passkey():
        return 'Passkey';
      case _i87408qf.PasskeyOptions():
        return 'PasskeyOptions';
      case _ic6jna4j.PasskeySignedIn():
        return 'PasskeySignedIn';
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
      case _ibfrwdhm.PasswordRefusal():
        return 'PasswordRefusal';
      case _i4froq5y.PasswordRefusedException():
        return 'PasswordRefusedException';
      case _igpggy1y.PasswordSetup():
        return 'PasswordSetup';
      case _ipk7gvzy.PasswordSignedIn():
        return 'PasswordSignedIn';
      case _i3y6qzi3.ResetPending():
        return 'ResetPending';
      case _i4ivswjj.SecondFactorPath():
        return 'SecondFactorPath';
      case _izijxzng.SignInChallengePurpose():
        return 'SignInChallengePurpose';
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
      case _i45en6qf.ChangeNotice():
        return 'ChangeNotice';
      case _isml20qq.PushAddressRefusal():
        return 'PushAddressRefusal';
      case _ivsj4stp.PushAddressRefusedException():
        return 'PushAddressRefusedException';
      case _i35rzppj.PushRegistration():
        return 'PushRegistration';
      case _ilfbbxks.PushTransport():
        return 'PushTransport';
      case _i1rvc02f.SharedSpaceInfo():
        return 'SharedSpaceInfo';
      case _i2jnh001.SharedSpaceInvitationInfo():
        return 'SharedSpaceInvitationInfo';
      case _if1ehrh0.SharedSpaceJoinPreview():
        return 'SharedSpaceJoinPreview';
      case _imxqlbwp.SharedSpaceKeyNeed():
        return 'SharedSpaceKeyNeed';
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
    if (dataClassName == 'WaitingState') {
      return deserialize<_ia0s7l9v.WaitingState>(data['data']);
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
    if (dataClassName == 'AssistantAnswer') {
      return deserialize<_i4xvagvh.AssistantAnswer>(data['data']);
    }
    if (dataClassName == 'AssistantEffort') {
      return deserialize<_iy0r1pfb.AssistantEffort>(data['data']);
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
    if (dataClassName == 'Passkey') {
      return deserialize<_isoytyeu.Passkey>(data['data']);
    }
    if (dataClassName == 'PasskeyOptions') {
      return deserialize<_i87408qf.PasskeyOptions>(data['data']);
    }
    if (dataClassName == 'PasskeySignedIn') {
      return deserialize<_ic6jna4j.PasskeySignedIn>(data['data']);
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
    if (dataClassName == 'ResetPending') {
      return deserialize<_i3y6qzi3.ResetPending>(data['data']);
    }
    if (dataClassName == 'SecondFactorPath') {
      return deserialize<_i4ivswjj.SecondFactorPath>(data['data']);
    }
    if (dataClassName == 'SignInChallengePurpose') {
      return deserialize<_izijxzng.SignInChallengePurpose>(data['data']);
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
    if (dataClassName == 'ChangeNotice') {
      return deserialize<_i45en6qf.ChangeNotice>(data['data']);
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
    if (dataClassName == 'SharedSpaceInfo') {
      return deserialize<_i1rvc02f.SharedSpaceInfo>(data['data']);
    }
    if (dataClassName == 'SharedSpaceInvitationInfo') {
      return deserialize<_i2jnh001.SharedSpaceInvitationInfo>(data['data']);
    }
    if (dataClassName == 'SharedSpaceJoinPreview') {
      return deserialize<_if1ehrh0.SharedSpaceJoinPreview>(data['data']);
    }
    if (dataClassName == 'SharedSpaceKeyNeed') {
      return deserialize<_imxqlbwp.SharedSpaceKeyNeed>(data['data']);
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
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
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
          ? _isc.SerializationManager.toEncodableForProtocol(wrapped)
          : _isc.SerializationManager.toEncodable(wrapped);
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
        } on _isc.DeserializationClassNameNotFoundException catch (_) {}
      }
    }
    return deserializeByClassName(value);
  }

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
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
