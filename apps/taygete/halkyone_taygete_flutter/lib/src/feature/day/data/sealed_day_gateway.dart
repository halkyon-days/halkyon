import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/heart_chunks.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';

/// The person's days and nights on Serverpod's engine (ADR 0030, D37),
/// sealed with their key as their workouts are (D7): one `day` row a date,
/// one `night` row a date, a day's heart rate in rows of three hours sealed
/// for their day; every ID made from the date (and the chunk's place) under a
/// key of the account's (D57), so a day read again, here or on another
/// phone, writes the same rows, the last writer winning, and the instance
/// reads no date from an ID. A row that doesn't open here is left out: what
/// is sealed doesn't say its date.
class SealedDayGateway(final DayRowGateway _gateway, final TaygeteKeys _keys)
    implements DayGateway {
  late final _envelope = PayloadEnvelope(_keys.cipher);
  StreamSubscription<void>? _remote;

  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _remote = _gateway.remoteChanges.listen(_changes.add),
    onCancel: () => _remote?.cancel(),
  );

  @override
  Stream<void> get changes => _changes.stream;

  String _dayId(DateTime date) => _keys.rowId('train/day/${dayKey(date)}');

  String _nightId(DateTime date) => _keys.rowId('train/night/${dayKey(date)}');

  String _chunkId(DateTime date, int index) =>
      _keys.rowId('train/day/${dayKey(date)}/heart/$index');

  @override
  Future<List<StoredDay>> all() async {
    await _keys.refresh();
    final days = <DateTime, DayContent>{
      for (final row in await _gateway.days())
        if (_open(row.envelope, table: 'day', id: row.id) case final payload?)
          if (decodeDay(payload) case final day?)
            if (_dayId(day.date) == row.id) day.date: day,
    };
    final nights = <DateTime, NightContent>{
      for (final row in await _gateway.nights())
        if (_open(row.envelope, table: 'night', id: row.id) case final payload?)
          if (decodeNight(payload) case final night?)
            if (_nightId(night.date) == row.id) night.date: night,
    };
    return [
      for (final date in {...days.keys, ...nights.keys})
        StoredDay(
          id: _dayId(date),
          date: date,
          day: days[date],
          night: nights[date],
        ),
    ];
  }

  @override
  Future<DayContent?> day(DateTime date) async {
    await _keys.refresh();
    if (!_keys.unlocked) {
      return null;
    }
    final id = _dayId(date);
    return switch (await _gateway.day(id)) {
      final envelope? => switch (_open(envelope, table: 'day', id: id)) {
        final payload? => decodeDay(payload),
        null => null,
      },
      null => null,
    };
  }

  @override
  Future<NightContent?> night(DateTime date) async {
    await _keys.refresh();
    if (!_keys.unlocked) {
      return null;
    }
    final id = _nightId(date);
    return switch (await _gateway.night(id)) {
      final envelope? => switch (_open(envelope, table: 'night', id: id)) {
        final payload? => decodeNight(payload),
        null => null,
      },
      null => null,
    };
  }

  @override
  Future<List<HeartRun>> heart(DateTime date) async {
    await _keys.refresh();
    if (!_keys.unlocked) {
      return [];
    }
    final dayId = _dayId(date);
    return [
      for (final row in await _gateway.seriesOf(dayId))
        if (_open(
              row.envelope,
              table: 'day_series',
              id: row.id,
              bound: 'day:$dayId',
            )
            case final payload?)
          ...?decodeHeart(payload),
    ];
  }

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<void> writeDay(DayContent day, List<HeartRun>? heart) async {
    final keyId = await _keys.keyToWrite();
    final id = _dayId(day.date);
    await _gateway.writeDay(
      (
        id: id,
        envelope: _envelope.seal(
          encodeDay(day),
          keyId: keyId,
          table: 'day',
          id: id,
        ),
      ),
      heart == null
          ? null
          : [
              for (final MapEntry(:key, :value) in heartChunks(heart).entries)
                if (_chunkId(day.date, key) case final chunkId)
                  (
                    id: chunkId,
                    dayId: id,
                    envelope: _envelope.seal(
                      encodeHeart(value),
                      keyId: keyId,
                      table: 'day_series',
                      id: chunkId,
                      bound: 'day:$id',
                    ),
                  ),
            ],
    );
    _changes.add(null);
  }

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<void> writeNight(NightContent night) async {
    final keyId = await _keys.keyToWrite();
    final id = _nightId(night.date);
    await _gateway.writeNight((
      id: id,
      envelope: _envelope.seal(
        encodeNight(night),
        keyId: keyId,
        table: 'night',
        id: id,
      ),
    ));
    _changes.add(null);
  }

  @override
  Future<void> dispose() => _changes.close();

  /// The payload of [envelope], opened where it is sealed and opens for
  /// where it is kept; null otherwise, a readable one included.
  ByteData? _open(
    Envelope envelope, {
    required String table,
    required String id,
    String bound = '',
  }) {
    if (envelope.keyId == null) {
      return null;
    }
    return switch (_envelope.open(
      envelope,
      table: table,
      id: id,
      bound: bound,
    )) {
      Readable(:final payload) => payload,
      Locked() => null,
    };
  }
}
