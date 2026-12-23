import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/device_search_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

import '../../support/fake_recorder_platform.dart';

/// The heart-rate strap (ADR 0030, D27): remembered on the device, in the
/// person's folder, and looked for nearby.
void main() {
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('strap'));
  tearDown(() => folder.deleteSync(recursive: true));

  group('DeviceStore', () {
    test('a strap saved is read back, and gone once forgotten', () {
      final store = DeviceStore(File('${folder.path}/strap.json'));
      expect(store.read(), isNull);

      store.save(const KnownDevice(address: 'A0:9E:1A:00:00:01', name: 'H10'));
      expect(
        DeviceStore(File('${folder.path}/strap.json')).read(),
        const KnownDevice(address: 'A0:9E:1A:00:00:01', name: 'H10'),
      );

      store.forget();
      expect(store.read(), isNull);
    });

    test('a speed sensor keeps its wheel, typed or measured (D49)', () {
      final store = DeviceStore(File('${folder.path}/speed.json'));
      const sensor = KnownDevice(address: 'AA:01', name: 'Speed');
      store.save(sensor.withWheel(2096, typed: true));
      expect(
        store.read(),
        const KnownDevice(
          address: 'AA:01',
          name: 'Speed',
          wheelMm: 2096,
          wheelTyped: true,
        ),
      );
      store.save(sensor.withWheel(null, typed: true));
      expect(store.read(), sensor);
    });

    test("a file it can't read is no strap", () {
      final file = File('${folder.path}/strap.json')..writeAsStringSync('{');

      expect(DeviceStore(file).read(), isNull);
    });
  });

  group('DeviceSearchCubit', () {
    late FakeRecorderPlatform platform;

    setUp(() => platform = FakeRecorderPlatform());

    const near = FoundDevice(address: 'A', name: 'Polar H10', rssi: -50);
    const far = FoundDevice(address: 'B', name: 'HRM-Pro', rssi: -85);

    test('it asks for nearby devices, then lists the straps found, the '
        'nearest first, each once', () async {
      platform.nearby = [far, near, const FoundDevice(address: 'B', rssi: -70)];
      final cubit = DeviceSearchCubit(platform, DeviceKind.strap);
      addTearDown(cubit.close);

      await cubit.open();
      await pumpEventQueue();

      expect(platform.asked.single, {RecorderPermission.bluetooth});
      expect(platform.scanned, [DeviceKind.strap]);
      expect(cubit.state.phase, DeviceSearchPhase.searching);
      expect(cubit.state.found.map((s) => (s.address, s.rssi)), [
        ('A', -50),
        ('B', -70),
      ]);
      // A name seen before is kept where a later sighting has none.
      expect(cubit.state.found.last.name, 'HRM-Pro');
    });

    test('refused, it looks for none and says so', () async {
      platform
        ..allows = {RecorderPermission.location}
        ..nearby = [near];
      final cubit = DeviceSearchCubit(platform, DeviceKind.strap);
      addTearDown(cubit.close);

      await cubit.open();
      await pumpEventQueue();

      expect(cubit.state.phase, DeviceSearchPhase.refused);
      expect(cubit.state.found, isEmpty);
      expect(platform.scanned, isEmpty);
    });

    test('with Bluetooth off it says so', () async {
      platform.bluetoothOn = false;
      final cubit = DeviceSearchCubit(platform, DeviceKind.strap);
      addTearDown(cubit.close);

      await cubit.open();
      await pumpEventQueue();

      expect(cubit.state.phase, DeviceSearchPhase.bluetoothOff);
    });
  });
}
