import 'dart:typed_data';

import 'package:halkyone_content/src/shared_space/shared_keys_gateway.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show PublicKeys;

typedef _Member = ({
  PublicKeys? keys,
  bool writes,
  String? handle,
  String? member,
});

typedef _Sealed = ({String keyId, String to, String by, Uint8List sealed});

/// The instance's shared spaces' keys in memory, as halkyone_base keeps
/// them: members with their public keys (which a test may swap, as a
/// hostile instance would), the keys sealed to each, the first staying.
/// Each person reaches it through their own [as].
class FakeSharedKeysServer() {
  final _members = <String, Map<String, _Member>>{};
  final _sealed =
      <
        String,
        List<({String keyId, String to, String by, Uint8List sealed})>
      >{};

  /// Makes [person] a member of [space], writing where [writes], with the
  /// public keys [keys] the register hands out for them (none where null)
  /// and their [handle]; their [member]ship, as the members list names
  /// it.
  void addMember(
    String space,
    String person, {
    PublicKeys? keys,
    bool writes = true,
    String? handle,
    String? member,
  }) => (_members[space] ??= {})[person] = (
    keys: keys,
    writes: writes,
    handle: handle,
    member: member,
  );

  /// The spaces due a new key, a member having gone (ADR 0044, D22).
  final _rollDue = <String>{};

  /// Ends [person]'s membership of [space], with the keys sealed to them;
  /// the space is due a new key.
  void removeMember(String space, String person) {
    _members[space]?.remove(person);
    _sealed[space]?.removeWhere((key) => key.to == person);
    _rollDue.add(space);
  }

  /// The keys handed out for [person] from now on, in every space.
  void handOutKeys(String person, PublicKeys keys) {
    for (final members in _members.values) {
      if (members[person] case final member?) {
        members[person] = (
          keys: keys,
          writes: member.writes,
          handle: member.handle,
          member: member.member,
        );
      }
    }
  }

  /// How many keys are sealed in [space].
  int sealedCount(String space) => _sealed[space]?.length ?? 0;

  /// The gateway as [person] reaches it.
  SharedKeysGateway as(String person) => _View(this, person);

  Map<String, _Member> _membersAs(
    String space,
    String person,
  ) {
    final members = _members[space];
    if (members == null || !members.containsKey(person)) {
      throw StateError('No such space');
    }
    return members;
  }
}

class _View(final FakeSharedKeysServer _server, final String _person)
    implements SharedKeysGateway {
  @override
  Future<List<MemberKeys>> memberKeys(String space) async => [
    for (final MapEntry(key: person, value: member)
        in _server._membersAs(space, _person).entries)
      if (member.keys case final keys?)
        (
          person: person,
          member: member.member,
          handle: member.handle,
          keys: keys,
        ),
  ];

  @override
  Future<List<KeyNeed>> keysNeeded(String space) async {
    final members = _server._membersAs(space, _person);
    if (!members[_person]!.writes) {
      return const [];
    }
    final sealed = _server._sealed[space] ?? const <_Sealed>[];
    final held = {
      for (final key in sealed)
        if (key.to == _person) key.keyId,
    };
    return [
      for (final keyId in held)
        for (final MapEntry(key: person, value: member) in members.entries)
          if (member.keys != null &&
              !sealed.any((key) => key.keyId == keyId && key.to == person))
            (keyId: keyId, person: person),
    ];
  }

  @override
  Future<void> seal(String space, List<SealedKey> keys) async {
    final members = _server._membersAs(space, _person);
    if (!members[_person]!.writes) {
      throw StateError('Not allowed');
    }
    final sealed = _server._sealed[space] ??= [];
    // A key the space never had is the one a roll made (D34).
    final known = {for (final key in sealed) key.keyId};
    if (keys.any((key) => !known.contains(key.keyId))) {
      _server._rollDue.remove(space);
    }
    for (final key in keys) {
      if (!members.containsKey(key.person)) {
        throw StateError('No such member');
      }
      if (!sealed.any((k) => k.keyId == key.keyId && k.to == key.person)) {
        sealed.add((
          keyId: key.keyId,
          to: key.person,
          by: _person,
          sealed: key.sealed,
        ));
      }
    }
  }

  @override
  Future<bool> rollDue(String space) async {
    final members = _server._membersAs(space, _person);
    return members[_person]!.writes && _server._rollDue.contains(space);
  }

  @override
  Future<List<SealedKey>> mine(String space) async {
    _server._membersAs(space, _person);
    return [
      for (final key in _server._sealed[space] ?? const <_Sealed>[])
        if (key.to == _person)
          (keyId: key.keyId, person: key.by, sealed: key.sealed),
    ];
  }
}
