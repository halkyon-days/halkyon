import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/bloc/weights_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_profile_gateway.dart';
import '../../support/memory_sealed_rows.dart';

void main() {
  late TaygeteKeys keys;
  late WeightRepository weights;
  late ProfileRepository profile;
  late WeightsCubit cubit;

  setUp(() async {
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    weights = WeightRepository.sealed(MemorySealedRows(), keys);
    profile = ProfileRepository.sealed(
      MemoryProfileGateway(),
      keys,
      person: 'alice',
    );
    await profile.save(const ProfileContent(heightCm: 180, weightKg: 76));
    cubit = WeightsCubit(weights, profile);
    await cubit.open();
  });

  tearDown(() async {
    await cubit.close();
    await weights.dispose();
    await profile.dispose();
    keys.dispose();
  });

  test('a weight entered shows, the earliest first, and the latest sets '
      "Your body's weight, the other figures kept", () async {
    final monday = DateTime.utc(2026, 11, 2, 7);
    await cubit.add(75.2, monday.add(const Duration(days: 1)));
    await pumpEventQueue();
    expect(
      await profile.read(),
      const ProfileContent(heightCm: 180, weightKg: 75.2),
    );

    // An earlier one, entered late, changes nothing of the profile.
    await cubit.add(75.8, monday);
    await pumpEventQueue();
    expect(
      [for (final weight in cubit.state.weights) weight.content!.kilograms],
      [75.8, 75.2],
    );
    expect(cubit.state.latest?.kilograms, 75.2);
    expect((await profile.read())?.weightKg, 75.2);
    expect(cubit.state.weights.first.content!.source, WeightSource.own);
  });

  test('a weight deleted goes', () async {
    await cubit.add(75.2, DateTime.utc(2026, 11, 3, 7));
    await pumpEventQueue();
    await cubit.delete(cubit.state.weights.single.id);
    await pumpEventQueue();
    expect(cubit.state.weights, isEmpty);
    expect(cubit.state.loaded, isTrue);
  });
}
