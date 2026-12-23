import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_content/src/shared_space/shared_space_gateway.dart';
import 'package:halkyone_content/src/shared_space/space_member.dart';

/// [SharedSpaceGateway] on halkyone_base's `sharedSpace` endpoint.
class ServerpodSharedSpaceGateway(final protocol.Caller _base)
    implements SharedSpaceGateway {
  @override
  Future<String> create(String kind) =>
      _refusing(() async => (await _base.sharedSpace.create(kind)).id.uuid);

  @override
  Future<List<SpaceInfo>> mine() => _refusing(
    () async => [
      for (final space in await _base.sharedSpace.mine()) _info(space),
    ],
  );

  @override
  Future<List<SpaceMember>> members(String space) => _refusing(
    () async => [
      for (final member in await _base.sharedSpace.members(_id(space)))
        _member(member),
    ],
  );

  @override
  Future<SpaceMember> invite(String space, String handle, SpaceRole role) =>
      _refusing(
        () async => _member(
          await _base.sharedSpace.invite(_id(space), handle, _theirs(role)),
        ),
      );

  @override
  Future<List<SpaceInvitation>> invitations() => _refusing(
    () async => [
      for (final invitation in await _base.sharedSpace.invitations())
        SpaceInvitation(
          id: invitation.id.uuid,
          space: invitation.space.uuid,
          kind: invitation.kind,
          role: _role(invitation.role),
          invitedBy: invitation.invitedBy,
          inviterName: invitation.inviterName,
          invitedAt: invitation.invitedAt,
          agent: invitation.agent,
        ),
    ],
  );

  @override
  Future<SpaceInfo> join(String invitation) => _refusing(
    () async => _info(await _base.sharedSpace.join(_id(invitation))),
  );

  @override
  Future<void> decline(String invitation) =>
      _refusing(() => _base.sharedSpace.decline(_id(invitation)));

  @override
  Future<SpaceMember> inviteByEmail(
    String space,
    String address,
    SpaceRole role,
    String language,
  ) => _refusing(
    () async => _member(
      await _base.sharedSpace.inviteByEmail(
        _id(space),
        address,
        _theirs(role),
        language,
      ),
    ),
  );

  @override
  Future<SpaceJoinPreview> preview(String token) => _refusing(() async {
    final preview = await _base.sharedSpace.preview(token);
    return SpaceJoinPreview(
      kind: preview.kind,
      role: _role(preview.role),
      byEmail: preview.byEmail,
      inviterHandle: preview.inviterHandle,
      inviterName: preview.inviterName,
      lapsesAt: preview.lapsesAt,
      member: preview.member,
    );
  });

  @override
  Future<String> sendJoinCode(String address, {required String language}) =>
      _refusing(
        () async => (await _base.emailCode.sendCode(
          address: address,
          language: language,
          purpose: protocol.EmailCodePurpose.joinSpace,
        )).uuid,
      );

  @override
  Future<SpaceInfo> acceptEmailInvitation(
    String token, {
    required String request,
    required String code,
  }) => _refusing(
    () async => _info(
      await _base.sharedSpace.acceptEmailInvitation(token, _id(request), code),
    ),
  );

  @override
  Future<String?> joinLink(String space) =>
      _refusing(() => _base.sharedSpace.joinLink(_id(space)));

  @override
  Future<String?> setJoinLink(String space, {required bool on}) =>
      _refusing(() => _base.sharedSpace.setJoinLink(_id(space), on));

  @override
  Future<SpaceInfo> joinByLink(String token) => _refusing(
    () async => _info(await _base.sharedSpace.joinByLink(token)),
  );

  @override
  Future<void> markSeen(String space) =>
      _refusing(() => _base.sharedSpace.markSeen(_id(space)));

  @override
  Future<void> setRole(String space, String member, SpaceRole role) =>
      _refusing(
        () => _base.sharedSpace.setRole(_id(space), _id(member), _theirs(role)),
      );

  @override
  Future<void> remove(String space, String member) =>
      _refusing(() => _base.sharedSpace.remove(_id(space), _id(member)));

  @override
  Future<void> handOn(String space, String member) =>
      _refusing(() => _base.sharedSpace.handOn(_id(space), _id(member)));

  @override
  Future<void> leave(String space, {String? nextOwner}) => _refusing(
    () => _base.sharedSpace.leave(
      _id(space),
      nextOwner: nextOwner == null ? null : _id(nextOwner),
    ),
  );

  @override
  Future<void> delete(String space) =>
      _refusing(() => _base.sharedSpace.delete(_id(space)));

  /// [call], its refusals as [SpaceRefused].
  static Future<T> _refusing<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on protocol.SharedSpaceRefusedException catch (refused) {
      throw SpaceRefused(switch (refused.reason) {
        protocol.SharedSpaceRefusal.unavailable => SpaceRefusal.unavailable,
        protocol.SharedSpaceRefusal.notAllowed => SpaceRefusal.notAllowed,
        protocol.SharedSpaceRefusal.noSuchHandle => SpaceRefusal.noSuchHandle,
        protocol.SharedSpaceRefusal.alreadyMember => SpaceRefusal.alreadyMember,
        protocol.SharedSpaceRefusal.ownerRole => SpaceRefusal.ownerRole,
        protocol.SharedSpaceRefusal.self => SpaceRefusal.self,
        protocol.SharedSpaceRefusal.nextOwnerNeeded =>
          SpaceRefusal.nextOwnerNeeded,
        protocol.SharedSpaceRefusal.lastMember => SpaceRefusal.lastMember,
        protocol.SharedSpaceRefusal.handleNeeded => SpaceRefusal.handleNeeded,
        protocol.SharedSpaceRefusal.otherAddress => SpaceRefusal.otherAddress,
        protocol.SharedSpaceRefusal.agentOwner => SpaceRefusal.agentOwner,
      });
    } on protocol.SharedSpaceNotFoundException {
      throw const SpaceRefused(SpaceRefusal.notFound);
    } on protocol.EmailSignInRefusedException catch (refused) {
      throw SpaceRefused(switch (refused.reason) {
        protocol.EmailSignInRefusal.unavailable => SpaceRefusal.unavailable,
        protocol.EmailSignInRefusal.notAnAddress => SpaceRefusal.notAnAddress,
        protocol.EmailSignInRefusal.tooManyCodes => SpaceRefusal.tooManyMails,
        protocol.EmailSignInRefusal.mailFailed => SpaceRefusal.mailFailed,
        protocol.EmailSignInRefusal.wrongCode => SpaceRefusal.wrongCode,
        _ => SpaceRefusal.codeExpired,
      });
    }
  }

  static SpaceInfo _info(protocol.SharedSpaceInfo space) => (
    id: space.id.uuid,
    kind: space.kind,
    role: _role(space.role),
    isNew: space.isNew,
    sharedBy: space.sharedBy,
  );

  static SpaceMember _member(protocol.SharedSpaceMemberInfo member) =>
      SpaceMember(
        id: member.id.uuid,
        handle: member.handle,
        displayName: member.displayName,
        role: _role(member.role),
        joinedAt: member.joinedAt,
        invited: member.invited,
        you: member.you,
        byEmail: member.byEmail,
        agent: member.agent,
        avatarUrl: member.avatarUrl,
      );

  static SpaceRole _role(protocol.SharedSpaceRole role) => switch (role) {
    protocol.SharedSpaceRole.owner => SpaceRole.owner,
    protocol.SharedSpaceRole.editor => SpaceRole.editor,
    protocol.SharedSpaceRole.viewer => SpaceRole.viewer,
  };

  static protocol.SharedSpaceRole _theirs(SpaceRole role) => switch (role) {
    SpaceRole.owner => protocol.SharedSpaceRole.owner,
    SpaceRole.editor => protocol.SharedSpaceRole.editor,
    SpaceRole.viewer => protocol.SharedSpaceRole.viewer,
  };

  static protocol.UuidValue _id(String id) =>
      protocol.UuidValue.withValidation(id);
}
