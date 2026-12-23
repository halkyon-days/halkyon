import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/bloc/day_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/bloc/days_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_day_gateway.dart';

/// Home's days and a day's page (ADR 0030, D37), following what is kept.
void main() {
  late TaygeteKeys keys;
  late MemoryDayGateway rows;
  late DayRepository days;
  final tuesday = DateTime.utc(2026, 10, 27);

  LoopLines read(int steps) => LoopLines()
    ..add({'kind': 'summary', 'date': '2026-10-27', 'steps': steps})
    ..add({
      'kind': 'heart',
      'date': '2026-10-27',
      'runs': [
        {
          'at': 600,
          'trigger': 'timed',
          'bpm': [58],
        },
      ],
    })
    ..add({'kind': 'sleep', 'date': '2026-10-27', 'rating': 'well'});

  setUp(() {
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    rows = MemoryDayGateway();
    days = DayRepository.sealed(rows, keys);
  });

  tearDown(() async {
    await days.dispose();
    keys.dispose();
  });

  test('home lists the days kept, and follows them as they change', () async {
    final cubit = DaysCubit(days, null);
    addTearDown(cubit.close);
    await cubit.open();
    expect(cubit.state.loaded, isTrue);
    expect(cubit.state.days, isEmpty);
    expect(cubit.state.holdsLoop, isFalse);

    await days.take(read(9876));
    await pumpEventQueue();

    expect(cubit.state.days.single.day?.steps, 9876);
  });

  test("a day's page shows the day, its night and its heart rate, and "
      'follows them', () async {
    await days.take(read(5000));
    final cubit = DayCubit(days, tuesday);
    addTearDown(cubit.close);
    await cubit.open();

    expect(cubit.state.day?.steps, 5000);
    expect(cubit.state.night, isNotNull);
    expect(cubit.state.heart, hasLength(1));

    await days.take(read(9876));
    await pumpEventQueue();

    expect(cubit.state.day?.steps, 9876);
  });
}
