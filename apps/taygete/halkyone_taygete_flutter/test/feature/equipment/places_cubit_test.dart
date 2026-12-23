import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/chosen_place_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';

/// The places as Equipment lists them, and the one chosen (ADR 0034, D4).
void main() {
  late MemorySealedRows rows;
  late TaygeteKeys keys;
  late PlaceRepository places;
  late ChosenPlaceStore chosen;

  setUp(() async {
    rows = MemorySealedRows();
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    await keys.refresh();
    places = PlaceRepository.sealed(rows, keys);
    chosen = ChosenPlaceStore();
  });

  tearDown(() async {
    await places.dispose();
    keys.dispose();
  });

  test('places by name, the first chosen until another is, which is '
      'remembered for the next time', () async {
    final gym = await places.save(PlaceContent.gym('Gym'));
    final home = await places.save(PlaceContent.home('home'));
    final cubit = PlacesCubit(places, chosen);
    await cubit.open();

    expect([for (final place in cubit.state.all) place.id], [gym, home]);
    expect(cubit.state.chosen?.id, gym);

    await cubit.choose(home);
    expect(cubit.state.chosen?.id, home);
    await cubit.close();

    final again = PlacesCubit(places, chosen);
    await again.open();
    expect(again.state.chosen?.id, home);
    await again.close();
  });

  test(
    'a place added is chosen; one deleted gives way to the first left',
    () async {
      final cubit = PlacesCubit(places, chosen);
      await cubit.open();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.chosen, isNull);

      final home = await cubit.add(PlaceContent.home('Home'));
      final gym = await cubit.add(PlaceContent.gym('Gym'));
      await pumpEventQueue();
      expect(cubit.state.chosen?.id, gym);

      await cubit.delete(gym);
      await pumpEventQueue();
      expect(cubit.state.chosen?.id, home);
      await cubit.close();
    },
  );

  test(
    "a place this device can't open is listed last and never chosen",
    () async {
      rows.kept['locked'] = (keyId: 'other', nonce: null, payload: ByteData(0));
      final home = await places.save(PlaceContent.home('Home'));
      await chosen.write('locked');
      final cubit = PlacesCubit(places, chosen);
      await cubit.open();

      expect([for (final place in cubit.state.all) place.id], [home, 'locked']);
      expect(cubit.state.chosen?.id, home);
      await cubit.close();
    },
  );
}
