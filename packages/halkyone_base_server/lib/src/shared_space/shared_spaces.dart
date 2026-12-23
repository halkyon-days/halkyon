import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/profile/profiles.dart';
import 'package:halkyone_base_server/src/shared_space/space_grants.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// Shared spaces as the module keeps them (ADR 0044, D1, D2, D11, D13): its
// own tables, the host's engine kept in step ([SpaceGrants]) in the same
// transaction. Who may call what is the endpoint's; what holds whoever
// calls (one Owner, the engine's grant following the role) is here.

/// The host's engine; refused where the host keeps no shared spaces.
SpaceGrants spaceGrantsOf(Session session) =>
    HalkyonBase.of(session.serverpod).spaces ??
    (throw SharedSpaceRefusedException(
      reason: SharedSpaceRefusal.unavailable,
    ));

/// Whether [role] writes in the engine: the Owner's and an Editor's do.
bool writesAs(SharedSpaceRole role) => role != SharedSpaceRole.viewer;

/// Makes [person] a member of [space] as [role], in the engine too: new to
/// them where [addedBy], someone else, made them one (D40).
Future<SharedSpaceMember> addMember(
  Session session,
  SpaceGrants grants,
  UuidValue space,
  UuidValue person,
  SharedSpaceRole role, {
  UuidValue? addedBy,
  required Transaction transaction,
}) async {
  // INSERT INTO "shared_space_member" ("id", "sharedSpaceId", "authUserId",
  //   "role", "joinedAt", "addedBy", "isNew") VALUES (…)
  final member = await SharedSpaceMember.db.insertRow(
    session,
    SharedSpaceMember(
      sharedSpaceId: space,
      authUserId: person,
      role: role,
      joinedAt: clock.now().toUtc(),
      addedBy: addedBy,
      isNew: addedBy != null && addedBy != person,
    ),
    transaction: transaction,
  );
  await grants.grant(
    session,
    space,
    person,
    writes: writesAs(role),
    transaction: transaction,
  );
  return member;
}

/// Gives [member] the role [role], in the engine too.
Future<void> changeRole(
  Session session,
  SpaceGrants grants,
  SharedSpaceMember member,
  SharedSpaceRole role, {
  required Transaction transaction,
}) async {
  // UPDATE "shared_space_member" SET "role" = $1 WHERE "id" = $2
  await SharedSpaceMember.db.updateRow(
    session,
    member.copyWith(role: role),
    columns: (t) => [t.role],
    transaction: transaction,
  );
  await grants.grant(
    session,
    member.sharedSpaceId,
    member.authUserId,
    writes: writesAs(role),
    transaction: transaction,
  );
}

/// Ends [member]'s membership, in the engine too, with the keys sealed to
/// them.
Future<void> removeMember(
  Session session,
  SpaceGrants grants,
  SharedSpaceMember member, {
  required Transaction transaction,
}) async {
  // DELETE FROM "shared_space_member" WHERE "id" = $1
  await SharedSpaceMember.db.deleteRow(
    session,
    member,
    transaction: transaction,
  );
  await grants.revoke(
    session,
    member.sharedSpaceId,
    member.authUserId,
    transaction: transaction,
  );
  // What is written from now on takes a new key, which they never get
  // (D22): the next writer's device makes it.
  // UPDATE "shared_space" SET "keyRollDue" = TRUE WHERE "id" = $1
  await SharedSpace.db.updateWhere(
    session,
    columnValues: (t) => [t.keyRollDue(true)],
    where: (t) => t.id.equals(member.sharedSpaceId),
    transaction: transaction,
  );
  // The keys sealed to them: a device of theirs opens none from here on,
  // and none that comes back after they rejoin is the first one.
  // DELETE FROM "shared_space_key"
  //   WHERE "sharedSpaceId" = $1 AND "recipientId" = $2
  await SharedSpaceKey.db.deleteWhere(
    session,
    where: (t) =>
        t.sharedSpaceId.equals(member.sharedSpaceId) &
        t.recipientId.equals(member.authUserId),
    transaction: transaction,
  );
}

/// Deletes [space] with its members and invitations, in the engine too.
Future<void> deleteSpace(
  Session session,
  SpaceGrants grants,
  UuidValue space, {
  required Transaction transaction,
}) async {
  // DELETE FROM "shared_space" WHERE "id" = $1 (its members and
  //   invitations cascade)
  await SharedSpace.db.deleteWhere(
    session,
    where: (t) => t.id.equals(space),
    transaction: transaction,
  );
  await grants.delete(session, space, transaction: transaction);
}

/// The members of [space], those who joined first first, its row locked
/// for the rest of [transaction] so two changes of its members never
/// interleave; null for no such space.
Future<List<SharedSpaceMember>?> lockedMembers(
  Session session,
  UuidValue space, {
  required Transaction transaction,
}) async {
  // SELECT … FROM "shared_space" WHERE "id" = $1 FOR UPDATE
  final row = await SharedSpace.db.findById(
    session,
    space,
    transaction: transaction,
    lockMode: LockMode.forUpdate,
  );
  if (row == null) {
    return null;
  }
  // SELECT … FROM "shared_space_member" WHERE "sharedSpaceId" = $1
  //   ORDER BY "joinedAt", "id"
  return await SharedSpaceMember.db.find(
    session,
    where: (t) => t.sharedSpaceId.equals(space),
    orderBy: (t) => t.joinedAt,
    transaction: transaction,
  );
}

/// The shared spaces [person] is a member of, with their role in each: for
/// a host gathering what is written about its spaces (ADR 0044, D46).
Future<Map<UuidValue, SharedSpaceRole>> sharedSpacesOf(
  Session session,
  UuidValue person,
) async => {
  // SELECT … FROM "shared_space_member" WHERE "authUserId" = $1
  for (final member in await SharedSpaceMember.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
  ))
    member.sharedSpaceId: member.role,
};

/// The members of each of [spaces] with their roles, by space; a space
/// nobody is in (or none at all) is left out (D46, D47).
Future<Map<UuidValue, Map<UuidValue, SharedSpaceRole>>> membersOfSpaces(
  Session session,
  Set<UuidValue> spaces,
) async {
  if (spaces.isEmpty) {
    return const {};
  }
  final members = <UuidValue, Map<UuidValue, SharedSpaceRole>>{};
  // SELECT … FROM "shared_space_member" WHERE "sharedSpaceId" = ANY($1)
  for (final member in await SharedSpaceMember.db.find(
    session,
    where: (t) => t.sharedSpaceId.inSet(spaces),
  )) {
    (members[member.sharedSpaceId] ??= {})[member.authUserId] = member.role;
  }
  return members;
}

/// Those of [people] that are agents here (D45): their sessions and their
/// rows here carry the agent's scope, as every member is a person here.
Future<Set<UuidValue>> agentsHere(
  Session session,
  Set<UuidValue> people, {
  Transaction? transaction,
}) async {
  if (people.isEmpty) {
    return const {};
  }
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = ANY($1)
  return {
    for (final person in await AuthUser.db.find(
      session,
      where: (t) => t.id.inSet(people),
      transaction: transaction,
    ))
      if (person.scopeNames.contains(agentScope.name)) person.id!,
  };
}

/// Who takes a space on from [owner] when they go without naming anyone
/// (D11): the Editor who joined first, else the Viewer who joined first,
/// never one of [agents] (D45); null where nobody else is. [members] in the
/// order they joined.
SharedSpaceMember? nextOwnerOf(
  List<SharedSpaceMember> members,
  UuidValue owner, {
  Set<UuidValue> agents = const {},
}) {
  final others = [
    for (final member in members)
      if (member.authUserId != owner && !agents.contains(member.authUserId))
        member,
  ];
  for (final role in [SharedSpaceRole.editor, SharedSpaceRole.viewer]) {
    for (final member in others) {
      if (member.role == role) {
        return member;
      }
    }
  }
  return null;
}

/// What goes of [person]'s shared spaces as they are deleted, before the
/// host's own deletions (D11): a space they own passes to the member
/// [nextOwnerOf] names, or goes where there is none; their other
/// memberships and the invitations waiting for them end. Nothing where the
/// host keeps no shared spaces.
Future<void> leaveSharedSpacesOf(
  Session session,
  UuidValue person, {
  required Transaction transaction,
}) async {
  final grants = HalkyonBase.of(session.serverpod).spaces;
  // DELETE FROM "shared_space_invitation" WHERE "authUserId" = $1
  await SharedSpaceInvitation.db.deleteWhere(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  if (grants == null) {
    return;
  }
  // SELECT … FROM "shared_space_member" WHERE "authUserId" = $1
  final memberships = await SharedSpaceMember.db.find(
    session,
    where: (t) => t.authUserId.equals(person),
    transaction: transaction,
  );
  for (final membership in memberships) {
    final members = await lockedMembers(
      session,
      membership.sharedSpaceId,
      transaction: transaction,
    );
    if (members == null) {
      continue;
    }
    if (membership.role == SharedSpaceRole.owner) {
      final next = nextOwnerOf(
        members,
        person,
        agents: await agentsHere(session, {
          for (final member in members) member.authUserId,
        }, transaction: transaction),
      );
      if (next == null) {
        await deleteSpace(
          session,
          grants,
          membership.sharedSpaceId,
          transaction: transaction,
        );
        continue;
      }
      await changeRole(
        session,
        grants,
        next,
        SharedSpaceRole.owner,
        transaction: transaction,
      );
    }
    await removeMember(session, grants, membership, transaction: transaction);
  }
}

/// How long an invitation mailed to an address holds (D37).
const emailInvitationLifetime = Duration(days: 14);

/// A new token for a link to join (D39): 32 random bytes, in URL-safe
/// Base64 without padding.
String newJoinToken() {
  final random = Random.secure();
  return base64Url
      .encode([for (var i = 0; i < 32; i++) random.nextInt(256)])
      .replaceAll('=', '');
}

/// What an invitation mailed keeps of its link's [token]: SHA-256, in hex.
/// The token is random enough that no pepper is needed.
String joinTokenHash(String token) =>
    sha256.convert(utf8.encode(token)).toString();

/// Whether [invitation] still holds at [now] (D37).
bool invitationHolds(SharedSpaceEmailInvitation invitation, DateTime now) =>
    invitation.invitedAt.add(emailInvitationLifetime).isAfter(now);

/// What [token] invites to, as its page and the app show it before anyone
/// joins (D39): a mailed invitation still holding, or a space's link while
/// it is on; null for neither. [viewer], where someone is signed in, is
/// told whether they are a member already.
Future<SharedSpaceJoinPreview?> joinPreview(
  Session session,
  String token, {
  UuidValue? viewer,
}) async {
  final SharedSpace? space;
  final SharedSpaceRole role;
  final UuidValue inviter;
  DateTime? lapsesAt;
  // SELECT … FROM "shared_space_email_invitation" WHERE "tokenHash" = $1
  final invitation = await SharedSpaceEmailInvitation.db.findFirstRow(
    session,
    where: (t) => t.tokenHash.equals(joinTokenHash(token)),
  );
  if (invitation != null) {
    if (!invitationHolds(invitation, clock.now())) {
      return null;
    }
    // SELECT … FROM "shared_space" WHERE "id" = $1
    space = await SharedSpace.db.findById(session, invitation.sharedSpaceId);
    role = invitation.role;
    inviter = invitation.invitedBy;
    lapsesAt = invitation.invitedAt.add(emailInvitationLifetime);
  } else {
    // SELECT … FROM "shared_space" WHERE "joinToken" = $1 AND "joinByLink"
    space = await SharedSpace.db.findFirstRow(
      session,
      where: (t) => t.joinToken.equals(token) & t.joinByLink.equals(true),
    );
    if (space == null) {
      return null;
    }
    // SELECT … FROM "shared_space_member"
    //   WHERE "sharedSpaceId" = $1 AND "role" = 'owner'
    final owner = await SharedSpaceMember.db.findFirstRow(
      session,
      where: (t) =>
          t.sharedSpaceId.equals(space!.id) &
          t.role.equals(SharedSpaceRole.owner),
    );
    if (owner == null) {
      return null;
    }
    role = SharedSpaceRole.viewer;
    inviter = owner.authUserId;
  }
  if (space == null) {
    return null;
  }
  final profile = await profileOf(session, inviter);
  return SharedSpaceJoinPreview(
    kind: space.kind,
    role: role,
    byEmail: invitation != null,
    inviterHandle: profile?.handle,
    inviterName: profile?.displayName ?? '',
    lapsesAt: lapsesAt,
    member:
        viewer != null &&
        // SELECT count(*) FROM "shared_space_member"
        //   WHERE "sharedSpaceId" = $1 AND "authUserId" = $2
        await SharedSpaceMember.db.count(
              session,
              where: (t) =>
                  t.sharedSpaceId.equals(space!.id) &
                  t.authUserId.equals(viewer),
            ) >
            0,
  );
}

/// The address of [token]'s page (D39), on the instance's web server as it
/// is reached: the link a mailed invitation carries, and a space's own.
Uri joinPageUrl(Serverpod pod, String token) {
  final web = pod.config.webServer;
  if (web == null) {
    return Uri.https(pod.config.apiServer.publicHost, '/join/$token');
  }
  final usual = web.publicScheme == 'https' ? 443 : 80;
  return Uri(
    scheme: web.publicScheme,
    host: web.publicHost,
    port: web.publicPort == usual ? null : web.publicPort,
    path: '/join/$token',
  );
}

/// Deletes the invitations mailed that lapsed by [now], with the address
/// hashes they kept, and returns how many: hourly, with the codes
/// (`forgetExpiredEmailCodes`).
Future<int> forgetLapsedSpaceInvitations(
  Session session, {
  required DateTime now,
}) async {
  // DELETE FROM "shared_space_email_invitation" WHERE "invitedAt" < $1
  final lapsed = await SharedSpaceEmailInvitation.db.deleteWhere(
    session,
    where: (t) => t.invitedAt < now.subtract(emailInvitationLifetime),
  );
  return lapsed.length;
}
