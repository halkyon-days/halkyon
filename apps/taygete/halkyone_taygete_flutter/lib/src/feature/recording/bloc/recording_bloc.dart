import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/recorder_music.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recording_file.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Recording a workout (ADR 0030, D21): asks the permissions as it starts
/// (D19), starts the platform's recorder into the person's recording file
/// (D18), follows its lines, and saves the recording as a workout or throws
/// it away once stopped. As it opens, it finds a recording still running (the
/// app was gone, the service not), one cut off, or one stopped and not saved.
/// It remembers the person's heart-rate strap, which a recording uses unless
/// it is switched off for it (D27), the bike's sensors a ride uses (D49),
/// and their rower, which a row needs
/// (D28); their Loop, where they have one, gives the heart rate while no
/// strap does (D41). A recording may run an interval plan (D42), which the
/// recorder runs, its cues given there, and follow a route (D45), which the
/// recorder guides along.
///
/// The recorder decides the pauses (D16); this works out what the screen and
/// the notification show from the same lines the file holds.
class RecordingBloc(
  final RecorderPlatform _platform,
  final WorkoutRepository _workouts,

  /// The person's recording file, in their folder.
  final File _file,

  /// The person's devices on this device, each kind in a file of their
  /// folder: the strap, the rower, the bike's sensors (D49).
  final Map<DeviceKind, DeviceStore> _devices, {

  /// What the notification shows of [LiveRecording], in the app's language.
  required final RecorderNotice Function(LiveRecording live) notice,

  /// A second passing, while it records; every second by default.
  Stream<void>? ticks,

  /// The person's Loop as a recording starts; null where they have none.
  final String? Function()? loop,

  /// A plan as the recorder takes it (`recorderPlanOf`), in the app's
  /// language and with the person's heart rates.
  /// With [musicOf]'s cadence model, a pace's or a speed's step asks the
  /// music for a cadence (D47).
  final Future<Map<String, Object?>> Function(
    PlanContent plan, {
    CadenceModel? cadence,
  })?
  planOf,

  /// What a recording of an activity plays, as the recorder takes it
  /// (`recorderMusicOf`, D48); null where it plays nothing.
  final Future<RecorderMusic?> Function(MusicChoice choice, Activity activity)?
  musicOf,

  /// A route as the recorder takes it (`recorderRouteOf`) for the activity
  /// recorded, in the app's language.
  final Map<String, Object?> Function(RouteContent route, Activity activity)?
  routeOf,

  /// The words a recording of an activity announces each distance in
  /// (`recorderAnnouncementsOf`, D49), in the app's language; null where it
  /// announces none.
  final Map<String, Object?>? Function(Activity activity)? announcementsOf,
}) extends Bloc<RecordingEvent, RecordingState> {
  this : super(const RecordingState()) {
    on<RecordingEventOpened>(_onOpened);
    on<RecordingEventStartRequested>(_onStart);
    on<RecordingEventPauseRequested>((event, emit) => _platform.pause());
    on<RecordingEventResumeRequested>((event, emit) => _platform.resume());
    on<RecordingEventLapRequested>((event, emit) => _platform.lap());
    on<RecordingEventStopRequested>(_onStop);
    on<RecordingEventSaveRequested>(_onSave);
    on<RecordingEventDiscardRequested>(_onDiscard);
    on<RecordingEventDeviceChosen>((event, emit) {
      _storeOf(event.kind).save(event.device);
      emit(state._withDevice(event.kind, event.device));
    });
    on<RecordingEventWheelSet>((event, emit) {
      final sensor = state.speedSensor;
      if (sensor == null) {
        return;
      }
      final updated = sensor.withWheel(event.mm, typed: true);
      _storeOf(DeviceKind.speedSensor).save(updated);
      emit(state._withDevice(DeviceKind.speedSensor, updated));
    });
    on<RecordingEventDeviceForgotten>((event, emit) {
      _storeOf(event.kind).forget();
      emit(state._withDevice(event.kind, null));
    });
    on<RecordingEventLineWritten>((event, emit) {
      _lines.add(event.line);
      // A pause, its end or the end show at once; samples, the sensors'
      // readings among them, with the next second.
      if (!_sample.hasMatch(event.line)) {
        _refresh(emit);
      }
    });
    on<RecordingEventTicked>((event, emit) {
      _recoverHeader();
      _refresh(emit);
    });
  }

  final RecorderNotice Function(LiveRecording live) _notice = notice;
  final Stream<void> _ticks =
      ticks ?? Stream<void>.periodic(const Duration(seconds: 1));

  static final _sample = RegExp('^(?:[phsbwcr]|pw) ');

  /// The lines the recorder wrote so far, each read as it came.
  var _lines = RecordingReader();
  StreamSubscription<String>? _following;
  StreamSubscription<void>? _ticking;

  /// What the notification shows now, so it is told only of changes.
  (String, String, bool)? _shown;

  DeviceStore _storeOf(DeviceKind kind) => _devices[kind]!;

  Future<void> _onOpened(
    RecordingEventOpened event,
    Emitter<RecordingState> emit,
  ) async {
    final lastActivity = await _lastActivity();
    final devices = {
      for (final MapEntry(:key, :value) in _devices.entries) key: ?value.read(),
    };
    if (await _platform.isRecording()) {
      _follow();
      emit(
        RecordingState(
          phase: RecordingPhase.recording,
          lastActivity: lastActivity,
          devices: devices,
        ),
      );
      return;
    }
    final kept = _kept();
    emit(
      RecordingState(
        phase: switch (kept) {
          null => RecordingPhase.idle,
          Recording(finished: true) => RecordingPhase.stopped,
          _ => RecordingPhase.cutOff,
        },
        lastActivity: lastActivity,
        recording: kept,
        devices: devices,
      ),
    );
  }

  Future<void> _onStart(
    RecordingEventStartRequested event,
    Emitter<RecordingState> emit,
  ) async {
    // Asked anew: a refusal before says nothing of this one.
    emit(
      state.copyWith(
        locationRefused: false,
        bluetoothRefused: false,
        activityRefused: false,
        rowerMissing: false,
      ),
    );
    final activity = event.activity;
    final gps = usesGps(activity);
    final rows = activity == Activity.indoorRowing;
    // With no GPS and perhaps no device, the physical activity's permission
    // is what lets Android 14 on run the service (D66).
    final indoorRide = activity == Activity.indoorCycling;
    final rower = state.rower;
    if (rows && rower == null) {
      emit(state.copyWith(rowerMissing: true));
      return;
    }
    final autoPause = !event.autoPause
        ? null
        : switch (activity) {
            Activity.cycling => AutoPauseBy.bike,
            Activity.running ||
            Activity.walking ||
            Activity.hiking => AutoPauseBy.steps,
            Activity.indoorRowing => AutoPauseBy.strokes,
            // Nothing tells a ride indoors from a rest (D66).
            Activity.indoorCycling => null,
            // Not recorded on the phone (D39): only the Loop brings it; a
            // strength session is the app's (ADR 0035).
            Activity.other || Activity.strength => null,
          };
    final granted = await _platform.ask({
      // The rower's connection, which also gives Android its service's type.
      if (rows) RecorderPermission.bluetooth,
      if (gps) RecorderPermission.location,
      RecorderPermission.notifications,
      // Steps on foot whatever pauses it: they are the workout's cadence
      // and what its music follows (D48).
      if (autoPause == AutoPauseBy.steps || playsMusic(activity) || indoorRide)
        RecorderPermission.activity,
    });
    if (gps && !granted.contains(RecorderPermission.location)) {
      emit(state.copyWith(locationRefused: true));
      return;
    }
    if (rows && !granted.contains(RecorderPermission.bluetooth)) {
      emit(state.copyWith(bluetoothRefused: true));
      return;
    }
    if (indoorRide && !granted.contains(RecorderPermission.activity)) {
      emit(state.copyWith(activityRefused: true));
      return;
    }
    final music = switch (musicOf) {
      final musicOf? => await musicOf(event.music, activity),
      null => null,
    };
    final plan = switch ((event.plan, planOf)) {
      (final plan?, final planOf?) => await planOf(
        plan,
        cadence: music == null || activity != Activity.running
            ? null
            : music.cadence,
      ),
      _ => null,
    };
    final route = switch ((event.route, routeOf)) {
      (final route?, final routeOf?) when gps && route.planned != null =>
        routeOf(route, activity),
      _ => null,
    };
    final now = clock.now().toUtc();
    final notice = _notice(
      liveOf(Recording(activity: activity, startedAt: now), now),
    );
    await _platform.start(
      path: _file.path,
      activity: activity,
      autoPause: autoPause,
      notice: notice,
      strap: event.useStrap ? state.strap?.address : null,
      rower: rows ? rower?.address : null,
      speedSensor: activity.rides ? state.speedSensor?.address : null,
      wheelMm: activity.rides && state.speedSensor != null
          ? state.speedSensor?.wheelMm ?? defaultWheelMm
          : null,
      powerMeter: activity.rides ? state.powerMeter?.address : null,
      loop: loop?.call(),
      plan: plan,
      route: route,
      music: music?.music,
      announce: event.announce ? announcementsOf?.call(activity) : null,
    );
    _shown = _keyOf(notice);
    _follow();
    emit(
      RecordingState(
        phase: RecordingPhase.recording,
        lastActivity: activity,
        live: liveOf(Recording(activity: activity, startedAt: now), now),
        devices: state.devices,
      ),
    );
  }

  Future<void> _onStop(
    RecordingEventStopRequested event,
    Emitter<RecordingState> emit,
  ) async {
    await _platform.stop();
    _unfollow();
    final recording = _kept();
    emit(
      RecordingState(
        phase: recording == null ? RecordingPhase.idle : RecordingPhase.stopped,
        lastActivity: state.lastActivity,
        recording: recording,
        devices: state.devices,
      ),
    );
  }

  Future<void> _onSave(
    RecordingEventSaveRequested event,
    Emitter<RecordingState> emit,
  ) async {
    final recording = state.recording;
    if (recording == null) {
      return;
    }
    final (content, series) = recordedWorkout(recording);
    final String saved;
    try {
      saved = await _workouts.save(content, series);
    } on Object catch (error) {
      // The file stays, to be saved once it can be.
      log('A recording not saved: ${error.runtimeType}', name: 'Recording');
      emit(state.copyWith(saveFailed: true));
      return;
    }
    await _forget();
    emit(
      RecordingState(
        phase: RecordingPhase.idle,
        lastActivity: recording.activity,
        devices: _measured(recording),
        saved: saved,
      ),
    );
  }

  /// The devices, the speed sensor's wheel measured by [recording]'s GPS
  /// where the person didn't type it and GPS covered the ride (D49,
  /// `measuredWheelMm`): the first measure as it is, later ones moving it
  /// by a quarter.
  Map<DeviceKind, KnownDevice> _measured(Recording recording) {
    final sensor = state.speedSensor;
    final measured = measuredWheelMm(recording);
    if (sensor == null || sensor.wheelTyped || measured == null) {
      return state.devices;
    }
    final mm = switch (sensor.wheelMm) {
      final before? => ((3 * before + measured) / 4).round(),
      null => measured,
    };
    final updated = sensor.withWheel(mm, typed: false);
    _storeOf(DeviceKind.speedSensor).save(updated);
    return {...state.devices, DeviceKind.speedSensor: updated};
  }

  Future<void> _onDiscard(
    RecordingEventDiscardRequested event,
    Emitter<RecordingState> emit,
  ) async {
    await _forget();
    emit(
      RecordingState(
        phase: RecordingPhase.idle,
        lastActivity: state.lastActivity,
        devices: state.devices,
      ),
    );
  }

  /// Follows the recorder's lines, from the file's first.
  void _follow() {
    _lines = RecordingReader();
    _following = _platform.lines().listen(
      (line) => add(RecordingEventLineWritten(line)),
    );
    _ticking = _ticks.listen((_) => add(const RecordingEventTicked()));
  }

  /// Stops following the recorder; nothing waits for that to be done, as
  /// nothing more is read from it.
  void _unfollow() {
    unawaited(_following?.cancel());
    unawaited(_ticking?.cancel());
    _following = null;
    _ticking = null;
    _shown = null;
  }

  /// Works out what shows from the lines so far, and tells the notification
  /// where that changed.
  void _refresh(Emitter<RecordingState> emit) {
    if (state.phase != RecordingPhase.recording) {
      return;
    }
    final recording = _lines.recording;
    if (recording == null) {
      return;
    }
    final live = liveOf(recording, clock.now().toUtc());
    emit(state.copyWith(live: live));
    final notice = _notice(live);
    final key = _keyOf(notice);
    if (key != _shown) {
      _shown = key;
      unawaited(_platform.show(notice));
    }
  }

  /// Takes the header from the file where the lines came without it: the
  /// recorder began after the app listened, and wrote its header before
  /// handing lines on (D65). The file has it once the recorder flushed, within
  /// seconds.
  void _recoverHeader() {
    if (!_lines.headless || !_file.existsSync()) {
      return;
    }
    final RandomAccessFile opened;
    try {
      opened = _file.openSync();
    } on FileSystemException {
      return;
    }
    try {
      // The header is far shorter: its magic, a version, an activity, a time.
      final start = utf8.decode(opened.readSync(256), allowMalformed: true);
      final end = start.indexOf('\n');
      if (end >= 0) {
        _lines.recover(start.substring(0, end));
      }
    } on FileSystemException {
      return;
    } finally {
      opened.closeSync();
    }
  }

  /// What of a notice is worth telling: the time counts on by itself.
  static (String, String, bool) _keyOf(RecorderNotice notice) =>
      (notice.title, notice.text, notice.moving == null);

  /// The recording the file holds, if it holds one; a file it can't read is
  /// thrown away.
  Recording? _kept() {
    if (!_file.existsSync()) {
      return null;
    }
    final recording = readRecording(_file.readAsStringSync());
    if (recording == null) {
      _file.deleteSync();
    }
    return recording;
  }

  Future<void> _forget() async {
    _unfollow();
    if (_file.existsSync()) {
      _file.deleteSync();
    }
  }

  /// The activity of the workout last recorded, to be chosen again.
  Future<Activity> _lastActivity() async {
    final latest = [
      for (final workout in await _workouts.all()) ?workout.content,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return latest.lastOrNull?.activity ?? Activity.running;
  }

  @override
  Future<void> close() async {
    _unfollow();
    await super.close();
  }
}

/// Where a recording stands.
enum RecordingPhase() {
  /// Looking for one, as the screen opens.
  loading,

  /// None: one may start.
  idle,

  /// One runs.
  recording,

  /// Stopped by the person, to be saved or discarded.
  stopped,

  /// Found cut off as the app opened (D18), to be saved up to its last
  /// sample or discarded.
  cutOff,
}

/// What the recording screen shows.
final class const RecordingState({
  final RecordingPhase phase = RecordingPhase.loading,

  /// The activity to choose first: the one last recorded.
  final Activity lastActivity = Activity.running,

  /// What shows while it records.
  final LiveRecording? live,

  /// The recording stopped or cut off.
  final Recording? recording,

  /// Whether location was refused as a GPS activity was to start.
  final bool locationRefused = false,

  /// Whether saving failed (as on a device without the account's keys).
  final bool saveFailed = false,

  /// Whether nearby devices were refused as a row was to start (D28).
  final bool bluetoothRefused = false,
  final bool activityRefused = false,

  /// Whether a row was to start without a rower chosen.
  final bool rowerMissing = false,

  /// The person's devices on this device, those they chose: the strap and
  /// the rower (D27, D28), the bike's sensors (D49).
  final Map<DeviceKind, KnownDevice> devices = const {},

  /// The workout the recording just ended was saved as, for the screen
  /// to open (D60); null otherwise.
  final String? saved,
}) with Equatable {
  KnownDevice? get strap => devices[DeviceKind.strap];
  KnownDevice? get rower => devices[DeviceKind.rower];
  KnownDevice? get speedSensor => devices[DeviceKind.speedSensor];
  KnownDevice? get powerMeter => devices[DeviceKind.powerMeter];

  RecordingState copyWith({
    LiveRecording? live,
    bool? locationRefused,
    bool? saveFailed,
    bool? bluetoothRefused,
    bool? activityRefused,
    bool? rowerMissing,
  }) => RecordingState(
    phase: phase,
    lastActivity: lastActivity,
    live: live ?? this.live,
    recording: recording,
    locationRefused: locationRefused ?? this.locationRefused,
    saveFailed: saveFailed ?? this.saveFailed,
    bluetoothRefused: bluetoothRefused ?? this.bluetoothRefused,
    activityRefused: activityRefused ?? this.activityRefused,
    rowerMissing: rowerMissing ?? this.rowerMissing,
    devices: devices,
  );

  RecordingState _withDevice(DeviceKind kind, KnownDevice? device) =>
      RecordingState(
        phase: phase,
        lastActivity: lastActivity,
        live: live,
        recording: recording,
        locationRefused: locationRefused,
        saveFailed: saveFailed,
        bluetoothRefused: bluetoothRefused,
        activityRefused: activityRefused,
        rowerMissing: rowerMissing,
        devices: {
          for (final MapEntry(:key, :value) in devices.entries)
            if (key != kind) key: value,
          kind: ?device,
        },
      );

  @override
  List<Object?> get props => [
    phase,
    lastActivity,
    live,
    recording,
    locationRefused,
    saveFailed,
    bluetoothRefused,
    activityRefused,
    rowerMissing,
    devices,
    saved,
  ];
}

/// What happens to a recording.
sealed class const RecordingEvent();

/// The screen opened: it looks for a recording.
final class const RecordingEventOpened() extends RecordingEvent;

/// The person starts recording [activity], pausing by itself where
/// [autoPause] (D16), with their strap unless not [useStrap] (D27), running
/// [plan] where one was chosen (D42), following [route] where one was
/// (D45), playing [music] (D48), announcing each distance passed where
/// [announce] (D49).
final class const RecordingEventStartRequested(
  final Activity activity, {
  final bool autoPause = true,
  final bool useStrap = true,
  final PlanContent? plan,
  final RouteContent? route,
  final MusicChoice music = MusicChoice.off,
  final bool announce = false,
}) extends RecordingEvent;

/// The person chose [device] as their [kind] on this device.
final class const RecordingEventDeviceChosen(
  final DeviceKind kind,
  final KnownDevice device,
) extends RecordingEvent;

/// The person typed their speed sensor's wheel's circumference [mm] (D49);
/// null: GPS measures it again.
final class const RecordingEventWheelSet(final int? mm) extends RecordingEvent;

/// The person forgot their [kind] on this device.
final class const RecordingEventDeviceForgotten(final DeviceKind kind)
    extends RecordingEvent;

final class const RecordingEventPauseRequested() extends RecordingEvent;

final class const RecordingEventResumeRequested() extends RecordingEvent;

final class const RecordingEventStopRequested() extends RecordingEvent;

/// The person tapped Lap: the plan's step ends (D42).
final class const RecordingEventLapRequested() extends RecordingEvent;

/// The recording stopped or cut off is saved as a workout.
final class const RecordingEventSaveRequested() extends RecordingEvent;

/// The recording stopped or cut off is thrown away.
final class const RecordingEventDiscardRequested() extends RecordingEvent;

/// The recorder wrote a line; the bloc's own, as it follows the recorder.
final class const RecordingEventLineWritten(final String line)
    extends RecordingEvent;

/// A second passed; the bloc's own, as it records.
final class const RecordingEventTicked() extends RecordingEvent;
