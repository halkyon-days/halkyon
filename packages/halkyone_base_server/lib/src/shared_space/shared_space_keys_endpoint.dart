import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/profile/profiles.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// The data keys of a space you share, each sealed on a device to one
/// member (ADR 0044, D3): the members' public keys to seal to and pin
/// (D18), the keys a member still lacks, sealing them, and your own. The
/// instance keeps what devices sealed and never opens it. Only for people
/// with an identity; a space you aren't a member of can't be told from one
/// that doesn't exist ([SharedSpaceNotFoundException]).
class SharedSpaceKeysEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// The public keys of [space]'s members who have keys, you among them,
  /// as the register keeps them.
  Future<List<SharedSpaceMemberKeys>> memberKeys(
    Session session,
    UuidValue space,
  ) async {
    final members = await _membersAsCaller(session, space);
    final people = {for (final member in members) member.authUserId};
    final (keys, profiles) = await (
      AccountRegister.of(session.serverpod).publicKeysOf(session, people),
      profilesOf(session, people),
    ).wait;
    return [
      for (final member in members)
        if (keys[member.authUserId] case final keys?)
          SharedSpaceMemberKeys(
            person: member.authUserId,
            member: member.id,
            handle: profiles[member.authUserId]?.handle,
            encryption: keys.encryption,
            signing: keys.signing,
          ),
    ];
  }

  /// The keys of [space] you hold that members who have keys lack, for
  /// your device to seal to them; none while you may not seal ([seal]).
  Future<List<SharedSpaceKeyNeed>> keysNeeded(
    Session session,
    UuidValue space,
  ) async {
    final person = _caller(session);
    final members = await _membersAsCaller(session, space);
    if (!_writes(members, person)) {
      return const [];
    }
    // SELECT … FROM "shared_space_key" WHERE "sharedSpaceId" = $1
    final sealed = await SharedSpaceKey.db.find(
      session,
      where: (t) => t.sharedSpaceId.equals(space),
    );
    final held = {
      for (final key in sealed)
        if (key.recipientId == person) key.keyId,
    };
    final keys = await AccountRegister.of(session.serverpod).publicKeysOf(
      session,
      {for (final member in members) member.authUserId},
    );
    return [
      for (final keyId in held.toList()..sort())
        for (final member in members)
          if (keys.containsKey(member.authUserId) &&
              !sealed.any(
                (key) =>
                    key.keyId == keyId && key.recipientId == member.authUserId,
              ))
            SharedSpaceKeyNeed(keyId: keyId, person: member.authUserId),
    ];
  }

  /// Keeps [keys], each sealed on your device to the member it names, as
  /// sealed by you; one a member has already stays as it was, as does the
  /// first of two the call names alike. Refused for a
  /// Viewer: only those who write, the Owner and Editors, seal keys, so a
  /// reader can't hand a newcomer a key of their own making.
  /// A key the space never had ends its being due a new one ([rollDue]).
  Future<void> seal(
    Session session,
    UuidValue space,
    List<SharedSpaceSealedKey> keys,
  ) async {
    final person = _caller(session);
    final members = await _membersAsCaller(session, space);
    if (!_writes(members, person)) {
      throw SharedSpaceRefusedException(reason: SharedSpaceRefusal.notAllowed);
    }
    final memberIds = {for (final member in members) member.authUserId};
    if (keys.any((key) => !memberIds.contains(key.person))) {
      throw SharedSpaceNotFoundException(what: 'member');
    }
    final now = clock.now().toUtc();
    await session.db.transaction((transaction) async {
      // The space's row held, so two devices sealing at once take turns.
      // SELECT … FROM "shared_space" WHERE "id" = $1 FOR UPDATE
      final row = await SharedSpace.db.findById(
        session,
        space,
        transaction: transaction,
        lockMode: LockMode.forUpdate,
      );
      // SELECT … FROM "shared_space_key" WHERE "sharedSpaceId" = $1
      final there = {
        for (final key in await SharedSpaceKey.db.find(
          session,
          where: (t) => t.sharedSpaceId.equals(space),
          transaction: transaction,
        ))
          (key.keyId, key.recipientId),
      };
      final added = <(String, UuidValue)>{};
      // INSERT INTO "shared_space_key" (…) VALUES (…), …
      await SharedSpaceKey.db.insert(session, [
        for (final key in keys)
          if (!there.contains((key.keyId, key.person)) &&
              added.add((key.keyId, key.person)))
            SharedSpaceKey(
              sharedSpaceId: space,
              keyId: key.keyId,
              recipientId: key.person,
              sealedKey: key.sealedKey,
              sealedBy: person,
              createdAt: now,
            ),
      ], transaction: transaction);
      // A key the space never had is the one a roll made (D34).
      final known = {for (final (keyId, _) in there) keyId};
      if ((row?.keyRollDue ?? false) &&
          added.any((key) => !known.contains(key.$1))) {
        // UPDATE "shared_space" SET "keyRollDue" = FALSE WHERE "id" = $1
        await SharedSpace.db.updateRow(
          session,
          row!.copyWith(keyRollDue: false),
          columns: (t) => [t.keyRollDue],
          transaction: transaction,
        );
      }
    });
  }

  /// Whether [space] is due a new key, as a member went since its latest
  /// was made (ADR 0044, D22, D33): for your device to make one and seal
  /// it to the members. Never for a Viewer, who seals none ([seal]).
  Future<bool> rollDue(Session session, UuidValue space) async {
    final person = _caller(session);
    final members = await _membersAsCaller(session, space);
    if (!_writes(members, person)) {
      return false;
    }
    // SELECT … FROM "shared_space" WHERE "id" = $1
    final row = await SharedSpace.db.findById(session, space);
    return row?.keyRollDue ?? false;
  }

  /// The keys of [space] sealed to you, each naming who sealed it.
  Future<List<SharedSpaceSealedKey>> mine(
    Session session,
    UuidValue space,
  ) async {
    final person = _caller(session);
    await _membersAsCaller(session, space);
    // SELECT … FROM "shared_space_key"
    //   WHERE "sharedSpaceId" = $1 AND "recipientId" = $2
    return [
      for (final key in await SharedSpaceKey.db.find(
        session,
        where: (t) =>
            t.sharedSpaceId.equals(space) & t.recipientId.equals(person),
        orderBy: (t) => t.createdAt,
      ))
        SharedSpaceSealedKey(
          keyId: key.keyId,
          person: key.sealedBy,
          sealedKey: key.sealedKey,
        ),
    ];
  }

  /// The members of [space] where the caller is one of them;
  /// [SharedSpaceNotFoundException] otherwise.
  Future<List<SharedSpaceMember>> _membersAsCaller(
    Session session,
    UuidValue space,
  ) async {
    final person = _caller(session);
    // SELECT … FROM "shared_space_member" WHERE "sharedSpaceId" = $1
    //   ORDER BY "joinedAt"
    final members = await SharedSpaceMember.db.find(
      session,
      where: (t) => t.sharedSpaceId.equals(space),
      orderBy: (t) => t.joinedAt,
    );
    if (!members.any((member) => member.authUserId == person)) {
      throw SharedSpaceNotFoundException(what: 'space');
    }
    return members;
  }

  /// Whether [person] writes in the space of [members]: its Owner or an
  /// Editor.
  bool _writes(List<SharedSpaceMember> members, UuidValue person) =>
      members.firstWhere((member) => member.authUserId == person).role !=
      SharedSpaceRole.viewer;

  UuidValue _caller(Session session) => session.authenticated!.authUserId;
}
