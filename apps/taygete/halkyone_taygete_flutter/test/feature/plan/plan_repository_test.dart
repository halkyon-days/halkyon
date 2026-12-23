import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';

/// The person's interval plans, sealed on the way to the instance and opened
/// on the way back (ADR 0030, D7, D42), with libsodium.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRows rows;
  final opened = <TaygeteKeys>[];

  const tabata = PlanContent(
    name: 'Tabata',
    blocks: [
      PlanBlock(
        repeat: 8,
        steps: [
          PlanStep(
            kind: StepKind.work,
            end: EndAfterTime(Duration(seconds: 20)),
          ),
          PlanStep(
            kind: StepKind.recovery,
            end: EndAfterTime(Duration(seconds: 10)),
          ),
        ],
      ),
    ],
  );

  Future<PlanRepository> device(UnlockedAccountKeys? account) async {
    final keys = TaygeteKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return PlanRepository.sealed(rows, keys);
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

  test('a plan made on one device reads on another of the account, '
      'edited and deleted there', () async {
    final laptop = await device(alice);
    final id = await laptop.save(tabata);
    final phone = await device(alice);
    expect(await phone.all(), [StoredPlan(id, tabata)]);

    const renamed = PlanContent(name: 'Tabata, short', blocks: []);
    await phone.update(id, renamed);
    expect(await laptop.all(), [StoredPlan(id, renamed)]);

    await laptop.delete(id);
    expect(await phone.all(), isEmpty);
  });

  test('nothing the instance gets is readable: no name, no JSON', () async {
    await (await device(alice)).save(tabata);

    final sealed = rows.kept.values.single;
    expect(sealed.keyId, isNotNull);
    expect(
      utf8.decode(Uint8List.sublistView(sealed.payload), allowMalformed: true),
      isNot(contains('Tabata')),
    );
  });

  test("another person's plan, a readable one, or one moved to another row "
      'shows locked, never as theirs', () async {
    final id = await (await device(alice)).save(tabata);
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
      (await others.all()).where((plan) => plan.content != null),
      isEmpty,
    );
    final mine = await device(alice);
    expect(
      {for (final plan in await mine.all()) plan.id: plan.content},
      {id: tabata, 'moved': null, 'readable': null},
    );
  });

  test('a device without the keys reads nothing and saves nothing', () async {
    await (await device(alice)).save(tabata);
    final stranger = await device(null);

    expect((await stranger.all()).single.content, isNull);
    await expectLater(stranger.save(tabata), throwsA(isA<KeysMissing>()));
  });
}
