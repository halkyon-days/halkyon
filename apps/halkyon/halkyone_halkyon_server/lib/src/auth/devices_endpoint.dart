import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Your devices: the sessions you're signed in with, and signing one of them
/// out, for example a lost phone.
///
/// Serverpod has no row-level security, so this endpoint enforces access
/// itself, like every endpoint: the person always comes from the session,
/// never from the client; every query filters by them; and someone else's
/// device answers exactly like a missing one.
class DevicesEndpoint extends Endpoint {
  /// An anonymous account only ever has one device.
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Your devices, the most recently used first.
  Future<List<Device>> list(Session session) async {
    final auth = session.authenticated!;
    // SELECT … FROM "serverpod_auth_core_session"
    //   WHERE "authUserId" = $1 ORDER BY "lastUsedAt" DESC
    // Serverpod's own listSessions returns everyone's sessions when its
    // authUserId filter is left out; the filter here is not optional.
    final sessions = await ServerSideSession.db.find(
      session,
      where: (t) => t.authUserId.equals(auth.authUserId),
      orderBy: (t) => t.lastUsedAt.desc(),
    );
    return [
      for (final serverSideSession in sessions)
        Device(
          sessionId: serverSideSession.id!,
          method: serverSideSession.method,
          createdAt: serverSideSession.createdAt,
          lastUsedAt: serverSideSession.lastUsedAt,
          isThisDevice: serverSideSession.id.toString() == auth.authId,
        ),
    ];
  }

  /// Signs out one of your devices. Throws [NotFoundException] when it isn't
  /// yours, exactly as when it doesn't exist.
  Future<void> signOut(Session session, UuidValue sessionId) async {
    final person = session.authenticated!.authUserId;
    // DELETE FROM "serverpod_auth_core_session"
    //   WHERE "id" = $1 AND "authUserId" = $2
    // Serverpod's own revokeSession deletes by id alone, so it would let
    // anyone sign out anyone; the owner check here is part of the same query.
    final deleted = await ServerSideSession.db.deleteWhere(
      session,
      where: (t) => t.id.equals(sessionId) & t.authUserId.equals(person),
    );
    if (deleted.isEmpty) {
      throw NotFoundException(what: 'device');
    }
    // What revokeSession does after deleting: closes the device's open
    // connections, so it notices at once.
    await session.messages.authenticationRevoked(
      person.uuid,
      RevokedAuthenticationAuthId(authId: sessionId.toString()),
    );
  }
}
