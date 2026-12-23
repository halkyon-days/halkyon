import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/owner_proof_tries.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The signed-in person's authenticators and recovery codes (ADR 0017),
/// which the instance's register keeps (ADR 0016). Once one is confirmed,
/// every change takes the owner's proof (`OwnerProof`: the password and a
/// code; the third reading), which counts for the session
/// (`asOwnerProofTry`): the tenth wrong in a row ends it
/// ([PasswordRefusal.sessionEnded]).
class AuthenticatorEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// A new authenticator called [name], for the app to read from the
  /// returned URI (shown once), which names the account [label] (the
  /// address the device signs in with). Refusals as `enrolAuthenticator`'s.
  Future<AuthenticatorEnrolment> enrol(
    Session session, {
    required String name,
    required String label,
  }) => AccountRegister.of(session.serverpod).enrolAuthenticator(
    session,
    person: session.authenticated!.authUserId,
    name: name,
    label: label,
  );

  /// Confirms [authenticator] with a [code] from it and the owner's [proof]:
  /// the password and a code from a confirmed authenticator, or, for the
  /// account's first, the password alone; the first returns its recovery
  /// codes, shown once. Refusals as `confirmAuthenticator`'s.
  Future<List<String>> confirm(
    Session session, {
    required UuidValue authenticator,
    required String code,
    OwnerProof? proof,
  }) {
    final bound = _bound(session, proof);
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).confirmAuthenticator(
        session,
        person: session.authenticated!.authUserId,
        authenticator: authenticator,
        code: code,
        proof: bound,
      ),
    );
  }

  /// The caller's authenticators, the oldest first.
  Future<List<Authenticator>> list(Session session) => AccountRegister.of(
    session.serverpod,
  ).authenticatorsOf(session, session.authenticated!.authUserId);

  /// Removes [authenticator]: one never confirmed as it is, a confirmed one
  /// with the owner's [proof], while another stays. Refusals as
  /// `removeAuthenticator`'s.
  Future<void> remove(
    Session session, {
    required UuidValue authenticator,
    OwnerProof? proof,
  }) {
    final bound = _bound(session, proof);
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).removeAuthenticator(
        session,
        person: session.authenticated!.authUserId,
        authenticator: authenticator,
        proof: bound,
      ),
    );
  }

  /// New recovery codes in place of the old, with the owner's [proof]:
  /// shown once. Refusals as `newRecoveryCodes`'.
  Future<List<String>> newRecoveryCodes(
    Session session, {
    required OwnerProof proof,
  }) {
    final bound = _bound(session, proof)!;
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).newRecoveryCodes(
        session,
        person: session.authenticated!.authUserId,
        proof: bound,
      ),
    );
  }

  /// [proof] bound to the base URL the device addressed, checked to be
  /// this server's own before anything counts (`deviceInstanceUrlOn`).
  OwnerProof? _bound(Session session, OwnerProof? proof) => proof?.copyWith(
    instanceUrl: deviceInstanceUrlOn(session.serverpod, proof.instanceUrl),
  );
}
