import 'package:halkyone_content/src/privacy/content_cipher.dart';
import 'package:halkyone_content/src/shared_space/key_pins.dart';
import 'package:halkyone_content/src/shared_space/shared_keys_gateway.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show PublicKeys;

/// The instance hands other public keys for the person than their own on
/// this device: nothing is sealed to keys it chose.
final class OwnKeysDiffer() implements Exception {
  @override
  String toString() =>
      "OwnKeysDiffer: the instance's public keys for this account aren't "
      "the device's";
}

/// What sealing a space's keys to its members did.
typedef SealOutcome = ({
  /// The people a key was sealed to now.
  Set<String> sealedTo,

  /// Members whose keys changed since this device pinned them, left out
  /// until trusted anew ([KeyPins.trustAnew]).
  Set<String> changed,
});

/// What opening the keys sealed to the person did.
typedef OpenOutcome = ({
  /// The keys opened, kept open in the cipher.
  Set<String> opened,

  /// Keys that didn't open: sealed or signed by keys other than those
  /// pinned for their sealer, changed, or from a sealer unknown here.
  Set<String> refused,

  /// Sealers whose keys changed since this device pinned them; their keys
  /// stay unopened until trusted anew.
  Set<String> changed,
});

/// How this device sees another member's keys (ADR 0044, D18, D32).
typedef MemberTrust = ({
  /// Their account's ID.
  String person,

  /// Their handle; null without a public profile.
  String? handle,

  /// The keys the instance hands out for them now.
  PublicKeys keys,

  /// The safety code of the person and them over [keys]: those pinned, or
  /// where they changed, the new ones, which [SharedKeys.trustNewKeys]
  /// takes once the two compared it.
  String code,

  /// Whether the person compared it, for the keys pinned.
  bool compared,

  /// Whether their keys changed since this device pinned them: nothing is
  /// sealed to them or taken from them until trusted anew.
  bool changed,
});

/// A shared space's data keys on the device (Halkyon's ADR 0044, D3, D18):
/// each sealed to every member's public keys, which this device pins on
/// first sight and holds to from then on, as Signal and SSH do; the
/// instance only carries what devices sealed.
class SharedKeys(
  final SharedKeysGateway _gateway,
  final KeyPins _pins,
  final ContentCipher _cipher, {
  required final String me,
}) {
  /// Seals the open key [keyId] to every member of [space] who has keys,
  /// the person among them: for a space's first key, or the one replacing
  /// it after someone left. Throws [OwnKeysDiffer] where the instance's
  /// keys for the person aren't the device's.
  Future<SealOutcome> share(String space, String keyId) async {
    final members = await _checkedMembers(space);
    final sealed = [
      for (final MapEntry(key: person, value: keys) in members.trusted.entries)
        (keyId: keyId, person: person, sealed: _cipher.sealKeyTo(keyId, keys)),
    ];
    await _gateway.seal(space, sealed);
    _cipher.trustSigners(keyId, await _pins.signersIn(space));
    return (
      sealedTo: {for (final key in sealed) key.person},
      changed: members.changed,
    );
  }

  /// Whether [space] is due a new key, as a member went since its latest
  /// (ADR 0044, D22, D33): a writer's device then makes one and [share]s
  /// it. Never for a Viewer.
  Future<bool> rollDue(String space) => _gateway.rollDue(space);

  /// Seals the keys of [space] that this device holds to the members who
  /// lack them: newcomers, and those who have keys only now. Nothing for a
  /// Viewer, whom the instance asks for none.
  Future<SealOutcome> sealForNewcomers(String space) async {
    final needed = await _gateway.keysNeeded(space);
    if (needed.isEmpty) {
      return (sealedTo: <String>{}, changed: <String>{});
    }
    final members = await _checkedMembers(space);
    final sealed = [
      for (final need in needed)
        if (_cipher.has(need.keyId))
          if (members.trusted[need.person] case final keys?)
            (
              keyId: need.keyId,
              person: need.person,
              sealed: _cipher.sealKeyTo(need.keyId, keys),
            ),
    ];
    if (sealed.isNotEmpty) {
      await _gateway.seal(space, sealed);
    }
    return (
      sealedTo: {for (final key in sealed) key.person},
      changed: {
        for (final need in needed)
          if (members.changed.contains(need.person)) need.person,
      },
    );
  }

  /// Opens the keys of [space] sealed to the person, each checked against
  /// its sealer's pinned keys; one a former member sealed is checked
  /// against the keys pinned for them, if any. Content sealed with them is
  /// taken from anyone ever seen in the space, by the keys pinned for them
  /// (D20).
  Future<OpenOutcome> openMine(String space) async {
    final mine = await _gateway.mine(space);
    if (mine.isEmpty) {
      return (opened: <String>{}, refused: <String>{}, changed: <String>{});
    }
    final members = await _checkedMembers(space);
    final opened = <String>{};
    final refused = <String>{};
    final changed = <String>{};
    for (final key in mine) {
      if (members.changed.contains(key.person)) {
        changed.add(key.person);
        refused.add(key.keyId);
        continue;
      }
      final sealer =
          members.trusted[key.person] ?? (await _pins.of(key.person))?.keys;
      final opens =
          sealer != null &&
          _cipher.openSharedKey(
            key.keyId,
            key.sealed,
            sealedBy: sealer.signing,
          );
      (opens ? opened : refused).add(key.keyId);
    }
    // What is sealed with the space's keys is taken from anyone seen in it
    // (D20), the person's own key among them.
    final signers = await _pins.signersIn(space);
    for (final key in mine) {
      if (_cipher.has(key.keyId)) {
        _cipher.trustSigners(key.keyId, signers);
      }
    }
    return (opened: opened, refused: refused, changed: changed);
  }

  /// The other members of [space] with keys, as this device sees them,
  /// pinning those seen for the first time.
  Future<List<MemberTrust>> trustIn(String space) async {
    final members = await _checkedMembers(space);
    return [
      for (final member in await _gateway.memberKeys(space))
        if (member.person != me &&
            (members.trusted.containsKey(member.person) ||
                members.changed.contains(member.person)))
          (
            person: member.person,
            handle: member.handle,
            keys: member.keys,
            code: _cipher.safetyCodeWith(member.keys),
            compared:
                !members.changed.contains(member.person) &&
                ((await _pins.of(member.person))?.verified ?? false),
            changed: members.changed.contains(member.person),
          ),
    ];
  }

  /// Marks [person]'s pinned keys compared, by their safety code.
  Future<void> markCompared(String person) => _pins.markVerified(person);

  /// Pins [keys] for [person], compared, in place of those before: the
  /// person compared their safety code over them (`MemberTrust.code`). The
  /// keys the code was shown for, never those the instance hands next.
  Future<void> trustNewKeys(String person, PublicKeys keys) async {
    await _pins.trustAnew(person, keys);
    await _pins.markVerified(person);
  }

  /// The safety code of the person and [person], over the keys pinned for
  /// them; null where none are.
  Future<String?> safetyCodeWith(String person) async {
    final pinned = await _pins.of(person);
    return pinned == null ? null : _cipher.safetyCodeWith(pinned.keys);
  }

  /// [space]'s members with keys, checked against their pins: those whose
  /// keys are pinned (or now first seen) and those whose keys changed. The
  /// person's own must be the cipher's.
  Future<({Map<String, PublicKeys> trusted, Set<String> changed})>
  _checkedMembers(String space) async {
    final trusted = <String, PublicKeys>{};
    final changed = <String>{};
    for (final member in await _gateway.memberKeys(space)) {
      if (member.person == me) {
        if (!sameKeys(member.keys, _cipher.ownKeys)) {
          throw OwnKeysDiffer();
        }
        // The device's own keys are the person's, so they are pinned as
        // they are, an earlier key of theirs trusted still for what it
        // signed.
        if (await _pins.check(me, member.keys) == PinCheck.changed) {
          await _pins.trustAnew(me, member.keys);
        }
        trusted[me] = member.keys;
      } else if (await _pins.check(member.person, member.keys) ==
          PinCheck.changed) {
        changed.add(member.person);
      } else {
        trusted[member.person] = member.keys;
      }
    }
    await _pins.sawIn(space, [...trusted.keys, ...changed]);
    return (trusted: trusted, changed: changed);
  }
}
