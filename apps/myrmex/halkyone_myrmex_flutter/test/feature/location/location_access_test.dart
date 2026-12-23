import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_access.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/location_plan.dart';
import 'package:test/test.dart';

class _Gateway(var LocationAccess now) implements LocationReminderGateway {
  LocationAccess onAsk = LocationAccess.whileInUse;
  LocationAccess onAskAlways = LocationAccess.always;
  final asked = <String>[];
  int settings = 0;

  @override
  bool get available => true;

  @override
  Future<LocationAccess> access() async => now;

  @override
  Future<LocationAccess> askWhileInUse() async {
    asked.add('in use');
    return now = onAsk;
  }

  @override
  Future<LocationAccess> askAlways() async {
    asked.add('always');
    return now = onAskAlways;
  }

  @override
  Future<void> openSettings() async => settings++;

  @override
  Future<LatLon?> lastKnown() async => null;

  @override
  Future<void> replace(
    List<LocationWatch> watches, {
    required String channel,
    String watching = '',
    String watchingChannel = '',
  }) async {}
}

/// Whether places can be watched (ADR 0033, D32).
void main() {
  test('off only while places are planned and it may not watch', () async {
    final gateway = _Gateway(LocationAccess.whileInUse);
    final access = LocationReminderAccess(gateway);
    expect(access.off, isFalse);
    await access.planned(any: true);
    expect(access.off, isTrue);
    await access.planned(any: false);
    expect(access.off, isFalse);
  });

  test('planning never asks: the person is told why first', () async {
    final gateway = _Gateway(LocationAccess.none);
    await LocationReminderAccess(gateway).planned(any: true);
    expect(gateway.asked, isEmpty);
  });

  test('asks for the position first, then at all times', () async {
    final gateway = _Gateway(LocationAccess.none);
    expect(await LocationReminderAccess(gateway).ask(), isTrue);
    expect(gateway.asked, ['in use', 'always']);
  });

  test('refused the position, it stops there', () async {
    final gateway = _Gateway(LocationAccess.none)..onAsk = LocationAccess.none;
    expect(await LocationReminderAccess(gateway).ask(), isFalse);
    expect(gateway.asked, ['in use']);
  });

  test('Turn on opens the settings where the system asks no more', () async {
    final gateway = _Gateway(LocationAccess.whileInUse)
      ..onAskAlways = LocationAccess.whileInUse;
    await LocationReminderAccess(gateway).turnOn();
    expect(gateway.settings, 1);
  });

  test('Turn on leaves the settings closed once allowed', () async {
    final gateway = _Gateway(LocationAccess.whileInUse);
    final access = LocationReminderAccess(gateway);
    await access.planned(any: true);
    await access.turnOn();
    expect(gateway.settings, 0);
    expect(access.off, isFalse);
  });
}
