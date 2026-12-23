import 'package:flutter/foundation.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/heart_chunks.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/sealed_day_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';

/// The person's days and nights from the Loop (ADR 0030, D37), wherever they
/// are kept ([DayGateway]: sealed on Serverpod's engine): a day, a night and a day's heart rate a date, a day
/// read again written over what was kept of it, the last writer winning.
class DayRepository(final DayGateway _gateway) {
  /// The days in [rows] on Serverpod's engine, sealed with the person's key
  /// ([keys]).
  factory sealed(DayRowGateway rows, TaygeteKeys keys) =>
      DayRepository(SealedDayGateway(rows, keys));

  /// Fires when the days changed, here or on another device.
  Stream<void> get changes => _gateway.changes;

  /// Every date with a day or a night that can be read here, newest first.
  Future<List<StoredDay>> all() async =>
      (await _gateway.all())..sort((a, b) => b.date.compareTo(a.date));

  /// The day of [date], where one can be read here.
  Future<DayContent?> day(DateTime date) => _gateway.day(date);

  /// The night that ended [date], where one can be read here.
  Future<NightContent?> night(DateTime date) => _gateway.night(date);

  /// The 24/7 heart rate of [date] that can be read here, in time order.
  Future<List<HeartRun>> heart(DateTime date) async =>
      heartInOrder(await _gateway.heart(date));

  /// Keeps what a read of the Loop brought ([lines]): each date's summary,
  /// Nightly Recharge, skin temperature and heart rate in place of what was
  /// kept of them, what the read didn't bring as it was; each night in place
  /// of the one before. Writes nothing where nothing changed; throws
  /// `KeysMissing` where the days are sealed and this device can't seal.
  Future<void> take(LoopLines lines) async {
    if (lines.isEmpty && lines.nights.isEmpty) {
      return;
    }
    for (final date in lines.dates) {
      final before = await _gateway.day(date) ?? DayContent(date: date);
      final summary = lines.summaries[date];
      final day = DayContent(
        date: date,
        steps: summary == null ? before.steps : summary.steps,
        metres: summary == null ? before.metres : summary.metres,
        activityCalories: summary == null
            ? before.activityCalories
            : summary.activityCalories,
        trainingCalories: summary == null
            ? before.trainingCalories
            : summary.trainingCalories,
        bmrCalories: summary == null ? before.bmrCalories : summary.bmrCalories,
        goal: summary == null ? before.goal : summary.goal,
        achieved: summary == null ? before.achieved : summary.achieved,
        times: summary == null ? before.times : summary.times,
        recharge: lines.recharges[date] ?? before.recharge,
        skin: lines.skins[date] ?? before.skin,
      );
      final heart = lines.hearts[date];
      final heartChanged =
          heart != null &&
          !listEquals(await this.heart(date), heartInOrder(heart));
      if (day == before && !heartChanged) {
        continue;
      }
      await _gateway.writeDay(day, heartChanged ? heart : null);
    }
    for (final night in lines.nights.values) {
      if (await _gateway.night(night.date) == night) {
        continue;
      }
      await _gateway.writeNight(night);
    }
  }

  /// Keeps [day] with its [heart] rate as an export held them (ADR 0075,
  /// D4), unless a day of its date is kept that opens here; whether it was
  /// kept now.
  Future<bool> restoreDay(DayContent day, List<HeartRun> heart) async {
    if (await _gateway.day(day.date) != null) {
      return false;
    }
    await _gateway.writeDay(day, heart.isEmpty ? null : heart);
    return true;
  }

  /// Keeps [night] as an export held it, unless a night of its date is kept
  /// that opens here; whether it was kept now.
  Future<bool> restoreNight(NightContent night) async {
    if (await _gateway.night(night.date) != null) {
      return false;
    }
    await _gateway.writeNight(night);
    return true;
  }

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
