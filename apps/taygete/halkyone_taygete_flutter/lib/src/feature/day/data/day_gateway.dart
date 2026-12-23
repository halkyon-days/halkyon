import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';

/// Where the person's days and nights from the Loop are kept, in the model's
/// terms: on Serverpod's engine sealed with the person's key
/// (`SealedDayGateway`). What can't be read
/// here is left out: a sealed row doesn't say its date.
abstract interface class DayGateway() {
  /// Fires when the days changed, here or on another device.
  Stream<void> get changes;

  /// Every date with a day or a night that can be read here.
  Future<List<StoredDay>> all();

  /// The day of [date], where one can be read here.
  Future<DayContent?> day(DateTime date);

  /// The night that ended [date], where one can be read here.
  Future<NightContent?> night(DateTime date);

  /// The 24/7 heart rate of [date] that can be read here now.
  Future<List<HeartRun>> heart(DateTime date);

  /// Keeps [day] in place of what was kept of its date, with [heart] in
  /// place of its heart rate where that isn't null.
  Future<void> writeDay(DayContent day, List<HeartRun>? heart);

  /// Keeps [night] in place of what was kept of its date.
  Future<void> writeNight(NightContent night);

  /// Closes what it holds open.
  Future<void> dispose();
}
