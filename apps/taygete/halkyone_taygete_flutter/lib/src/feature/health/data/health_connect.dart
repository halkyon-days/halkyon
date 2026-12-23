import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_import.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_records.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';

/// Since when Taygete asks for sessions read whole: as far back as Health
/// Connect lets it.
final _always = DateTime.utc(2000);

/// A person's workouts and Health Connect on this phone (ADR 0030, D31):
/// with writing on, every workout of Taygete's written there, and written
/// again or deleted as it changes; with reading on, the sessions of the
/// apps the person chose brought in as workouts; with reading weights on,
/// other apps' weights brought in to [weights] (D64). Taygete's own store
/// stays what counts.
class HealthConnect(
  /// Health Connect itself.
  final HealthPlatform platform,
  final HealthStore _store,
  final WorkoutRepository _workouts, {

  /// Where weights read come in; none, none are read.
  final WeightRepository? weights,
}) {
  late HealthSettings _settings = _store.read();
  late final _following = CoalescingRunner(
    _follow,
    onError: (error, stackTrace) => _failed('written', error, stackTrace),
  );
  late final _reading = CoalescingRunner(
    _read,
    onError: (error, stackTrace) => _failed('read', error, stackTrace),
  );
  final _changes = StreamController<HealthSettings>.broadcast();
  StreamSubscription<void>? _workoutChanges;

  /// Apps just turned on, whose earlier sessions the next read brings.
  final _newApps = <String>{};

  /// What is on, what was written and what was read.
  HealthSettings get settings => _settings;

  /// Fires with the settings whenever they change.
  Stream<HealthSettings> get changes => _changes.stream;

  /// Writes what changed while the app was closed and reads what other apps
  /// wrote meanwhile; then follows the workouts.
  void start() {
    _workoutChanges = _workouts.changes.listen(
      (_) => unawaited(_following.run()),
    );
    unawaited(_following.run());
    unawaited(_reading.run());
  }

  /// Reads what other apps wrote since the last read (as the app comes to
  /// the front); nothing with reading off.
  Future<void> read() => _reading.run();

  /// Completes once nothing is being written or read.
  Future<void> get idle async {
    await _following.idle;
    await _reading.idle;
  }

  /// Turns writing [on], asking Health Connect first; whether it is on.
  Future<bool> setWriting({required bool on}) async {
    if (!on) {
      _update(_settings.copyWith(writes: false));
      return false;
    }
    final granted = await platform.ask({HealthAccess.write});
    final writes = granted.contains(HealthAccess.write);
    _update(_settings.copyWith(writes: writes, writeRefused: !writes));
    if (writes) {
      unawaited(_following.run());
    }
    return writes;
  }

  /// Turns reading [on], asking Health Connect first for reading and for
  /// the history (which may be refused alone: then the last 30 days come);
  /// whether it is on.
  Future<bool> setReading({required bool on}) async {
    if (!on) {
      _update(_settings.copyWith(reads: false));
      return false;
    }
    final granted = await platform.ask({
      HealthAccess.read,
      HealthAccess.history,
    });
    final reads = granted.contains(HealthAccess.read);
    _update(_settings.copyWith(reads: reads, readRefused: !reads));
    if (reads) {
      await _reading.run();
    }
    return reads;
  }

  /// Turns reading other apps' weights [on] (D64), asking Health Connect
  /// first; whether it is on.
  Future<bool> setReadingWeights({required bool on}) async {
    if (!on) {
      _update(_settings.copyWith(readsWeights: false));
      return false;
    }
    final granted = await platform.ask({HealthAccess.weight});
    final reads = granted.contains(HealthAccess.weight);
    _update(
      _settings.copyWith(readsWeights: reads, weightsRefused: !reads),
    );
    if (reads) {
      await _reading.run();
    }
    return reads;
  }

  /// Takes the sessions of [app], or no longer; turned on, those it wrote
  /// before come in too.
  Future<void> setApp(String app, {required bool on}) async {
    final known = _settings.apps[app] ?? const SourceApp();
    _update(
      _settings.copyWith(
        apps: {
          ..._settings.apps,
          app: SourceApp(name: known.name, on: on),
        },
      ),
    );
    if (on && _settings.reads) {
      _newApps.add(app);
      await _reading.run();
    }
  }

  /// Brings in the track of the imported workout [id] from Health Connect,
  /// which may ask the person first; whether one came.
  Future<bool> bringInTrack(String id) async {
    final workout = (await _workouts.all()).where((w) => w.id == id).first;
    final content = workout.content;
    final origin = content?.origin;
    if (content == null || origin == null) {
      return false;
    }
    final fixes = await platform.route(origin.sessionId);
    if (fixes == null || fixes.isEmpty) {
      return false;
    }
    await _workouts.addSeries(id, trackSeries(content, fixes));
    return true;
  }

  /// Stops listening; what is being written or read is waited for.
  Future<void> dispose() async {
    await _workoutChanges?.cancel();
    await idle;
    await _changes.close();
  }

  void _update(HealthSettings settings) {
    if (settings == _settings) {
      return;
    }
    _settings = settings;
    _store.save(settings);
    if (!_changes.isClosed) {
      _changes.add(settings);
    }
  }

  void _failed(String what, Object error, StackTrace stackTrace) => log(
    'Health Connect not $what: ${error.runtimeType}',
    name: 'Health',
    error: error,
    stackTrace: stackTrace,
  );

  /// Remembers the imported workouts deleted, so they don't come back, and
  /// writes what changed.
  Future<void> _follow() async {
    final workouts = await _workouts.all();
    final kept = {for (final workout in workouts) workout.id};
    final gone = {
      for (final MapEntry(key: id, value: session)
          in _settings.imported.entries)
        if (!kept.contains(id)) id: session,
    };
    if (gone.isNotEmpty) {
      _update(
        _settings.copyWith(
          imported: {..._settings.imported}
            ..removeWhere((id, _) => gone.containsKey(id)),
          dismissed: {..._settings.dismissed, ...gone.values},
        ),
      );
    }
    if (_settings.writes) {
      try {
        await _write(workouts);
      } on HealthRefused {
        _update(_settings.copyWith(writes: false, writeRefused: true));
      }
    }
  }

  /// Writes each workout of Taygete's not written as it is now, the Loop's
  /// among them (D39), and deletes there those deleted here; one that
  /// doesn't open on this device is left as it is, one brought in from there
  /// is never written back.
  Future<void> _write(List<StoredWorkout> workouts) async {
    for (final workout in workouts) {
      final content = workout.content;
      if (content == null ||
          (content.origin?.fromHealthConnect ?? false) ||
          !_settings.writes) {
        continue;
      }
      // Without the weather, which Health Connect doesn't hold (ADR 0036,
      // D4): a workout's weather kept writes nothing again.
      final fingerprint = _fingerprintOf(
        encodeWorkout(content.withWeather(null)),
      );
      final before = _settings.written[workout.id];
      if (before?.fingerprint == fingerprint) {
        continue;
      }
      final version = (before?.version ?? 0) + 1;
      final records = healthRecordsOf(
        workout.id,
        content,
        await _workouts.series(workout.id),
        version: version,
      );
      await platform.write(records);
      final clientIds = clientIdsOf(records);
      if (before != null) {
        await platform.delete(_without(before.clientIds, clientIds));
      }
      _update(
        _settings.copyWith(
          written: {
            ..._settings.written,
            workout.id: WrittenWorkout(
              version: version,
              fingerprint: fingerprint,
              clientIds: clientIds,
            ),
          },
        ),
      );
    }
    final kept = {for (final workout in workouts) workout.id};
    for (final MapEntry(key: id, value: written)
        in _settings.written.entries.toList()) {
      if (!kept.contains(id)) {
        await platform.delete(written.clientIds);
        _update(
          _settings.copyWith(written: {..._settings.written}..remove(id)),
        );
      }
    }
  }

  /// Reads what other apps wrote: their sessions, then their weights.
  Future<void> _read() async {
    await _readSessions();
    await _readWeights();
  }

  /// Other apps' weights not read before (D64), each a weight of Taygete's
  /// own; one within ten minutes and a tenth of a kilogram of one the
  /// person entered in Taygete is the same, and stays out.
  Future<void> _readWeights() async {
    final store = weights;
    if (store == null || !_settings.readsWeights) {
      return;
    }
    try {
      final found = await platform.weights(from: _always);
      final kept = await store.all();
      final own = [
        for (final weight in kept)
          if (weight.content case final content?
              when content.source == WeightSource.own)
            content,
      ];
      final taken = {..._settings.takenWeights};
      final known = {
        ...taken,
        for (final weight in kept) ?weight.content?.healthId,
      };
      for (final weight in found) {
        if (known.contains(weight.id)) {
          continue;
        }
        known.add(weight.id);
        taken.add(weight.id);
        final double = own.any(
          (entered) =>
              entered.at.difference(weight.at).abs() <=
                  const Duration(minutes: 10) &&
              (entered.kilograms - weight.kilograms).abs() <= 0.1 + 1e-9,
        );
        if (!double) {
          await store.save(
            WeightContent(
              at: weight.at,
              kilograms: weight.kilograms,
              source: WeightSource.healthConnect,
              healthId: weight.id,
              app: weight.app,
            ),
          );
        }
      }
      _update(_settings.copyWith(takenWeights: taken));
    } on HealthRefused {
      _update(_settings.copyWith(readsWeights: false, weightsRefused: true));
    }
  }

  /// Reads the sessions written since the last read, through the changes
  /// token; all of them where there is none yet, or it expired.
  Future<void> _readSessions() => _guarded(() async {
    if (!_settings.reads) {
      return;
    }
    if (_newApps.isNotEmpty) {
      final apps = {..._newApps};
      _newApps.clear();
      await _take(await platform.sessions(from: _always, apps: apps));
    }
    final token = _settings.token;
    final changes = token == null ? null : await platform.changes(token);
    if (changes == null || changes.expired) {
      // The token first, so that nothing written during the read is missed;
      // a session read twice is known.
      final next = await platform.changesToken();
      await _take(await platform.sessions(from: _always));
      _update(_settings.copyWith(token: () => next));
    } else {
      await _take(changes.sessions);
      _update(_settings.copyWith(token: () => changes.token));
    }
  });

  /// [action], reading turned off where Health Connect took it back.
  Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } on HealthRefused {
      _update(_settings.copyWith(reads: false, readRefused: true));
    }
  }

  /// Notes the apps [sessions] came from, and brings in those of the apps
  /// taken: each a workout, unless Taygete has it already, deleted it, can't
  /// record its kind, or recorded it itself (a double: its heart rate is
  /// added where Taygete's has none).
  Future<void> _take(List<OtherSession> sessions) async {
    final apps = {..._settings.apps};
    for (final session in sessions) {
      final known = apps[session.app];
      if (known == null || (known.name == null && session.appName != null)) {
        apps[session.app] = SourceApp(
          name: session.appName,
          on: known?.on ?? false,
        );
      }
    }
    _update(_settings.copyWith(apps: apps));

    final workouts = await _workouts.all();
    final taken = {
      ..._settings.imported.values,
      for (final workout in workouts) ?workout.content?.origin?.sessionId,
    };
    for (final session in sessions) {
      if (!(_settings.apps[session.app]?.on ?? false) ||
          session.activity == null ||
          _settings.dismissed.contains(session.id) ||
          taken.contains(session.id)) {
        continue;
      }
      taken.add(session.id);
      final double = workouts
          .where(
            (workout) =>
                workout.content != null && isDouble(session, workout.content!),
          )
          .firstOrNull;
      if (double != null) {
        await _addHeartRate(double, session);
        continue;
      }
      final (content, series) = importedWorkout(
        session,
        await platform.samples(session),
      );
      final id = await _workouts.save(content, series);
      _update(
        _settings.copyWith(imported: {..._settings.imported, id: session.id}),
      );
    }
  }

  /// [session]'s heart rate added to Taygete's own [workout] where it has
  /// none.
  Future<void> _addHeartRate(
    StoredWorkout workout,
    OtherSession session,
  ) async {
    final content = workout.content!;
    if (content.origin != null) {
      return;
    }
    final series = await _workouts.series(workout.id);
    if (series.any((chunk) => chunk.kind == SeriesKind.heartRate)) {
      return;
    }
    final samples = await platform.samples(session);
    final rates = [
      for (final rate in samples.heartRates)
        if (!rate.time.isBefore(content.startedAt) &&
            !rate.time.isAfter(content.endedAt))
          rate,
    ];
    if (rates.isNotEmpty) {
      await _workouts.addSeries(workout.id, heartRateSeries(content, rates));
    }
  }
}

/// The client IDs of [before] that [now] no longer has.
Map<HealthRecordKind, List<String>> _without(
  Map<HealthRecordKind, List<String>> before,
  Map<HealthRecordKind, List<String>> now,
) => {
  for (final MapEntry(:key, :value) in before.entries)
    if (value.where((id) => !(now[key]?.contains(id) ?? false)).toList()
        case final gone when gone.isNotEmpty)
      key: gone,
};

/// What [healthRecordsOf] gives, counted up as it gives more (2: the
/// cadences, the power meter's watts and the wheel's speed, D51), so that
/// workouts written before are written again.
const healthRecordsVersion = 2;

/// A fingerprint of [payload] and [healthRecordsVersion] that stays the
/// same across runs (FNV-1a, 32 bits): only whether a workout, or what Taygete
/// writes of it, changed since it was written, nothing to keep secret. The
/// first version's fingerprints were of the payload alone.
int _fingerprintOf(ByteData payload) {
  var hash = 0x811c9dc5;
  hash = ((hash ^ healthRecordsVersion) * 0x01000193) & 0xffffffff;
  for (var i = 0; i < payload.lengthInBytes; i++) {
    hash = ((hash ^ payload.getUint8(i)) * 0x01000193) & 0xffffffff;
  }
  return hash;
}
