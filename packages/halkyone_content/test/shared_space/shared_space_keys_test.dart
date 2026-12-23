import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_content/testing.dart';
import 'package:test/test.dart';

/// The keys of the shared spaces a person is a member of, on their device
/// (Halkyon's ADR 0044, D3, D20, D22): opened after each sync, sealed to
/// newcomers, the latest of each space the one new writes take.
void main() {
  const space = 'space-1';
  const other = 'space-2';
  late FakeSharedKeysServer server;

  PublicKeys keysOf(UnlockedAccountKeys account) => (
    encryption: account.encryptionPublicKey,
    signing: account.signingPublicKey,
  );

  /// [person]'s device, a member of [spaces] by what its database says.
  Future<({SharedSpaceKeys keys, FakeContentCipher cipher})> device(
    String person,
    UnlockedAccountKeys account, {
    Set<String> spaces = const {space},
  }) async {
    final cipher = FakeContentCipher();
    await cipher.unlock(account);
    return (
      keys: SharedSpaceKeys(
        SharedKeys(
          server.as(person),
          KeyPins(MemoryKeyPinStore()),
          cipher,
          me: person,
        ),
        cipher,
        () async => spaces,
      ),
      cipher: cipher,
    );
  }

  final aliceAccount = _keysNumbered(1);
  final bobAccount = _keysNumbered(2);
  final carolAccount = _keysNumbered(3);

  setUp(() {
    server = FakeSharedKeysServer()
      ..addMember(space, 'alice', keys: keysOf(aliceAccount))
      ..addMember(space, 'bob', keys: keysOf(bobAccount))
      ..addMember(other, 'alice', keys: keysOf(aliceAccount))
      ..addMember(other, 'bob', keys: keysOf(bobAccount));
  });

  test("a space's new key is sealed to its members, opens on their "
      'devices, and is the latest there', () async {
    final alice = await device('alice', aliceAccount);
    final bob = await device('bob', bobAccount);
    expect(alice.keys.latestOf(space), isNull);

    final first = await alice.keys.newKey(space);
    expect(first.space, space);
    expect(alice.keys.latestOf(space), first);
    expect(alice.cipher.has(first.value), isTrue);

    await bob.keys.upkeep();
    expect(bob.cipher.has(first.value), isTrue);
    expect(bob.keys.latestOf(space), first);

    // The key rolled (D22): new writes take the newer one.
    final second = await bob.keys.newKey(space);
    expect(second.madeAt, greaterThan(first.madeAt));
    await alice.keys.upkeep();
    expect(alice.keys.latestOf(space), second);
    expect(alice.cipher.has(first.value), isTrue);
  });

  test("a key named for another space is never this space's latest, as "
      'the instance may hand one out as another', () async {
    final alice = await device('alice', aliceAccount);
    final bob = await device('bob', bobAccount, spaces: {space, other});
    final others = await alice.keys.newKey(other);
    // Sealed in [space] too, as a hostile instance would hand it on.
    await SharedKeys(
      server.as('alice'),
      KeyPins(MemoryKeyPinStore()),
      alice.cipher,
      me: 'alice',
    ).share(space, others.value);

    await bob.keys.upkeep();
    expect(bob.keys.latestOf(other), others);
    expect(bob.keys.latestOf(space), isNull);
  });

  test("a newcomer gets the space's keys at a member's next upkeep", () async {
    final alice = await device('alice', aliceAccount);
    final key = await alice.keys.newKey(space);
    server.addMember(space, 'carol', keys: keysOf(carolAccount));
    final carol = await device('carol', carolAccount);

    await carol.keys.upkeep();
    expect(carol.keys.latestOf(space), isNull);

    await alice.keys.upkeep();
    await carol.keys.upkeep();
    expect(carol.keys.latestOf(space), key);
  });

  test('a key opened for the first time is told of, so what it opens is '
      'read again: content synced before its key came reads blank until '
      'then (the agent, 1 Dec 2026)', () async {
    final alice = await device('alice', aliceAccount);
    await alice.keys.newKey(space);
    server.addMember(space, 'carol', keys: keysOf(carolAccount));
    final carol = await device('carol', carolAccount);
    var told = 0;
    carol.keys.opened.listen((_) => told++);

    await carol.keys.upkeep();
    await Future<void>.delayed(Duration.zero);
    expect(told, 0, reason: 'nothing sealed to carol yet');

    await alice.keys.upkeep();
    await carol.keys.upkeep();
    await Future<void>.delayed(Duration.zero);
    expect(told, 1);

    await carol.keys.upkeep();
    await Future<void>.delayed(Duration.zero);
    expect(told, 1, reason: 'no key new to this device');
  });

  test('a space failing holds back none of the others', () async {
    final alice = await device('alice', aliceAccount);
    final key = await alice.keys.newKey(space);
    final bob = await device('bob', bobAccount, spaces: {'gone', space});

    await bob.keys.upkeep();
    expect(bob.keys.latestOf(space), key);
  });

  test("a member going makes the next writer's upkeep roll the key, once, "
      'sealed to those who stay (D22, D33)', () async {
    server.addMember(space, 'carol', keys: keysOf(carolAccount));
    final alice = await device('alice', aliceAccount);
    final bob = await device('bob', bobAccount);
    final carol = await device('carol', carolAccount);
    final first = await alice.keys.newKey(space);
    await carol.keys.upkeep();
    expect(carol.keys.latestOf(space), first);

    server.removeMember(space, 'carol');
    await bob.keys.upkeep();
    final rolled = bob.keys.latestOf(space)!;
    expect(rolled, isNot(first));
    expect(rolled.madeAt, greaterThan(first.madeAt));
    expect(carol.cipher.has(rolled.value), isFalse);
    expect(await server.as('bob').rollDue(space), isFalse);

    await alice.keys.upkeep();
    expect(alice.keys.latestOf(space), rolled, reason: 'rolled once');
  });

  test("a Viewer's device never rolls the key", () async {
    server
      ..addMember(space, 'carol', keys: keysOf(carolAccount), writes: false)
      ..addMember(space, 'dave', keys: keysOf(_keysNumbered(4)));
    final alice = await device('alice', aliceAccount);
    final carol = await device('carol', carolAccount);
    final first = await alice.keys.newKey(space);
    await carol.keys.upkeep();

    server.removeMember(space, 'dave');
    await carol.keys.upkeep();
    expect(carol.keys.latestOf(space), first);
    expect(await server.as('alice').rollDue(space), isTrue);
  });
}

/// An account's keys of fixed bytes, told apart by [number], for
/// [FakeContentCipher], which seals nothing for real.
UnlockedAccountKeys _keysNumbered(int number) => UnlockedAccountKeys(
  encryptionPublicKey: Uint8List.fromList(List.filled(32, number)),
  encryptionSecretKey: Uint8List.fromList(List.filled(32, number + 1)),
  signingPublicKey: Uint8List.fromList(List.filled(32, number + 2)),
  signingSecretKey: Uint8List.fromList(List.filled(64, number + 3)),
);
