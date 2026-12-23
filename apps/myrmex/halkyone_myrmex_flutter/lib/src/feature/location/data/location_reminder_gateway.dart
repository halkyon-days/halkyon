import 'package:flutter/services.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/location_plan.dart';

/// How far the device may know where it is (ADR 0033, D32): [always] is what
/// arriving and leaving need, the app in the background.
enum LocationAccess() {
  none,
  whileInUse,
  always,
}

/// A point on the map.
typedef LatLon = ({double lat, double lon});

/// Where the device watches places: a foreground service on Android alone,
/// with no Google services, on the device, as the instance reads no task
/// (D32).
abstract interface class LocationReminderGateway() {
  /// Whether this device can watch places at all.
  bool get available;

  /// Makes [watches] the places watched, those watched before and no longer
  /// among them stopped; [channel] names the notifications' kind, [watching]
  /// says what the quiet notification of watching says, [watchingChannel]
  /// names its kind.
  Future<void> replace(
    List<LocationWatch> watches, {
    required String channel,
    String watching = '',
    String watchingChannel = '',
  });

  /// What the device allows now.
  Future<LocationAccess> access();

  /// Asks for the device's position while the app is in use.
  Future<LocationAccess> askWhileInUse();

  /// Asks for it at all times; from Android 11 on the system's settings of
  /// the app, the choice *Allow all the time*.
  Future<LocationAccess> askAlways();

  /// Opens the system's settings of the app.
  Future<void> openSettings();

  /// The device's last known position, where it may be read; never asks.
  Future<LatLon?> lastKnown();
}

/// No places watched: every system but Android, and tests that don't say.
class const NoLocationReminders() implements LocationReminderGateway {
  @override
  bool get available => false;

  @override
  Future<void> replace(
    List<LocationWatch> watches, {
    required String channel,
    String watching = '',
    String watchingChannel = '',
  }) async {}

  @override
  Future<LocationAccess> access() async => LocationAccess.none;

  @override
  Future<LocationAccess> askWhileInUse() async => LocationAccess.none;

  @override
  Future<LocationAccess> askAlways() async => LocationAccess.none;

  @override
  Future<void> openSettings() async {}

  @override
  Future<LatLon?> lastKnown() async => null;
}

/// The Kotlin half (`LocationReminders.kt`), through its channel.
class const AndroidLocationReminders() implements LocationReminderGateway {
  @override
  bool get available => true;

  static const _channel = MethodChannel('one.halky.myrmex/location_reminders');

  static LocationAccess _access(String? name) =>
      LocationAccess.values.asNameMap()[name] ?? LocationAccess.none;

  @override
  Future<void> replace(
    List<LocationWatch> watches, {
    required String channel,
    String watching = '',
    String watchingChannel = '',
  }) => _channel.invokeMethod<void>('replace', {
    'watches': [for (final watch in watches) watch.toJson()],
    'channel': channel,
    'watching': watching,
    'watchingChannel': watchingChannel,
  });

  @override
  Future<LocationAccess> access() async =>
      _access(await _channel.invokeMethod<String>('access'));

  @override
  Future<LocationAccess> askWhileInUse() async =>
      _access(await _channel.invokeMethod<String>('askWhileInUse'));

  @override
  Future<LocationAccess> askAlways() async =>
      _access(await _channel.invokeMethod<String>('askAlways'));

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<LatLon?> lastKnown() async {
    final at = await _channel.invokeListMethod<double>('lastKnown');
    return at == null ? null : (lat: at[0], lon: at[1]);
  }
}
