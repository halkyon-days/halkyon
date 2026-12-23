import 'package:halkyone_app/halkyone_app.dart';

/// A `day` or `night` row as kept: its id and its envelope, sealed (ADR
/// 0030, D7, D37).
typedef DayRow = ({String id, Envelope envelope});

/// A `day_series` row as kept: its id, its day's and its envelope.
typedef DaySeriesRow = ({String id, String dayId, Envelope envelope});

/// Where the person's days and nights are kept: their synced `day`,
/// `day_series` and `night` rows. The repository seals and opens; this only
/// keeps.
abstract interface class DayRowGateway() {
  /// Every day row.
  Future<List<DayRow>> days();

  /// The day row [id]; null where there is none.
  Future<Envelope?> day(String id);

  /// The series rows of the day [dayId].
  Future<List<DaySeriesRow>> seriesOf(String dayId);

  /// Every night row.
  Future<List<DayRow>> nights();

  /// The night row [id]; null where there is none.
  Future<Envelope?> night(String id);

  /// Keeps [day] in place of what was there, together with [series] where
  /// that isn't null: the day's series rows not among them deleted, every
  /// payload blanked first (ADR 0002, rule 2).
  Future<void> writeDay(DayRow day, List<DaySeriesRow>? series);

  /// Keeps [night] in place of what was there.
  Future<void> writeNight(DayRow night);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
