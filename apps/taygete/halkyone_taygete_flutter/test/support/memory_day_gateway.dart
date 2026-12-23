import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_row_gateway.dart';

/// [DayRowGateway] in memory, whose rows a test changes as an instance could;
/// it records the envelopes written, so a test sees what reached it.
class MemoryDayGateway() implements DayRowGateway {
  final dayRows = <String, Envelope>{};
  final seriesRows = <String, DaySeriesRow>{};
  final nightRows = <String, Envelope>{};

  /// Every envelope ever written, in order.
  final written = <Envelope>[];

  final _remote = StreamController<void>.broadcast();

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  @override
  Future<List<DayRow>> days() async => [
    for (final MapEntry(:key, :value) in dayRows.entries)
      (id: key, envelope: value),
  ];

  @override
  Future<Envelope?> day(String id) async => dayRows[id];

  @override
  Future<List<DaySeriesRow>> seriesOf(String dayId) async => [
    for (final row in seriesRows.values)
      if (row.dayId == dayId) row,
  ];

  @override
  Future<List<DayRow>> nights() async => [
    for (final MapEntry(:key, :value) in nightRows.entries)
      (id: key, envelope: value),
  ];

  @override
  Future<Envelope?> night(String id) async => nightRows[id];

  @override
  Future<void> writeDay(DayRow day, List<DaySeriesRow>? series) async {
    dayRows[day.id] = day.envelope;
    written.add(day.envelope);
    if (series != null) {
      seriesRows.removeWhere((_, row) => row.dayId == day.id);
      for (final row in series) {
        seriesRows[row.id] = row;
        written.add(row.envelope);
      }
    }
  }

  @override
  Future<void> writeNight(DayRow night) async {
    nightRows[night.id] = night.envelope;
    written.add(night.envelope);
  }

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
