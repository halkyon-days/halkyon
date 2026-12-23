import 'package:clock/clock.dart';
import 'package:halkyone_content/src/shared_space/shared_space_gateway.dart';
import 'package:halkyone_content/src/shared_space/space_member.dart';
import 'package:halkyone_content/src/testing/fake_shared_keys_gateway.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show PublicKeys;

typedef _Member = ({
  String id,
  String person,
  SpaceRole role,
  DateTime joined,
  String? addedBy,
  bool isNew,
});

/// The instance's shared spaces in memory, as halkyone_base keeps them, its
/// members kept in step with [keys] (their public keys, the keys sealed to
/// them): people known by account and handle, spaces with their Owner,
/// Editors and Viewers, and the Owner's rules, invitations mailed (D37,
/// D38: [mailed], each code to join in [codeFor]) and links (D39), and what
/// is new to whom (D40), and invitations by handle waiting for Join or
/// Decline (ADR 0049), an agent's for its owner ([agentOwners]). Each
/// person reaches it through their own [as].
class FakeSharedSpaceServer(
  /// The keys of the spaces' members, which this keeps in step.
  final FakeSharedKeysServer keys,
) {
  final _people =
      <String, ({String handle, PublicKeys? keys, String? avatarUrl})>{};
  final _waiting =
      <
        ({
          String id,
          String space,
          String person,
          SpaceRole role,
          String by,
          DateTime at,
        })
      >[];
  final _spaces = <String, ({String kind, List<_Member> members})>{};
  var _next = 0;
  final _invitations =
      <
        String,
        ({String id, String space, String address, SpaceRole role, String by})
      >{};
  final _codes = <String, ({String address, String code})>{};
  final _links = <String, String>{};

  /// The invitations mailed, in order: to whom and the link's token.
  final mailed = <({String address, String token})>[];

  /// The last code mailed to [address] to join.
  String codeFor(String address) =>
      _codes.values.lastWhere((mail) => mail.address == address).code;

  /// Whether a mail to an address is refused, as a mail service down.
  bool mailRefused = false;

  /// The spaces made, by id, in order.
  Iterable<String> get spaces => _spaces.keys;

  /// Makes [person] known by [handle], with their public [keys] and their
  /// profile's [avatarUrl].
  void addPerson(
    String person, {
    required String handle,
    PublicKeys? keys,
    String? avatarUrl,
  }) => _people[person] = (handle: handle, keys: keys, avatarUrl: avatarUrl);

  /// The people known here who are agents (ADR 0044, D44): they own no
  /// space.
  final agents = <String>{};

  /// Each agent's owner, by agent, who answers its invitations (ADR 0049,
  /// D4).
  final agentOwners = <String, String>{};

  /// [person] joins every space they are invited to by handle (ADR 0049):
  /// for tests that start with members.
  Future<void> joinAll(String person) async {
    final gateway = as(person);
    for (final invitation in await gateway.invitations()) {
      await gateway.join(invitation.id);
    }
  }

  /// The gateway as [person] reaches it.
  SharedSpaceGateway as(String person) => _View(this, person);

  String _id(String what) => '$what-${++_next}';

  List<_Member> _membersAs(String space, String person) {
    final members = _spaces[space]?.members;
    if (members == null || !members.any((m) => m.person == person)) {
      throw const SpaceRefused(SpaceRefusal.notFound);
    }
    return members;
  }

  /// The members of [space], where [person] is its Owner.
  List<_Member> _asOwner(String space, String person) {
    final members = _membersAs(space, person);
    if (members.firstWhere((m) => m.person == person).role != SpaceRole.owner) {
      throw const SpaceRefused(SpaceRefusal.notAllowed);
    }
    return members;
  }

  /// The member [id] of [members], not [person] themselves.
  int _other(List<_Member> members, String id, String person) {
    final at = members.indexWhere((m) => m.id == id);
    if (at < 0) {
      throw const SpaceRefused(SpaceRefusal.notFound);
    }
    if (members[at].person == person) {
      throw const SpaceRefused(SpaceRefusal.self);
    }
    return at;
  }

  void _join(String space, String person, SpaceRole role, {String? by}) {
    final id = _id('member');
    _spaces[space]!.members.add((
      id: id,
      person: person,
      role: role,
      joined: clock.now().toUtc(),
      addedBy: by,
      isNew: by != null && by != person,
    ));
    keys.addMember(
      space,
      person,
      keys: _people[person]?.keys,
      writes: role.writes,
      handle: _people[person]?.handle,
      member: id,
    );
  }

  void _setRole(String space, int at, SpaceRole role) {
    final members = _spaces[space]!.members;
    final member = members[at];
    members[at] = (
      id: member.id,
      person: member.person,
      role: role,
      joined: member.joined,
      addedBy: member.addedBy,
      isNew: member.isNew,
    );
    keys.addMember(
      space,
      member.person,
      keys: _people[member.person]?.keys,
      writes: role.writes,
      handle: _people[member.person]?.handle,
      member: member.id,
    );
  }

  SpaceInfo _info(String space, _Member member) => (
    id: space,
    kind: _spaces[space]!.kind,
    role: member.role,
    isNew: member.isNew,
    sharedBy: member.isNew ? _people[member.addedBy]?.handle : null,
  );

  /// Makes [person] a member of [space] as [role] by themselves, unless they
  /// are one; their membership.
  SpaceInfo _joinBy(String space, String person, SpaceRole role) {
    final members = _spaces[space]?.members;
    if (members == null) {
      throw const SpaceRefused(SpaceRefusal.notFound);
    }
    if (!members.any((m) => m.person == person)) {
      _join(space, person, role);
    }
    return _info(space, members.firstWhere((m) => m.person == person));
  }

  void _leave(String space, int at) {
    final member = _spaces[space]!.members.removeAt(at);
    keys.removeMember(space, member.person);
  }
}

class _View(final FakeSharedSpaceServer _server, final String _person)
    implements SharedSpaceGateway {
  @override
  Future<String> create(String kind) async {
    final space = _server._id('space');
    _server._spaces[space] = (kind: kind, members: []);
    _server._join(space, _person, SpaceRole.owner);
    return space;
  }

  @override
  Future<List<SpaceInfo>> mine() async => [
    for (final MapEntry(key: id, value: space) in _server._spaces.entries)
      for (final member in space.members)
        if (member.person == _person) _server._info(id, member),
  ];

  @override
  Future<List<SpaceMember>> members(String space) async => [
    for (final member in _server._membersAs(space, _person))
      SpaceMember(
        id: member.id,
        handle: _server._people[member.person]?.handle,
        displayName: '',
        role: member.role,
        joinedAt: member.joined,
        invited: false,
        you: member.person == _person,
        agent: _server.agents.contains(member.person),
        avatarUrl: _server._people[member.person]?.avatarUrl,
      ),
    for (final invitation in _server._waiting)
      if (invitation.space == space)
        SpaceMember(
          id: invitation.id,
          handle: _server._people[invitation.person]?.handle,
          displayName: '',
          role: invitation.role,
          joinedAt: null,
          invited: true,
          you: false,
          agent: _server.agents.contains(invitation.person),
          // As the instance gives them, invited or joined.
          avatarUrl: _server._people[invitation.person]?.avatarUrl,
        ),
    for (final invitation in _server._invitations.values)
      if (invitation.space == space)
        SpaceMember(
          id: invitation.id,
          handle: null,
          displayName: '',
          role: invitation.role,
          joinedAt: null,
          invited: true,
          you: false,
          byEmail: true,
        ),
  ];

  @override
  Future<SpaceMember> inviteByEmail(
    String space,
    String address,
    SpaceRole role,
    String language,
  ) async {
    _server._asOwner(space, _person);
    if (role == SpaceRole.owner) {
      throw const SpaceRefused(SpaceRefusal.ownerRole);
    }
    if (!address.contains('@')) {
      throw const SpaceRefused(SpaceRefusal.notAnAddress);
    }
    if (_server.mailRefused) {
      throw const SpaceRefused(SpaceRefusal.mailFailed);
    }
    final to = address.trim().toLowerCase();
    _server._invitations.removeWhere(
      (_, invitation) => invitation.space == space && invitation.address == to,
    );
    final token = _server._id('token');
    final id = _server._id('invitation');
    _server._invitations[token] = (
      id: id,
      space: space,
      address: to,
      role: role,
      by: _person,
    );
    _server.mailed.add((address: to, token: token));
    return (await members(space)).firstWhere((m) => m.id == id);
  }

  @override
  Future<SpaceJoinPreview> preview(String token) async {
    if (_server._invitations[token] case final invitation?) {
      return SpaceJoinPreview(
        kind: _server._spaces[invitation.space]!.kind,
        role: invitation.role,
        byEmail: true,
        inviterHandle: _server._people[invitation.by]?.handle,
        inviterName: '',
        lapsesAt: clock.now().toUtc().add(const Duration(days: 14)),
        member: _server._spaces[invitation.space]!.members.any(
          (m) => m.person == _person,
        ),
      );
    }
    for (final MapEntry(key: space, value: link) in _server._links.entries) {
      if (link == token) {
        final members = _server._spaces[space]!.members;
        return SpaceJoinPreview(
          kind: _server._spaces[space]!.kind,
          role: SpaceRole.viewer,
          byEmail: false,
          inviterHandle: _server
              ._people[members
                  .firstWhere((m) => m.role == SpaceRole.owner)
                  .person]
              ?.handle,
          inviterName: '',
          lapsesAt: null,
          member: members.any((m) => m.person == _person),
        );
      }
    }
    throw const SpaceRefused(SpaceRefusal.notFound);
  }

  @override
  Future<String> sendJoinCode(
    String address, {
    required String language,
  }) async {
    if (!address.contains('@')) {
      throw const SpaceRefused(SpaceRefusal.notAnAddress);
    }
    final request = _server._id('request');
    _server._codes[request] = (
      address: address.trim().toLowerCase(),
      code: 'CODE-${_server._next}',
    );
    return request;
  }

  @override
  Future<SpaceInfo> acceptEmailInvitation(
    String token, {
    required String request,
    required String code,
  }) async {
    final invitation = _server._invitations[token];
    if (invitation == null) {
      throw const SpaceRefused(SpaceRefusal.notFound);
    }
    final mailed = _server._codes[request];
    if (mailed == null) {
      throw const SpaceRefused(SpaceRefusal.codeExpired);
    }
    if (mailed.code != code.trim()) {
      throw const SpaceRefused(SpaceRefusal.wrongCode);
    }
    _server._codes.remove(request);
    if (mailed.address != invitation.address) {
      throw const SpaceRefused(SpaceRefusal.otherAddress);
    }
    _server._invitations.remove(token);
    return _server._joinBy(invitation.space, _person, invitation.role);
  }

  @override
  Future<String?> joinLink(String space) async {
    _server._asOwner(space, _person);
    return switch (_server._links[space]) {
      final token? => 'https://learn.example.org/join/$token',
      null => null,
    };
  }

  @override
  Future<String?> setJoinLink(String space, {required bool on}) async {
    _server._asOwner(space, _person);
    if (!on) {
      _server._links.remove(space);
      return null;
    }
    _server._links[space] = _server._id('link');
    return await joinLink(space);
  }

  @override
  Future<SpaceInfo> joinByLink(String token) async {
    for (final MapEntry(key: space, value: link) in _server._links.entries) {
      if (link == token) {
        return _server._joinBy(space, _person, SpaceRole.viewer);
      }
    }
    throw const SpaceRefused(SpaceRefusal.notFound);
  }

  @override
  Future<void> markSeen(String space) async {
    final members = _server._spaces[space]?.members ?? [];
    final at = members.indexWhere((m) => m.person == _person);
    if (at >= 0) {
      final member = members[at];
      members[at] = (
        id: member.id,
        person: member.person,
        role: member.role,
        joined: member.joined,
        addedBy: member.addedBy,
        isNew: false,
      );
    }
  }

  @override
  Future<SpaceMember> invite(
    String space,
    String handle,
    SpaceRole role,
  ) async {
    final current = _server._asOwner(space, _person);
    if (role == SpaceRole.owner) {
      throw const SpaceRefused(SpaceRefusal.ownerRole);
    }
    final person = [
      for (final MapEntry(:key, :value) in _server._people.entries)
        if (value.handle.toLowerCase() == handle.toLowerCase()) key,
    ].firstOrNull;
    if (person == null) {
      throw const SpaceRefused(SpaceRefusal.noSuchHandle);
    }
    if (current.any((m) => m.person == person) ||
        _server._waiting.any((w) => w.space == space && w.person == person)) {
      throw const SpaceRefused(SpaceRefusal.alreadyMember);
    }
    if (_server.agentOwners[person] == _person) {
      _server._join(space, person, role, by: _person);
      return (await members(space)).lastWhere((m) => !m.invited);
    }
    final id = _server._id('invitation');
    _server._waiting.add((
      id: id,
      space: space,
      person: person,
      role: role,
      by: _person,
      at: clock.now().toUtc(),
    ));
    return (await members(space)).firstWhere((m) => m.id == id);
  }

  @override
  Future<List<SpaceInvitation>> invitations() async => [
    // None for an agent, whose owner answers (ADR 0049, D4).
    if (!_server.agents.contains(_person))
      for (final w in _server._waiting.reversed)
        if (w.person == _person || _server.agentOwners[w.person] == _person)
          SpaceInvitation(
            id: w.id,
            space: w.space,
            kind: _server._spaces[w.space]!.kind,
            role: w.role,
            invitedBy: _server._people[w.by]?.handle,
            inviterName: '',
            invitedAt: w.at,
            agent: w.person == _person
                ? null
                : _server._people[w.person]?.handle,
          ),
  ];

  /// The waiting invitation [id], where the person answers it (ADR 0049,
  /// D8).
  int _answering(String id) {
    final at = _server._waiting.indexWhere(
      (w) =>
          w.id == id &&
          !_server.agents.contains(_person) &&
          (w.person == _person || _server.agentOwners[w.person] == _person),
    );
    if (at < 0) {
      throw const SpaceRefused(SpaceRefusal.notFound);
    }
    return at;
  }

  @override
  Future<SpaceInfo> join(String invitation) async {
    final w = _server._waiting.removeAt(_answering(invitation));
    final members = _server._spaces[w.space]!.members;
    if (!members.any((m) => m.person == w.person)) {
      _server._join(w.space, w.person, w.role, by: w.by);
    }
    return _server._info(
      w.space,
      members.firstWhere((m) => m.person == w.person),
    );
  }

  @override
  Future<void> decline(String invitation) async =>
      _server._waiting.removeAt(_answering(invitation));

  @override
  Future<void> setRole(String space, String member, SpaceRole role) async {
    final members = _server._asOwner(space, _person);
    final waiting = _server._waiting.indexWhere(
      (w) => w.space == space && w.id == member,
    );
    if (waiting >= 0) {
      final w = _server._waiting[waiting];
      if (role == SpaceRole.owner) {
        throw const SpaceRefused(SpaceRefusal.ownerRole);
      }
      _server._waiting[waiting] = (
        id: w.id,
        space: w.space,
        person: w.person,
        role: role,
        by: w.by,
        at: w.at,
      );
      return;
    }
    final at = _server._other(members, member, _person);
    if (role == SpaceRole.owner) {
      throw const SpaceRefused(SpaceRefusal.ownerRole);
    }
    _server._setRole(space, at, role);
  }

  @override
  Future<void> remove(String space, String member) async {
    final members = _server._asOwner(space, _person);
    final waiting = _server._waiting.length;
    _server._waiting.removeWhere((w) => w.space == space && w.id == member);
    if (_server._waiting.length < waiting) {
      return;
    }
    final mailed = _server._invitations.length;
    _server._invitations.removeWhere(
      (_, invitation) => invitation.space == space && invitation.id == member,
    );
    if (_server._invitations.length < mailed) {
      return;
    }
    _server._leave(space, _server._other(members, member, _person));
  }

  @override
  Future<void> handOn(String space, String member) async {
    final members = _server._asOwner(space, _person);
    final at = _server._other(members, member, _person);
    if (_server.agents.contains(members[at].person)) {
      throw const SpaceRefused(SpaceRefusal.agentOwner);
    }
    _server
      .._setRole(space, at, SpaceRole.owner)
      .._setRole(
        space,
        members.indexWhere((m) => m.person == _person),
        SpaceRole.editor,
      );
  }

  @override
  Future<void> leave(String space, {String? nextOwner}) async {
    final members = _server._membersAs(space, _person);
    if (members.length == 1) {
      throw const SpaceRefused(SpaceRefusal.lastMember);
    }
    final mine = members.indexWhere((m) => m.person == _person);
    if (members[mine].role == SpaceRole.owner) {
      if (nextOwner == null) {
        throw const SpaceRefused(SpaceRefusal.nextOwnerNeeded);
      }
      await handOn(space, nextOwner);
    }
    _server._leave(space, members.indexWhere((m) => m.person == _person));
  }

  @override
  Future<void> delete(String space) async {
    final members = _server._asOwner(space, _person);
    for (final member in [...members]) {
      _server.keys.removeMember(space, member.person);
    }
    _server._spaces.remove(space);
    _server._waiting.removeWhere((w) => w.space == space);
  }
}
