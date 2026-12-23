import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/passkey/passkeys.dart' as passkeys;
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/owner_proof_tries.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The signed-in person's passkeys (ADR 0077; ADR 0084, D15), which the
/// instance's register keeps (ADR 0016). Adding and removing one takes the
/// owner's proof, which counts for the session (`asOwnerProofTry`).
class PasskeyEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Begins making a passkey on this instance, which the device addressed by
  /// [instanceUrl]. Refusals as `beginPasskey`'s.
  Future<PasskeyOptions> begin(
    Session session, {
    required String instanceUrl,
  }) => AccountRegister.of(session.serverpod).beginPasskey(
    session,
    person: session.authenticated!.authUserId,
    party: passkeys.relyingPartyOn(session.serverpod, instanceUrl),
  );

  /// Keeps the passkey made in [ceremony], with the account's private keys
  /// sealed under it ([keys]), on the owner's [proof]. Refusals as
  /// `addPasskey`'s.
  Future<Passkey> add(
    Session session, {
    required UuidValue ceremony,
    required String response,
    required WrappedKeys keys,
    required OwnerProof proof,
  }) {
    final party = passkeys.relyingPartyOn(session.serverpod, proof.instanceUrl);
    final bound = _bound(session, proof);
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).addPasskey(
        session,
        person: session.authenticated!.authUserId,
        party: party,
        ceremony: ceremony,
        response: response,
        keys: keys,
        proof: bound,
      ),
    );
  }

  /// The caller's passkeys, the latest added first.
  Future<List<Passkey>> list(Session session) => AccountRegister.of(
    session.serverpod,
  ).passkeysOf(session, session.authenticated!.authUserId);

  /// Removes [passkey] on the owner's [proof]. Refusals as `removePasskey`'s.
  Future<void> remove(
    Session session, {
    required UuidValue passkey,
    required OwnerProof proof,
  }) {
    final bound = _bound(session, proof);
    return asOwnerProofTry(
      session,
      bound,
      () => AccountRegister.of(session.serverpod).removePasskey(
        session,
        person: session.authenticated!.authUserId,
        passkey: passkey,
        proof: bound,
      ),
    );
  }

  /// [proof] bound to the base URL the device addressed, checked to be this
  /// server's own before anything counts (`deviceInstanceUrlOn`).
  OwnerProof _bound(Session session, OwnerProof proof) => proof.copyWith(
    instanceUrl: deviceInstanceUrlOn(session.serverpod, proof.instanceUrl),
  );
}
