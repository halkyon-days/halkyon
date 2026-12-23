import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:latlong2/latlong.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';

/// The person's routes, sealed on the way to the instance and opened
/// on the way back (ADR 0030, D7, D44), with libsodium.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRows rows;
  final opened = <TaygeteKeys>[];

  const isar = RouteContent(
    name: 'Along the Isar',
    profile: RouteProfile.run,
    waypoints: [LatLng(48.137154, 11.576124), LatLng(48.1201, 11.5832)],
    planned: RouteGeometry(
      points: [LatLng(48.137154, 11.576124), LatLng(48.1201, 11.5832)],
      elevations: [519.5, 512],
      distanceMetres: 2050,
      descentMetres: 7,
    ),
  );

  Future<RouteRepository> device(UnlockedAccountKeys? account) async {
    final keys = TaygeteKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return RouteRepository.sealed(rows, keys);
  }

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    rows = MemorySealedRows();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  test('a route made on one device reads on another of the account, '
      'edited and deleted there', () async {
    final laptop = await device(alice);
    final id = await laptop.save(isar);
    final phone = await device(alice);
    expect(await phone.all(), [StoredRoute(id, isar)]);

    const renamed = RouteContent(
      name: 'Isar, short',
      profile: RouteProfile.hike,
      waypoints: [LatLng(48, 11)],
    );
    await phone.update(id, renamed);
    expect(await laptop.all(), [StoredRoute(id, renamed)]);

    await laptop.delete(id);
    expect(await phone.all(), isEmpty);
  });

  test('nothing the instance gets is readable: no name, no JSON', () async {
    await (await device(alice)).save(isar);

    final sealed = rows.kept.values.single;
    expect(sealed.keyId, isNotNull);
    expect(
      utf8.decode(Uint8List.sublistView(sealed.payload), allowMalformed: true),
      isNot(contains('Isar')),
    );
  });

  test("another person's route, a readable one, or one moved to another row "
      'shows locked, never as theirs', () async {
    final id = await (await device(alice)).save(isar);
    final sealed = rows.kept[id]!;
    rows.kept
      ..['moved'] = sealed
      ..['readable'] = (
        keyId: null,
        nonce: null,
        payload: ByteData.sublistView(
          Uint8List.fromList(utf8.encode('{"schemaVersion":1}')),
        ),
      );

    final others = await device(bob);
    expect(
      (await others.all()).where((route) => route.content != null),
      isEmpty,
    );
    final mine = await device(alice);
    expect(
      {for (final route in await mine.all()) route.id: route.content},
      {id: isar, 'moved': null, 'readable': null},
    );
  });

  test('a device without the keys reads nothing and saves nothing', () async {
    await (await device(alice)).save(isar);
    final stranger = await device(null);

    expect((await stranger.all()).single.content, isNull);
    await expectLater(stranger.save(isar), throwsA(isA<KeysMissing>()));
  });
}
