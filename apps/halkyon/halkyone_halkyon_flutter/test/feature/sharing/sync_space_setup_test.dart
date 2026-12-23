import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/sync_space_setup.dart';

/// A new space readied on the device (Halkyon's ADR 0044, D3, D15): synced
/// until the person's membership of it came, then its first key made and
/// sealed to them; refused where it doesn't come.
void main() {
  const space = 'space-1';
  final account = FakeAccountCrypto().keysNumbered(1);
  late FakeSharedKeysServer server;
  late _Lookup lookup;
  late int syncs;
  late SyncService sync;
  late SharedSpaceKeys keys;
  late SpaceRouter router;

  /// The membership comes with the sync numbered [comesWith] (from 1);
  /// never where null.
  Future<SyncSpaceSetup> setup({required int? comesWith}) async {
    syncs = 0;
    sync = SyncService(({required onMerge}) async {
      if (++syncs == comesWith) {
        lookup.shared[space] = {};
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
      () async => lookup.shared.keys.toSet(),
    );
    router = SpaceRouter(lookup);
    return SyncSpaceSetup(
      sync,
      lookup,
      router,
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
    lookup = _Lookup();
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
        isA<SharingRefused>().having(
          (r) => r.reason,
          'reason',
          SharingRefusal.notReached,
        ),
      ),
    );
    expect(syncs, 3);
    expect(keys.latestOf(space), isNull);
    expect(server.sealedCount(space), 0);
  });

  test('places a studyset through the router', () async {
    final readied = await setup(comesWith: 1);

    readied.placeIn('top', space);

    expect(router.placedSpaceOf('top'), space);
  });
}

/// The studysets in each shared space the person is a member of.
class _Lookup() implements SpaceLookup {
  final shared = <String, Set<String>>{};

  @override
  Future<Map<String, Set<String>>> sharedStudysets() async => shared;

  @override
  Future<Set<String>> readOnlySpaces() async => const {};

  @override
  Future<String?> studysetOfCard(String id) async => null;

  @override
  Future<String?> studysetOfNote(String id) async => null;

  @override
  Future<String?> studysetOfPath(String id) async => null;

  @override
  Future<String?> pathOfStep(String id) async => null;
}
