import 'package:halkyone_base_server/src/admission/sign_up_config.dart';
import 'package:halkyone_base_server/src/agent/agents_config.dart';
import 'package:halkyone_base_server/src/assistant/assistants_config.dart';
import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:halkyone_base_server/src/auth/membership.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/instance/data_location.dart';
import 'package:halkyone_base_server/src/instance/source_code.dart';
import 'package:halkyone_base_server/src/password/password_config.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:serverpod/serverpod.dart';

/// What every Halkyon instance tells its apps. Public: an app asks before
/// anyone is signed in.
class InstanceEndpoint extends Endpoint {
  /// This instance's basics: the app it serves, email sign-in only where
  /// the register can mail codes (this server, or on a member the register,
  /// ADR 0016), password sign-in where the register holds its keys and can
  /// mail (the only way into an account since ADR 0055; without them there
  /// is none), who may make an account
  /// (Halkyon's ADR 0021, the register's operator's word), whether
  /// people may add assistants of their own keys (none on a member, D43),
  /// where its source is, the oldest app build it works with, where it keeps
  /// people's data and its backups, and the largest file it keeps.
  Future<InstanceBasics> basics(Session session) async {
    final pod = session.serverpod;
    final base = HalkyonBase.of(pod);
    return InstanceBasics(
      app: base.app,
      emailSignIn: isMember(pod)
          ? await _registerOffers(session, (register) {
              return register.emailSignInOffered(session);
            })
          : emailSignInAvailable(pod),
      passwordSignIn: isMember(pod)
          ? await _registerOffers(session, (register) {
              return register.passwordSignInOffered(session);
            })
          : passwordSignInAvailable(pod),
      signUp: isMember(pod)
          ? await _registerSignUps(session)
          : signUpModeOf(pod),
      sourceCodeUrl: sourceCodeUrl(pod),
      minimumAppBuild: base.minimumAppBuild,
      dataLocation: dataLocation(),
      backupLocation: backupLocation(),
      assistantOwnKeys: !isMember(pod) && assistantsOf(pod).ownKeys,
      agents: isMember(pod)
          ? await _registerOffers(session, (register) {
              return register.agentsOffered(session);
            })
          : agentsOfferedOn(pod),
      maxFileBytes: base.files?.maxBytes,
    );
  }
}

/// Whether the instance's register offers a way in, as [offers] asks it, on
/// a member; not while it can't be reached, so the app still learns the
/// rest.
Future<bool> _registerOffers(
  Session session,
  Future<bool> Function(AccountRegister register) offers,
) async {
  try {
    return await offers(AccountRegister.of(session.serverpod));
  } on RegisterUnavailableException {
    return false;
  }
}

/// Who may make an account, as the instance's register says, on a member;
/// closed while it can't be reached, as nobody could sign up meanwhile.
Future<SignUpMode> _registerSignUps(Session session) async {
  try {
    return await AccountRegister.of(session.serverpod).signUpMode(session);
  } on RegisterUnavailableException {
    return SignUpMode.closed;
  }
}
