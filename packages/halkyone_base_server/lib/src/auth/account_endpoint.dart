import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/auth/membership.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/operator/operators.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:halkyone_base_server/src/password/owner_proof_tries.dart';
import 'package:halkyone_base_server/src/password/password_change.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The signed-in person's account.
class AccountEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Deletes the caller with everything they have (see [deletePerson]). The
  /// app also calls it for an anonymous account left from before, as it
  /// starts (ADR 0020, D25). Their other devices learn at once that their sessions
  /// ended. An account deletes everywhere (ADR 0016): on a member, the
  /// register deletes it and tells every member, this one deleting its own
  /// data at once; an anonymous person is this service's alone. An account
  /// with a password deletes itself only with [proof] (the password's proof
  /// and a code, `requireOwnerToDelete`), which the register checks, its
  /// base URL the one the device addressed here.
  Future<void> delete(Session session, {DeletionProof? proof}) async {
    final pod = session.serverpod;
    final person = session.authenticated!.authUserId;
    final bound = proof?.copyWith(
      instanceUrl: deviceInstanceUrlOn(pod, proof.instanceUrl),
    );
    // The proof counts for this session (`asOwnerProofTry`), as every
    // change of how the account is secured does: only around what checks
    // it, so asking the register whose account it is spends no try (the
    // reading of the fixes' B1).
    if (!isMember(pod)) {
      await asOwnerProofTry(
        session,
        bound,
        () => requireOwnerToDelete(session, person, bound),
      );
    } else if (await _registersAccount(session, person)) {
      final register = AccountRegister.of(pod);
      await asOwnerProofTry(
        session,
        bound,
        () => register.deleteAccount(session, person, proof: bound),
      );
    }
    await deletePerson(session, person);
    await session.messages.authenticationRevoked(
      person.uuid,
      RevokedAuthenticationUser(),
    );
  }

  /// Whether [person], on a member, is an account of the register's,
  /// whatever this session's scopes say (the full reading's L7: a person
  /// the register linked whose becoming identified here failed was deleted
  /// here on the session alone): the register decides, with the proof it
  /// takes. While the register is out of reach, nobody is deleted here
  /// ([RegisterUnavailableException]), a person still anonymous here
  /// neither (the short reading's L2): the register may have linked them
  /// while their becoming identified here failed. An anonymous account
  /// given up meanwhile stays to the nightly pruning.
  static Future<bool> _registersAccount(
    Session session,
    UuidValue person,
  ) async => (await AccountRegister.of(
    session.serverpod,
  ).knownAccounts(session, {person})).contains(person);

  /// How the caller signs in besides their sessions ([SignInWays]): with a
  /// password or an email address.
  Future<SignInWays> signInWays(Session session) => AccountRegister.of(
    session.serverpod,
  ).signInWaysOf(session, session.authenticated!.authUserId);

  /// How many accounts wait for an operator, for the badge on an operator's
  /// Settings (Halkyon's ADR 0021, D34); null where the caller isn't
  /// one. It reads the caller's own role from their own session, which every
  /// operator's call requires (`InstanceOperatorEndpoint`), so the app knows
  /// whether to show the operator's card.
  Future<int?> operating(Session session) async {
    if (isMember(session.serverpod) ||
        !session.authenticated!.scopes.contains(instanceOperator)) {
      return null;
    }
    return await waitingCount(session);
  }
}
