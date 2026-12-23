import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/profile/handle_checks.dart';
import 'package:halkyone_base_server/src/profile/profiles.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/shared_space/shared_spaces.dart';
import 'package:halkyone_base_server/src/shared_space/space_grants.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Spaces you share with others (ADR 0044): making one, its members and
/// their roles, inviting by handle, by mail (D37, D38) and by its link
/// (D39), handing it on, leaving and deleting it, and what is new (D40).
/// Only for people with an identity. The person always comes from the
/// session: a space you aren't a member of can't be told from one that
/// doesn't exist ([SharedSpaceNotFoundException]), and members are named
/// by their membership, never by their account's ID.
class SharedSpaceEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Makes a shared space holding [kind] (the app's word, `studyset`), with
  /// you its Owner.
  Future<SharedSpaceInfo> create(Session session, String kind) async {
    final person = _caller(session);
    // An agent owns nothing (D45); it may be an Editor (D10, amended
    // 20 Dec 2026).
    if (session.authenticated!.scopes.contains(agentScope)) {
      throw SharedSpaceRefusedException(
        reason: SharedSpaceRefusal.agentOwner,
      );
    }
    final grants = spaceGrantsOf(session);
    return await session.db.transaction((transaction) async {
      final id = await grants.create(
        session,
        owner: person,
        transaction: transaction,
      );
      final now = clock.now().toUtc();
      // INSERT INTO "shared_space" ("id", "kind", "createdAt", …) VALUES (…)
      final space = await SharedSpace.db.insertRow(
        session,
        SharedSpace(id: id, kind: kind, createdAt: now),
        transaction: transaction,
      );
      // INSERT INTO "shared_space_member" (…) VALUES (…)
      await SharedSpaceMember.db.insertRow(
        session,
        SharedSpaceMember(
          sharedSpaceId: id,
          authUserId: person,
          role: SharedSpaceRole.owner,
          joinedAt: now,
        ),
        transaction: transaction,
      );
      return _info(space, SharedSpaceRole.owner);
    });
  }

  /// The shared spaces you are a member of, with your role in each.
  Future<List<SharedSpaceInfo>> mine(Session session) async {
    final person = _caller(session);
    // SELECT … FROM "shared_space_member" WHERE "authUserId" = $1
    final memberships = await SharedSpaceMember.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
    );
    // SELECT … FROM "shared_space" WHERE "id" IN (…)
    final spaces = {
      for (final space in await SharedSpace.db.find(
        session,
        // A set of non-null IDs, which the nullable `id` column takes alone.
        where: (t) => t.id.inSet(<UuidValue>{
          for (final membership in memberships) membership.sharedSpaceId,
        }),
      ))
        space.id!: space,
    };
    final sharers = await profilesOf(session, {
      for (final membership in memberships)
        if (membership.isNew) ?membership.addedBy,
    });
    return [
      for (final membership in memberships)
        if (spaces[membership.sharedSpaceId] case final space?)
          _info(space, membership.role).copyWith(
            isNew: membership.isNew,
            sharedBy: membership.isNew
                ? sharers[membership.addedBy]?.handle
                : null,
          ),
    ];
  }

  /// Marks [space] as seen by you (D40): the Inbox no longer lists it, nor
  /// the library marks it New. Nothing for a space you aren't in.
  Future<void> markSeen(Session session, UuidValue space) async {
    // UPDATE "shared_space_member" SET "isNew" = FALSE
    //   WHERE "sharedSpaceId" = $1 AND "authUserId" = $2
    await SharedSpaceMember.db.updateWhere(
      session,
      columnValues: (t) => [t.isNew(false)],
      where: (t) =>
          t.sharedSpaceId.equals(space) & t.authUserId.equals(_caller(session)),
    );
  }

  /// The members of [space] and those invited, the Owner first, then as
  /// they joined.
  Future<List<SharedSpaceMemberInfo>> members(
    Session session,
    UuidValue space,
  ) async {
    final person = _caller(session);
    // SELECT … FROM "shared_space_member" WHERE "sharedSpaceId" = $1
    //   ORDER BY "joinedAt", "id"
    final members = await SharedSpaceMember.db.find(
      session,
      where: (t) => t.sharedSpaceId.equals(space),
      orderBy: (t) => t.joinedAt,
    );
    if (!members.any((member) => member.authUserId == person)) {
      throw SharedSpaceNotFoundException(what: 'space');
    }
    // SELECT … FROM "shared_space_invitation" WHERE "sharedSpaceId" = $1
    //   ORDER BY "invitedAt"
    final invitations = await SharedSpaceInvitation.db.find(
      session,
      where: (t) => t.sharedSpaceId.equals(space),
      orderBy: (t) => t.invitedAt,
    );
    // SELECT … FROM "shared_space_email_invitation"
    //   WHERE "sharedSpaceId" = $1 ORDER BY "invitedAt"
    final mailed = await SharedSpaceEmailInvitation.db.find(
      session,
      where: (t) => t.sharedSpaceId.equals(space),
      orderBy: (t) => t.invitedAt,
    );
    final now = clock.now();
    final people = {
      for (final member in members) member.authUserId,
      for (final invitation in invitations) invitation.authUserId,
    };
    final profiles = await profilesOf(session, people);
    final agents = await AccountRegister.of(
      session.serverpod,
    ).agentOwners(session, people);
    SharedSpaceMemberInfo info(
      UuidValue id,
      UuidValue who,
      SharedSpaceRole role,
      DateTime? joinedAt,
    ) => SharedSpaceMemberInfo(
      id: id,
      handle: profiles[who]?.handle,
      displayName: profiles[who]?.displayName ?? '',
      role: role,
      joinedAt: joinedAt,
      invited: joinedAt == null,
      you: who == person,
      agent: agents.containsKey(who),
      avatarUrl: profiles[who]?.avatarUrl,
    );
    return [
      for (final member in [
        ...members.where((m) => m.role == SharedSpaceRole.owner),
        ...members.where((m) => m.role != SharedSpaceRole.owner),
      ])
        info(member.id!, member.authUserId, member.role, member.joinedAt),
      for (final invitation in invitations)
        info(invitation.id!, invitation.authUserId, invitation.role, null),
      for (final invitation in mailed)
        if (invitationHolds(invitation, now))
          SharedSpaceMemberInfo(
            id: invitation.id!,
            displayName: '',
            role: invitation.role,
            invited: true,
            you: false,
            byEmail: true,
          ),
    ];
  }

  /// Invites the person with [handle] (whatever its case) to [space] as
  /// [role]: the invitation waits for them to join or decline (ADR 0049,
  /// D1, D2), or for its owner where it is an agent; an agent its own owner
  /// invites joins at once (D4), as a Viewer or an Editor (Halkyon's ADR 0044,
  /// D10). The Owner's, or any member's where the
  /// space lets members invite. Counts as an answer about a handle
  /// (`countHandleCheck`), as it tells whether one exists.
  Future<SharedSpaceMemberInfo> invite(
    Session session,
    UuidValue space,
    String handle,
    SharedSpaceRole role,
  ) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    if (role == SharedSpaceRole.owner) {
      throw SharedSpaceRefusedException(reason: SharedSpaceRefusal.ownerRole);
    }
    // Allowed to invite, asked before the handle is counted, so that a
    // refusal here counts nothing; the transaction asks again, locked.
    await session.db.transaction(
      (transaction) => _mayInvite(session, space, person, transaction),
    );
    // Counted outside the transaction, which a refusal rolls back.
    await countHandleCheck(
      session,
      asker: person.uuid,
      network: networkOf(session),
    );
    // Asked of the register, over the network on a member: before the
    // transaction, which holds the space's row.
    final invitee = await personWithHandle(session, handle.trim());
    if (invitee == null) {
      throw SharedSpaceRefusedException(
        reason: SharedSpaceRefusal.noSuchHandle,
      );
    }
    final ownAgent =
        (await AccountRegister.of(
          session.serverpod,
        ).agentOwners(session, {invitee}))[invitee] ==
        person;
    await session.db.transaction((transaction) async {
      final members = await _mayInvite(session, space, person, transaction);
      // SELECT count(*) FROM "shared_space_invitation"
      //   WHERE "sharedSpaceId" = $1 AND "authUserId" = $2
      if (members.any((member) => member.authUserId == invitee) ||
          await SharedSpaceInvitation.db.count(
                session,
                where: (t) =>
                    t.sharedSpaceId.equals(space) &
                    t.authUserId.equals(invitee),
                transaction: transaction,
              ) >
              0) {
        throw SharedSpaceRefusedException(
          reason: SharedSpaceRefusal.alreadyMember,
        );
      }
      if (!ownAgent) {
        // INSERT INTO "shared_space_invitation" (…) VALUES (…)
        await SharedSpaceInvitation.db.insertRow(
          session,
          SharedSpaceInvitation(
            sharedSpaceId: space,
            authUserId: invitee,
            role: role,
            invitedBy: person,
            invitedAt: clock.now().toUtc(),
          ),
          transaction: transaction,
        );
      } else {
        await addMember(
          session,
          grants,
          space,
          invitee,
          role,
          addedBy: person,
          transaction: transaction,
        );
      }
    });
    return (await members(
      session,
      space,
    )).lastWhere(
      (member) => member.handle?.toLowerCase() == handle.trim().toLowerCase(),
    );
  }

  /// The invitations by handle waiting for you, or for an agent of yours
  /// (ADR 0049, D1, D4), the latest first; none for an agent, whose owner
  /// answers.
  Future<List<SharedSpaceInvitationInfo>> invitations(Session session) async {
    final person = _caller(session);
    if (session.authenticated!.scopes.contains(agentScope)) {
      return const [];
    }
    final agents = {
      for (final agent in await AccountRegister.of(
        session.serverpod,
      ).agentsOf(session, person))
        agent.id: agent.handle,
    };
    // SELECT … FROM "shared_space_invitation" WHERE "authUserId" = ANY($1)
    //   ORDER BY "invitedAt" DESC, "id" DESC
    final waiting = await SharedSpaceInvitation.db.find(
      session,
      where: (t) => t.authUserId.inSet({person, ...agents.keys}),
      orderByList: (t) => [t.invitedAt.desc(), t.id.desc()],
    );
    if (waiting.isEmpty) {
      return const [];
    }
    // SELECT … FROM "shared_space" WHERE "id" IN (…)
    final spaces = {
      for (final space in await SharedSpace.db.find(
        session,
        // A set of non-null IDs, which the nullable `id` column takes alone.
        where: (t) => t.id.inSet(<UuidValue>{
          for (final invitation in waiting) invitation.sharedSpaceId,
        }),
      ))
        space.id!: space,
    };
    final inviters = await profilesOf(session, {
      for (final invitation in waiting) invitation.invitedBy,
    });
    return [
      for (final invitation in waiting)
        if (spaces[invitation.sharedSpaceId] case final space?)
          SharedSpaceInvitationInfo(
            id: invitation.id!,
            space: space.id!,
            kind: space.kind,
            role: invitation.role,
            invitedBy: inviters[invitation.invitedBy]?.handle,
            inviterName: inviters[invitation.invitedBy]?.displayName ?? '',
            invitedAt: invitation.invitedAt,
            agent: agents[invitation.authUserId],
          ),
    ];
  }

  /// Joins the space [invitation] invites you, or your agent, to, as it
  /// says (ADR 0049, D1, D4): a member from now on, the space new to you
  /// (ADR 0044, D40). An invitation that isn't yours to answer is one
  /// that doesn't exist (D8).
  Future<SharedSpaceInfo> join(Session session, UuidValue invitation) async {
    final answering = await _answering(session, invitation);
    final grants = spaceGrantsOf(session);
    return await session.db.transaction((transaction) async {
      // Its space's members locked first, as every change of them is.
      final members = await lockedMembers(
        session,
        answering.sharedSpaceId,
        transaction: transaction,
      );
      // DELETE FROM "shared_space_invitation" WHERE "id" = $1 RETURNING …
      final taken = await SharedSpaceInvitation.db.deleteWhere(
        session,
        where: (t) => t.id.equals(answering.id),
        transaction: transaction,
      );
      if (members == null || taken.isEmpty) {
        throw SharedSpaceNotFoundException(what: 'invitation');
      }
      // A member already (by a link meanwhile) keeps the role they have.
      final role =
          members
              .where((member) => member.authUserId == answering.authUserId)
              .firstOrNull
              ?.role ??
          (await addMember(
            session,
            grants,
            answering.sharedSpaceId,
            answering.authUserId,
            answering.role,
            addedBy: answering.invitedBy,
            transaction: transaction,
          )).role;
      // SELECT … FROM "shared_space" WHERE "id" = $1
      final space = (await SharedSpace.db.findById(
        session,
        answering.sharedSpaceId,
        transaction: transaction,
      ))!;
      return _info(space, role);
    });
  }

  /// Declines [invitation] for you, or your agent (ADR 0049, D3): it goes,
  /// and nothing records it. One that isn't yours to answer is one that
  /// doesn't exist (D8).
  Future<void> decline(Session session, UuidValue invitation) async {
    final answering = await _answering(session, invitation);
    // DELETE FROM "shared_space_invitation" WHERE "id" = $1
    await SharedSpaceInvitation.db.deleteWhere(
      session,
      where: (t) => t.id.equals(answering.id),
    );
  }

  /// Mails an invitation to [space] as [role] to [address], worded in
  /// [language] (D37, D38): whoever opens its link and proves the address
  /// with a mailed code joins, within 14 days. Who may invite by handle may
  /// invite so, naming themselves by their handle in the mail
  /// ([SharedSpaceRefusal.handleNeeded] without one). The instance keeps
  /// only the address's keyed hash: the space's members see "invited by
  /// email", and inviting the address again mails a new link, the old one
  /// ending. A mail's refusals are `EmailSignInRefusedException`'s, as a
  /// code's: no address, too many mails, a mail that couldn't be sent.
  Future<SharedSpaceMemberInfo> inviteByEmail(
    Session session,
    UuidValue space,
    String address,
    SharedSpaceRole role,
    String language,
  ) async {
    final person = _caller(session);
    spaceGrantsOf(session);
    if (role == SharedSpaceRole.owner) {
      throw SharedSpaceRefusedException(reason: SharedSpaceRefusal.ownerRole);
    }
    await session.db.transaction(
      (transaction) => _mayInvite(session, space, person, transaction),
    );
    final profile = await profileOf(session, person);
    if (profile == null) {
      throw SharedSpaceRefusedException(
        reason: SharedSpaceRefusal.handleNeeded,
      );
    }
    final token = newJoinToken();
    final invitedAt = clock.now().toUtc();
    // Mailed through the register, over the network on a member: before the
    // transaction, which holds the space's row.
    final hash = await AccountRegister.of(session.serverpod)
        .sendSpaceInvitation(
          session,
          address: address,
          language: language,
          inviter: profile.displayName.isEmpty
              ? '@${profile.handle}'
              : '${profile.displayName} (@${profile.handle})',
          app: HalkyonBase.of(session.serverpod).appName,
          link: joinPageUrl(session.serverpod, token),
          lapsesAt: invitedAt.add(emailInvitationLifetime),
          network: networkOf(session),
        );
    final invitation = await session.db.transaction((transaction) async {
      await _mayInvite(session, space, person, transaction);
      // DELETE FROM "shared_space_email_invitation"
      //   WHERE "sharedSpaceId" = $1 AND "addressHash" = $2
      await SharedSpaceEmailInvitation.db.deleteWhere(
        session,
        where: (t) =>
            t.sharedSpaceId.equals(space) & t.addressHash.equals(hash),
        transaction: transaction,
      );
      // INSERT INTO "shared_space_email_invitation" (…) VALUES (…)
      return await SharedSpaceEmailInvitation.db.insertRow(
        session,
        SharedSpaceEmailInvitation(
          sharedSpaceId: space,
          addressHash: hash,
          tokenHash: joinTokenHash(token),
          role: role,
          invitedBy: person,
          invitedAt: invitedAt,
        ),
        transaction: transaction,
      );
    });
    return SharedSpaceMemberInfo(
      id: invitation.id!,
      displayName: '',
      role: role,
      invited: true,
      you: false,
      byEmail: true,
    );
  }

  /// What the link of [token] invites to (D39): a mailed invitation still
  /// holding, or a space's own link while it is on; whether you are in it
  /// already. [SharedSpaceNotFoundException] (`invitation`) for neither,
  /// alike for a token that never was, has lapsed or was switched off.
  Future<SharedSpaceJoinPreview> preview(Session session, String token) async =>
      await joinPreview(session, token, viewer: _caller(session)) ??
      (throw SharedSpaceNotFoundException(what: 'invitation'));

  /// Joins the space the invitation mailed with [token] is to, as its role,
  /// once [code], mailed for [request] (`emailCode.sendCode`, for
  /// `EmailCodePurpose.joinSpace`), proves the address it was mailed to
  /// (D37); the invitation goes. Refused for a code proving another address
  /// ([SharedSpaceRefusal.otherAddress]), and as `proveAddressCode` for a
  /// wrong code; [SharedSpaceNotFoundException] (`invitation`) as [preview].
  /// You keep your role where you are a member already.
  Future<SharedSpaceInfo> acceptEmailInvitation(
    Session session,
    String token,
    UuidValue request,
    String code,
  ) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    // SELECT … FROM "shared_space_email_invitation" WHERE "tokenHash" = $1
    final invitation = await SharedSpaceEmailInvitation.db.findFirstRow(
      session,
      where: (t) => t.tokenHash.equals(joinTokenHash(token)),
    );
    if (invitation == null || !invitationHolds(invitation, clock.now())) {
      throw SharedSpaceNotFoundException(what: 'invitation');
    }
    final proven = await AccountRegister.of(session.serverpod).proveAddressCode(
      session,
      request: request,
      code: code,
      purpose: EmailCodePurpose.joinSpace,
    );
    if (proven != invitation.addressHash) {
      throw SharedSpaceRefusedException(
        reason: SharedSpaceRefusal.otherAddress,
      );
    }
    return await session.db.transaction((transaction) async {
      // DELETE FROM "shared_space_email_invitation" WHERE "id" = $1
      final taken = await SharedSpaceEmailInvitation.db.deleteWhere(
        session,
        where: (t) => t.id.equals(invitation.id),
        transaction: transaction,
      );
      if (taken.isEmpty) {
        // Taken meanwhile, or the space went with it.
        throw SharedSpaceNotFoundException(what: 'invitation');
      }
      return await _join(
        session,
        grants,
        invitation.sharedSpaceId,
        person,
        invitation.role,
        transaction: transaction,
      );
    });
  }

  /// The link of [space] while someone may join by it (D39); null while
  /// not. Whoever may invite reads it.
  Future<String?> joinLink(Session session, UuidValue space) async {
    final person = _caller(session);
    await session.db.transaction(
      (transaction) => _mayInvite(session, space, person, transaction),
    );
    // SELECT … FROM "shared_space" WHERE "id" = $1
    final row = await SharedSpace.db.findById(session, space);
    return switch (row) {
      SharedSpace(joinByLink: true, :final joinToken?) =>
        '${joinPageUrl(
          session.serverpod,
          joinToken,
        )}',
      _ => null,
    };
  }

  /// Switches [space]'s link on, with a new token, or off, ending it for
  /// good (D5, D39); the Owner's. Returns the link while on.
  Future<String?> setJoinLink(
    Session session,
    UuidValue space,
    bool on,
  ) async {
    final person = _caller(session);
    final token = on ? newJoinToken() : null;
    await session.db.transaction((transaction) async {
      final members = await _membersAs(
        session,
        space,
        person,
        transaction: transaction,
      );
      if (members.firstWhere((m) => m.authUserId == person).role !=
          SharedSpaceRole.owner) {
        throw SharedSpaceRefusedException(
          reason: SharedSpaceRefusal.notAllowed,
        );
      }
      // UPDATE "shared_space" SET "joinByLink" = $1, "joinToken" = $2
      //   WHERE "id" = $3
      await SharedSpace.db.updateWhere(
        session,
        columnValues: (t) => [t.joinByLink(on), t.joinToken(token)],
        where: (t) => t.id.equals(space),
        transaction: transaction,
      );
    });
    return token == null ? null : '${joinPageUrl(session.serverpod, token)}';
  }

  /// Joins the space whose link [token] is, as a Viewer (D5, D39); you keep
  /// your role where you are a member already.
  /// [SharedSpaceNotFoundException] (`invitation`) for no such link, or one
  /// switched off.
  Future<SharedSpaceInfo> joinByLink(Session session, String token) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    return await session.db.transaction((transaction) async {
      // SELECT … FROM "shared_space" WHERE "joinToken" = $1 AND "joinByLink"
      final space = await SharedSpace.db.findFirstRow(
        session,
        where: (t) => t.joinToken.equals(token) & t.joinByLink.equals(true),
        transaction: transaction,
      );
      if (space == null) {
        throw SharedSpaceNotFoundException(what: 'invitation');
      }
      return await _join(
        session,
        grants,
        space.id!,
        person,
        SharedSpaceRole.viewer,
        transaction: transaction,
      );
    });
  }

  /// Makes [person] a member of [space] as [role], by themselves (a link, a
  /// mailed invitation), unless they are one already, and takes the
  /// invitation by handle waiting for them there; their membership.
  Future<SharedSpaceInfo> _join(
    Session session,
    SpaceGrants grants,
    UuidValue space,
    UuidValue person,
    SharedSpaceRole role, {
    required Transaction transaction,
  }) async {
    final members = await lockedMembers(
      session,
      space,
      transaction: transaction,
    );
    if (members == null) {
      throw SharedSpaceNotFoundException(what: 'invitation');
    }
    // DELETE FROM "shared_space_invitation"
    //   WHERE "sharedSpaceId" = $1 AND "authUserId" = $2
    await SharedSpaceInvitation.db.deleteWhere(
      session,
      where: (t) => t.sharedSpaceId.equals(space) & t.authUserId.equals(person),
      transaction: transaction,
    );
    final member =
        members.where((m) => m.authUserId == person).firstOrNull ??
        await addMember(
          session,
          grants,
          space,
          person,
          role,
          transaction: transaction,
        );
    // SELECT … FROM "shared_space" WHERE "id" = $1
    final row = (await SharedSpace.db.findById(
      session,
      space,
      transaction: transaction,
    ))!;
    return _info(row, member.role);
  }

  /// Gives the member [member] of [space] the role [role]; the Owner's.
  /// The Owner's own role passes only by handing on ([handOn]).
  Future<void> setRole(
    Session session,
    UuidValue space,
    UuidValue member,
    SharedSpaceRole role,
  ) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    await session.db.transaction((transaction) async {
      final target = await _asOwner(
        session,
        space,
        person,
        member,
        transaction: transaction,
      );
      if (role == SharedSpaceRole.owner) {
        throw SharedSpaceRefusedException(
          reason: SharedSpaceRefusal.ownerRole,
        );
      }
      switch (target) {
        case final SharedSpaceMember target:
          await changeRole(
            session,
            grants,
            target,
            role,
            transaction: transaction,
          );
        case final SharedSpaceInvitation invitation:
          // UPDATE "shared_space_invitation" SET "role" = $1 WHERE "id" = $2
          await SharedSpaceInvitation.db.updateRow(
            session,
            invitation.copyWith(role: role),
            columns: (t) => [t.role],
            transaction: transaction,
          );
        case final SharedSpaceEmailInvitation invitation:
          // UPDATE "shared_space_email_invitation" SET "role" = $1
          //   WHERE "id" = $2
          await SharedSpaceEmailInvitation.db.updateRow(
            session,
            invitation.copyWith(role: role),
            columns: (t) => [t.role],
            transaction: transaction,
          );
      }
    });
  }

  /// Removes the member or invitation [member] from [space]; the Owner's.
  Future<void> remove(
    Session session,
    UuidValue space,
    UuidValue member,
  ) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    await session.db.transaction((transaction) async {
      switch (await _asOwner(
        session,
        space,
        person,
        member,
        transaction: transaction,
      )) {
        case final SharedSpaceMember target:
          await removeMember(
            session,
            grants,
            target,
            transaction: transaction,
          );
        case final SharedSpaceInvitation invitation:
          // DELETE FROM "shared_space_invitation" WHERE "id" = $1
          await SharedSpaceInvitation.db.deleteRow(
            session,
            invitation,
            transaction: transaction,
          );
        case final SharedSpaceEmailInvitation invitation:
          // DELETE FROM "shared_space_email_invitation" WHERE "id" = $1
          await SharedSpaceEmailInvitation.db.deleteRow(
            session,
            invitation,
            transaction: transaction,
          );
      }
    });
  }

  /// Makes the member [member] the Owner of [space], and you, its Owner, an
  /// Editor.
  Future<void> handOn(
    Session session,
    UuidValue space,
    UuidValue member,
  ) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    await session.db.transaction(
      (transaction) => _handOn(
        session,
        grants,
        space,
        person,
        member,
        transaction: transaction,
      ),
    );
  }

  /// Leaves [space]. Its Owner names the member who takes it on
  /// ([nextOwner]) and leaves only then (ADR 0044, D11); its only member
  /// deletes it instead ([delete]).
  Future<void> leave(
    Session session,
    UuidValue space, {
    UuidValue? nextOwner,
  }) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    await session.db.transaction((transaction) async {
      final members = await _membersAs(
        session,
        space,
        person,
        transaction: transaction,
      );
      if (members.length == 1) {
        throw SharedSpaceRefusedException(
          reason: SharedSpaceRefusal.lastMember,
        );
      }
      final caller = members.firstWhere((m) => m.authUserId == person);
      if (caller.role == SharedSpaceRole.owner) {
        if (nextOwner == null) {
          throw SharedSpaceRefusedException(
            reason: SharedSpaceRefusal.nextOwnerNeeded,
          );
        }
        await _handOn(
          session,
          grants,
          space,
          person,
          nextOwner,
          transaction: transaction,
        );
      }
      await removeMember(session, grants, caller, transaction: transaction);
    });
  }

  /// Deletes [space] with everything in it; its Owner's.
  Future<void> delete(Session session, UuidValue space) async {
    final person = _caller(session);
    final grants = spaceGrantsOf(session);
    await session.db.transaction((transaction) async {
      final members = await _membersAs(
        session,
        space,
        person,
        transaction: transaction,
      );
      if (members.firstWhere((m) => m.authUserId == person).role !=
          SharedSpaceRole.owner) {
        throw SharedSpaceRefusedException(
          reason: SharedSpaceRefusal.notAllowed,
        );
      }
      await deleteSpace(session, grants, space, transaction: transaction);
    });
  }

  /// The members of [space], locked, where [person] may invite to it: its
  /// Owner, or any member where it lets members invite.
  Future<List<SharedSpaceMember>> _mayInvite(
    Session session,
    UuidValue space,
    UuidValue person,
    Transaction transaction,
  ) async {
    final members = await _membersAs(
      session,
      space,
      person,
      transaction: transaction,
    );
    if (members.firstWhere((m) => m.authUserId == person).role !=
        SharedSpaceRole.owner) {
      // SELECT … FROM "shared_space" WHERE "id" = $1
      final row = await SharedSpace.db.findById(
        session,
        space,
        transaction: transaction,
      );
      if (!(row?.membersInvite ?? false)) {
        throw SharedSpaceRefusedException(
          reason: SharedSpaceRefusal.notAllowed,
        );
      }
    }
    return members;
  }

  Future<void> _handOn(
    Session session,
    SpaceGrants grants,
    UuidValue space,
    UuidValue person,
    UuidValue member, {
    required Transaction transaction,
  }) async {
    final target = await _asOwner(
      session,
      space,
      person,
      member,
      transaction: transaction,
    );
    if (target is! SharedSpaceMember) {
      // Someone invited isn't a member yet.
      throw SharedSpaceNotFoundException(what: 'member');
    }
    if ((await agentsHere(
      session,
      {target.authUserId},
      transaction: transaction,
    )).isNotEmpty) {
      throw SharedSpaceRefusedException(
        reason: SharedSpaceRefusal.agentOwner,
      );
    }
    // SELECT … FROM "shared_space_member"
    //   WHERE "sharedSpaceId" = $1 AND "authUserId" = $2
    final owner = (await SharedSpaceMember.db.findFirstRow(
      session,
      where: (t) => t.sharedSpaceId.equals(space) & t.authUserId.equals(person),
      transaction: transaction,
    ))!;
    await changeRole(
      session,
      grants,
      owner,
      SharedSpaceRole.editor,
      transaction: transaction,
    );
    await changeRole(
      session,
      grants,
      target,
      SharedSpaceRole.owner,
      transaction: transaction,
    );
  }

  /// The members of [space], locked, where [person] is one of them;
  /// [SharedSpaceNotFoundException] otherwise.
  Future<List<SharedSpaceMember>> _membersAs(
    Session session,
    UuidValue space,
    UuidValue person, {
    required Transaction transaction,
  }) async {
    final members = await lockedMembers(
      session,
      space,
      transaction: transaction,
    );
    if (members == null || !members.any((m) => m.authUserId == person)) {
      throw SharedSpaceNotFoundException(what: 'space');
    }
    return members;
  }

  /// The member or invitation [id] of [space], where [person] is its Owner
  /// and [id] isn't them: [SharedSpaceNotFoundException] for a space they
  /// aren't in or no such member there, refused for a member who isn't the
  /// Owner, or for the Owner themselves.
  Future<Object> _asOwner(
    Session session,
    UuidValue space,
    UuidValue person,
    UuidValue id, {
    required Transaction transaction,
  }) async {
    final members = await _membersAs(
      session,
      space,
      person,
      transaction: transaction,
    );
    if (members.firstWhere((m) => m.authUserId == person).role !=
        SharedSpaceRole.owner) {
      throw SharedSpaceRefusedException(reason: SharedSpaceRefusal.notAllowed);
    }
    for (final member in members) {
      if (member.id == id) {
        if (member.authUserId == person) {
          throw SharedSpaceRefusedException(reason: SharedSpaceRefusal.self);
        }
        return member;
      }
    }
    // SELECT … FROM "shared_space_invitation"
    //   WHERE "id" = $1 AND "sharedSpaceId" = $2
    final invitation = await SharedSpaceInvitation.db.findFirstRow(
      session,
      where: (t) => t.id.equals(id) & t.sharedSpaceId.equals(space),
      transaction: transaction,
    );
    // SELECT … FROM "shared_space_email_invitation"
    //   WHERE "id" = $1 AND "sharedSpaceId" = $2
    return invitation ??
        await SharedSpaceEmailInvitation.db.findFirstRow(
          session,
          where: (t) => t.id.equals(id) & t.sharedSpaceId.equals(space),
          transaction: transaction,
        ) ??
        (throw SharedSpaceNotFoundException(what: 'member'));
  }

  SharedSpaceInfo _info(SharedSpace space, SharedSpaceRole role) =>
      SharedSpaceInfo(
        id: space.id!,
        kind: space.kind,
        role: role,
        createdAt: space.createdAt,
      );

  UuidValue _caller(Session session) => session.authenticated!.authUserId;

  /// The invitation [id], where the caller answers it (ADR 0049, D8): it
  /// invites them, or an agent they own, and they are no agent.
  Future<SharedSpaceInvitation> _answering(
    Session session,
    UuidValue id,
  ) async {
    final person = _caller(session);
    // SELECT … FROM "shared_space_invitation" WHERE "id" = $1
    final invitation = await SharedSpaceInvitation.db.findById(session, id);
    if (invitation == null ||
        session.authenticated!.scopes.contains(agentScope) ||
        (invitation.authUserId != person &&
            (await AccountRegister.of(session.serverpod).agentOwners(
                  session,
                  {invitation.authUserId},
                ))[invitation.authUserId] !=
                person)) {
      throw SharedSpaceNotFoundException(what: 'invitation');
    }
    return invitation;
  }
}
