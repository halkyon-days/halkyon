import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/passkey/passkeys.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/people.dart';
import 'package:serverpod/serverpod.dart';

/// Signing in with a passkey (ADR 0077; ADR 0084, D15), beside the password
/// and a code. Called without a session, as `PasswordSignInEndpoint`; the
/// instance's register checks the answer (ADR 0016), the session is this
/// server's.
class PasskeySignInEndpoint extends Endpoint {
  /// Begins a sign-in on this instance, which the device addressed by
  /// [instanceUrl], with a passkey the person picks. Refusals as
  /// `beginPasskeySignIn`'s.
  Future<PasskeyOptions> begin(
    Session session, {
    required String instanceUrl,
  }) => AccountRegister.of(session.serverpod).beginPasskeySignIn(
    session,
    party: relyingPartyOn(session.serverpod, instanceUrl),
    network: networkOf(session),
  );

  /// Signs in with the passkey that answered [ceremony] with [response], the
  /// PRF's output taken out of it. Refusals as `completePasskeySignIn`'s, and
  /// `issueSession`'s.
  Future<PasskeySignedIn> complete(
    Session session, {
    required UuidValue ceremony,
    required String response,
    required String instanceUrl,
  }) async {
    final proof = await AccountRegister.of(session.serverpod)
        .completePasskeySignIn(
          session,
          party: relyingPartyOn(session.serverpod, instanceUrl),
          ceremony: ceremony,
          response: response,
        );
    final signedIn = await issueSession(
      session,
      proof.account,
      method: passkeyMethod,
    );
    return PasskeySignedIn(
      credentialId: proof.credentialId,
      encryptionPublicKey: proof.encryptionPublicKey,
      signingPublicKey: proof.signingPublicKey,
      passkeyKeys: proof.passkeyKeys,
      needsAuthenticator: proof.needsAuthenticator,
      sessionEndedForProofsAt: proof.sessionEndedForProofsAt,
      authStrategy: signedIn.authStrategy,
      token: signedIn.token,
      tokenExpiresAt: signedIn.tokenExpiresAt,
      refreshToken: signedIn.refreshToken,
      authUserId: signedIn.authUserId,
      scopeNames: signedIn.scopeNames,
    );
  }
}
