import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/location_plan.dart';

/// The device's watching of places, in memory, as a test can read it.
class MemoryLocationGateway() implements LocationReminderGateway {
  /// The places watched now.
  List<LocationWatch> watched = const [];

  /// What the device allows.
  LocationAccess allowed = LocationAccess.always;

  /// What the quiet notification of watching says.
  String watchingSays = '';

  /// How often the places were handed over.
  int replaced = 0;

  @override
  bool get available => true;

  @override
  Future<void> replace(
    List<LocationWatch> watches, {
    required String channel,
    String watching = '',
    String watchingChannel = '',
  }) async {
    watchingSays = watching;
    watched = watches;
    replaced++;
  }

  @override
  Future<LocationAccess> access() async => allowed;

  @override
  Future<LocationAccess> askWhileInUse() async => allowed;

  @override
  Future<LocationAccess> askAlways() async => allowed;

  @override
  Future<void> openSettings() async {}

  @override
  Future<LatLon?> lastKnown() async => null;
}
