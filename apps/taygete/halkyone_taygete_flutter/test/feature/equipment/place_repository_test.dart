import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';

/// The places the person trains at, sealed on the way to the instance and opened
/// on the way back (ADR 0030, D7; ADR 0034), with libsodium.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRows rows;
  final opened = <TaygeteKeys>[];

  final home = PlaceContent.home('Home');

  Future<PlaceRepository> device(UnlockedAccountKeys? account) async {
    final keys = TaygeteKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return PlaceRepository.sealed(rows, keys);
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

  test('a place made on one device reads on another of the account, '
      'edited and deleted there', () async {
    final laptop = await device(alice);
    final id = await laptop.save(home);
    final phone = await device(alice);
    expect(await phone.all(), [StoredPlace(id, home)]);

    final renamed = home.copyWith(name: 'Home, upstairs');
    await phone.update(id, renamed);
    expect(await laptop.all(), [StoredPlace(id, renamed)]);

    await laptop.delete(id);
    expect(await phone.all(), isEmpty);
  });

  test('nothing the instance gets is readable: no name, no JSON', () async {
    await (await device(alice)).save(home);

    final sealed = rows.kept.values.single;
    expect(sealed.keyId, isNotNull);
    expect(
      utf8.decode(Uint8List.sublistView(sealed.payload), allowMalformed: true),
      isNot(contains('Home')),
    );
  });

  test("another person's place, a readable one, or one moved to another row "
      'shows locked, never as theirs', () async {
    final id = await (await device(alice)).save(home);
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
      (await others.all()).where((place) => place.content != null),
      isEmpty,
    );
    final mine = await device(alice);
    expect(
      {for (final place in await mine.all()) place.id: place.content},
      {id: home, 'moved': null, 'readable': null},
    );
  });

  test('a device without the keys reads nothing and saves nothing', () async {
    await (await device(alice)).save(home);
    final stranger = await device(null);

    expect((await stranger.all()).single.content, isNull);
    await expectLater(stranger.save(home), throwsA(isA<KeysMissing>()));
  });
}
