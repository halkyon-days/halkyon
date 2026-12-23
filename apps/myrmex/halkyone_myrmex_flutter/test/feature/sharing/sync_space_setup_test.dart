import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/sync_space_setup.dart';

/// A new space readied on the device (ADR 0052, D2; Halkyon's ADR 0044,
/// D3, D15): synced until the person's membership of it came, then its
/// first key made and sealed to them; refused where it doesn't come.
void main() {
  const space = 'space-1';
  final account = FakeAccountCrypto().keysNumbered(1);
  late FakeSharedKeysServer server;
  late Set<String> memberOf;
  late int syncs;
  late SharedSpaceKeys keys;

  /// The membership comes with the sync numbered [comesWith] (from 1);
  /// never where null.
  Future<SyncSpaceSetup> setup({required int? comesWith}) async {
    syncs = 0;
    final sync = SyncService(({required onMerge}) async {
      if (++syncs == comesWith) {
        memberOf.add(space);
      }
    }, debounce: const Duration(days: 1));
    addTearDown(sync.dispose);
    final cipher = FakeContentCipher();
    await cipher.unlock(account);
    keys = SharedSpaceKeys(
      SharedKeys(
        server.as('alice'),
        KeyPins(MemoryKeyPinStore()),
        cipher,
        me: 'alice',
      ),
      cipher,
      () async => memberOf,
    );
    return SyncSpaceSetup(
      sync,
      () async => memberOf,
      keys,
      () => true,
      wait: const Duration(seconds: 1),
    );
  }

  setUp(() {
    server = FakeSharedKeysServer()
      ..addMember(
        space,
        'alice',
        keys: (
          encryption: account.encryptionPublicKey,
          signing: account.signingPublicKey,
        ),
      );
    memberOf = {};
  });

  test('waits for the sync that brings the space, then makes its first '
      'key', () async {
    final readied = await setup(comesWith: 2);

    await readied.ready(space);

    expect(syncs, 2);
    expect(keys.latestOf(space)?.space, space);
    expect(server.sealedCount(space), 1);
  });

  test("a space that doesn't come is refused, with no key made", () async {
    final readied = await setup(comesWith: null);

    await expectLater(
      readied.ready(space),
      throwsA(
        isA<ProjectSharingRefused>().having(
          (r) => r.reason,
          'reason',
          ProjectSharingRefusal.notReached,
        ),
      ),
    );
    expect(syncs, 3);
    expect(keys.latestOf(space), isNull);
    expect(server.sealedCount(space), 0);
  });
}
