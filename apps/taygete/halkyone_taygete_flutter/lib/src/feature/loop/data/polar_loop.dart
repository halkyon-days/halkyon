import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_workouts.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:path/path.dart' as p;

/// How long a band chosen has to connect and be ready for its setup.
const _readyWithin = Duration(seconds: 60);

/// How long after a read of the band's days a connection reads them again
/// (ADR 0030, D37).
const _readEvery = Duration(minutes: 30);

/// How far back the first read of a band goes.
const _firstReadDays = 28;

/// How long a session taken in is remembered after its day was kept, when
/// the band has deleted it long since (D39).
const _takenKept = Duration(days: 7);

/// How long the band has to come back after its firmware was written: it
/// restarts, and may take a few minutes (D40).
const _backWithin = Duration(minutes: 5);

/// Where the person's Loop stands.
final class const LoopStatus({
  /// The band remembered; null without one.
  final KnownLoop? loop,
  final bool connected = false,

  /// Whether the profile changed since the band was set up with it, and can
  /// be sent (D35).
  final bool profileChanged = false,

  /// Whether the instance relays firmware (D40).
  final bool relayOffered = false,

  /// How far an update of its firmware is (a [LoopFirmwareStage]'s), or
  /// `reading` before it; null while none runs.
  final String? firmwareStage,

  /// The band's own detection of training as it said last (ADR 0037, D2);
  /// null until a connection read it.
  final LoopTrainingDetection? detection,
}) with Equatable {
  LoopStatus copyWith({
    KnownLoop? loop,
    bool? connected,
    bool? profileChanged,
    bool? relayOffered,
    String? Function()? firmwareStage,
    LoopTrainingDetection? Function()? detection,
  }) => LoopStatus(
    loop: loop ?? this.loop,
    connected: connected ?? this.connected,
    profileChanged: profileChanged ?? this.profileChanged,
    relayOffered: relayOffered ?? this.relayOffered,
    firmwareStage: firmwareStage == null ? this.firmwareStage : firmwareStage(),
    detection: detection == null ? this.detection : detection(),
  );

  @override
  List<Object?> get props => [
    loop,
    connected,
    profileChanged,
    relayOffered,
    firmwareStage,
    detection,
  ];
}

/// The person's Polar Loop on this phone (ADR 0030, D34, D35): set up with
/// their profile and remembered in their folder; connected while the app is
/// open and the band in reach, each connection setting its clock; a change
/// of the profile offered to the band, sent only when the person says, as
/// the SDK's first-time use gives the band a new user identifier each time.
/// Its days and nights (D37) are read as it is ready, every half hour at
/// most, and kept sealed in the person's database; what the background job
/// read meanwhile into [backgroundLines] is kept as the app opens. Once
/// kept, a day before today is deleted on the band by the next read (D38).
/// Its firmware (D10, D40) is asked for on the day's first connection and
/// when the person asks, from Polar or through the instance as they chose,
/// and updated only when they say.
class PolarLoop(
  /// Polar's SDK.
  final LoopPlatform platform,
  final LoopStore _store,
  final ProfileRepository _profile, {
  required final DayRepository days,

  /// Where the band's training sessions go (D39).
  required final WorkoutRepository workouts,

  /// `loop_days.txt` in the person's folder, where the background job
  /// writes what it reads.
  required final File backgroundLines,

  /// The instance's firmware relay; null where there is none to ask.
  final FirmwareRelayGateway? relay,

  /// Today, for the age the defaults take and the dates read.
  final DateTime Function() today = DateTime.now,
  final DateTime Function() now = DateTime.now,
}) {
  late LoopStatus _status = LoopStatus(loop: _store.read());
  final _changes = StreamController<LoopStatus>.broadcast();
  final _ready = <String>{};
  final _waiting = <String, Completer<void>>{};
  StreamSubscription<LoopEvent>? _events;
  StreamSubscription<void>? _profileChanges;
  LoopFigures? _current;
  late final _comparing = CoalescingRunner(
    _compare,
    onError: (error, stackTrace) => _failed('compared', error, stackTrace),
  );
  late final _reading = CoalescingRunner(
    _read,
    onError: (error, stackTrace) => _failed('read', error, stackTrace),
  );

  /// Whether the next read goes to the band however recent the last.
  var _readAsked = false;
  late final _checking = CoalescingRunner(
    _checkDaily,
    onError: (error, stackTrace) =>
        _failed('checked for firmware', error, stackTrace),
  );

  /// Whether its firmware is being updated, during which nothing else asks
  /// the band; and whether it is being written, the stages it tells
  /// shown only then, as one coming late would hide the restart's.
  var _updating = false;
  var _writing = false;
  late final _clocking = CoalescingRunner(
    _setClock,
    onError: (error, stackTrace) =>
        _failed('given its clock', error, stackTrace),
  );

  /// Where the band stands now.
  LoopStatus get status => _status;

  /// Fires with the status whenever it changes.
  Stream<LoopStatus> get changes => _changes.stream;

  /// Connects to the band remembered, and follows the profile.
  void start() {
    _events = platform.events.listen(_on);
    _profileChanges = _profile.changes.listen(
      (_) => unawaited(_comparing.run()),
    );
    unawaited(_comparing.run());
    // What the background job read while the app was closed.
    unawaited(_reading.run());
    unawaited(_askRelay());
    final known = _status.loop;
    if (known != null) {
      unawaited(_schedule());
      unawaited(_connect(known.id));
    }
  }

  /// Completes once nothing is being compared, sent or read.
  Future<void> get idle async {
    await _comparing.idle;
    await _clocking.idle;
    await _reading.idle;
    await _checking.idle;
  }

  /// Reads the band's days now, where it is ready, however recent the last
  /// read; completes once they are kept, or the read failed.
  Future<void> readDays() {
    _readAsked = true;
    return _reading.run();
  }

  /// Sets up [device] with [figures] and remembers it in place of any
  /// before; throws [LoopFailed] where it didn't connect or refused.
  Future<void> setUp(FoundDevice device, LoopFigures figures) async {
    final before = _status.loop;
    if (before != null && before.id != device.address) {
      await platform.disconnect(before.id);
    }
    final id = device.address;
    try {
      await platform.connect(id);
      await _readyOf(id);
      await platform.setUp(id, figures);
    } on Object {
      if (before?.id != id) {
        await platform.disconnect(id);
      }
      rethrow;
    }
    final same = before?.id == id;
    _update(
      LoopStatus(
        loop: KnownLoop(
          id: id,
          name: device.name,
          figures: figures,
          // What the band told before its setup, and what of its days is
          // kept, stays.
          battery: same ? before?.battery : null,
          firmware: same ? before?.firmware : null,
          keptUntil: same ? before?.keptUntil : null,
          lastRead: same ? before?.lastRead : null,
          takenSessions: same ? before!.takenSessions : const {},
          firmwareChecked: same ? before?.firmwareChecked : null,
          firmwareOffered: same ? before?.firmwareOffered : null,
          // The person's choice, whichever band.
          firmwareVia: before?.firmwareVia ?? FirmwareVia.polar,
        ),
        connected: true,
        relayOffered: _status.relayOffered,
      ),
    );
    await _comparing.run();
    await _schedule();
    // A band just set up is asked for its firmware and its detection of
    // training as a connection is.
    unawaited(_checking.run());
    unawaited(_readDetection(id));
  }

  /// Sends the profile as it is now to the band (D35); throws [LoopFailed]
  /// where it isn't connected or refused.
  Future<void> sendProfile() async {
    final known = _status.loop;
    await _comparing.run();
    final figures = _current;
    if (known == null || figures == null) {
      return;
    }
    if (!_ready.contains(known.id)) {
      throw const LoopFailed('not connected');
    }
    await platform.setUp(known.id, figures);
    _update(_status.copyWith(loop: known.copyWith(figures: figures)));
    await _comparing.run();
  }

  /// Switches the band's own detection of training [on] or off, keeping
  /// sessions of [minimumSeconds] or longer (ADR 0037, D2); throws
  /// [LoopFailed] where it isn't ready or refused.
  Future<void> setTrainingDetection({
    required bool on,
    required int minimumSeconds,
  }) async {
    final known = _status.loop;
    if (known == null) {
      return;
    }
    if (!_ready.contains(known.id) || _updating) {
      throw const LoopFailed('not connected');
    }
    await platform.setTrainingDetection(
      known.id,
      on: on,
      minimumSeconds: minimumSeconds,
    );
    await _readDetection(known.id);
  }

  /// Reads the band's detection of training into the status; left as it was
  /// where the band doesn't say.
  Future<void> _readDetection(String id) async {
    try {
      final detection = await platform.trainingDetection(id);
      if (_status.loop?.id == id) {
        _update(_status.copyWith(detection: () => detection));
      }
    } on LoopFailed catch (error, st) {
      _failed('asked for its training detection', error, st);
    }
  }

  /// Where the band's firmware comes from from now on (D10).
  void setFirmwareVia(FirmwareVia via) {
    if (_status.loop case final known?) {
      _update(_with(known.copyWith(firmwareVia: via)));
    }
  }

  /// Asks for an update of the band's firmware now, the way the person
  /// chose (D40); the version offered, null where there is none. Throws
  /// [LoopFailed] where the band isn't ready or the asking failed.
  Future<String?> checkFirmware() async {
    final known = _status.loop;
    if (known == null) {
      return null;
    }
    if (!_ready.contains(known.id) || _updating) {
      throw const LoopFailed('not connected');
    }
    return await _check(known);
  }

  /// Updates the band's firmware to the version offered (D40): reads and
  /// keeps what is on it first, as the update erases it, then writes the
  /// firmware, fetched from Polar or relayed by the instance, and sets the
  /// band up again with the figures it had and its clock. Throws
  /// [LoopFailed] where it isn't ready, the read or the update failed, or
  /// it didn't come back; a failed read leaves the band untouched.
  Future<void> updateFirmware() async {
    final known = _status.loop;
    final version = known?.firmwareOffered;
    if (known == null || version == null) {
      return;
    }
    if (!_ready.contains(known.id) || _updating) {
      throw const LoopFailed('not connected');
    }
    final id = known.id;
    _updating = true;
    _update(_status.copyWith(firmwareStage: () => 'reading'));
    final file = File(p.join(backgroundLines.parent.path, 'loop_firmware.zip'));
    try {
      await _reading.idle;
      await _readBand(known);
      if (known.firmwareVia == FirmwareVia.instance) {
        final relay = _relay();
        final info = await platform.firmwareInfo(id);
        final offered = await _relayed(() => relay.check(info));
        if (offered == null) {
          _update(_with(_status.loop!.copyWith(firmwareOffered: () => null)));
          throw const LoopFailed('no update');
        }
        // Only the version the person agreed to is written: another one
        // offered since is offered to them instead.
        if (offered != version) {
          _update(
            _with(_status.loop!.copyWith(firmwareOffered: () => offered)),
          );
          throw const LoopFailed('another update');
        }
        final bytes = await _relayed(
          () =>
              relay.download(hardwareCode: info.hardwareCode, version: offered),
        );
        await file.writeAsBytes(bytes, flush: true);
        _writing = true;
        await platform.updateFirmware(id, file: file.path);
      } else {
        _writing = true;
        await platform.updateFirmware(id);
      }
      _writing = false;
      // It restarts: what it is set up with comes once it is back.
      _ready.remove(id);
      _update(_status.copyWith(firmwareStage: () => 'restarting'));
      await platform.connect(id);
      await _readyOf(id, within: _backWithin);
      final figures = known.figures ?? _current;
      if (figures != null) {
        await platform.setUp(id, figures);
      }
      await platform.setClock(id);
      _update(
        _with(
          _status.loop!.copyWith(
            figures: figures,
            firmware: version,
            firmwareOffered: () => null,
          ),
        ),
      );
      await _comparing.run();
    } finally {
      _updating = false;
      _writing = false;
      if (file.existsSync()) {
        file.deleteSync();
      }
      _update(_status.copyWith(firmwareStage: () => null));
    }
  }

  /// Resets the band and forgets it, the only way it pairs elsewhere (D34);
  /// throws [LoopFailed] where it isn't in reach, and keeps it then.
  Future<void> letGo() async {
    final known = _status.loop;
    if (known == null) {
      return;
    }
    await platform.reset(known.id);
    await platform.disconnect(known.id);
    try {
      await platform.background(null);
    } on LoopFailed catch (error, st) {
      _failed('left alone in the background', error, st);
    }
    _ready.remove(known.id);
    _store.forget();
    _status = LoopStatus(relayOffered: _status.relayOffered);
    _changes.add(_status);
  }

  /// Lets go of the connection; the band stays remembered.
  Future<void> dispose() async {
    await _events?.cancel();
    await _profileChanges?.cancel();
    await idle;
    final known = _status.loop;
    if (known != null) {
      await platform.disconnect(known.id);
    }
    for (final waiting in _waiting.values) {
      waiting.completeError(const LoopFailed('closed'));
    }
    await _changes.close();
  }

  Future<void> _connect(String id) async {
    try {
      await platform.connect(id);
    } on LoopFailed catch (error, st) {
      _failed('connected', error, st);
    }
  }

  Future<void> _readyOf(String id, {Duration within = _readyWithin}) {
    if (_ready.contains(id)) {
      return Future.value();
    }
    return _waiting
        .putIfAbsent(id, Completer.new)
        .future
        .timeout(
          within,
          onTimeout: () => throw const LoopFailed('not ready'),
        )
        .whenComplete(() => _waiting.remove(id));
  }

  void _on(LoopEvent event) {
    final id = event.id;
    if (event case LoopReady()) {
      _ready.add(id);
      _waiting.remove(id)?.complete();
    } else if (event case LoopDisconnected()) {
      _ready.remove(id);
    }
    final known = _status.loop;
    if (known == null || known.id != id) {
      return;
    }
    switch (event) {
      case LoopConnecting():
        break;
      case LoopConnected(:final name):
        _update(
          _status.copyWith(
            loop: known.copyWith(name: name, lastSeen: () => null),
            connected: true,
          ),
        );
      case LoopReady():
        // Each connection sets the band's clock (D34), reads its days where
        // the last read is long enough ago (D37), and asks for its firmware
        // on the day's first (D40); an update does all this itself.
        if (!_updating) {
          unawaited(_clocking.run());
          unawaited(_reading.run());
          unawaited(_checking.run());
          unawaited(_readDetection(id));
        }
      case LoopDisconnected():
        _update(
          _status.copyWith(
            loop: known.copyWith(lastSeen: () => DateTime.now().toUtc()),
            connected: false,
          ),
        );
      case LoopBattery(:final level):
        _update(_with(known.copyWith(battery: level)));
      case LoopCharging(:final charging):
        _update(_with(known.copyWith(charging: charging)));
      case LoopFirmware(:final version):
        _update(_with(known.copyWith(firmware: version)));
      case LoopFirmwareStage(:final stage):
        if (_writing) {
          _update(_status.copyWith(firmwareStage: () => stage));
        }
    }
  }

  /// Asks the instance whether it relays firmware.
  Future<void> _askRelay() async {
    final relay = this.relay;
    if (relay == null) {
      return;
    }
    try {
      final offered = await relay.offered();
      _update(_status.copyWith(relayOffered: offered));
    } on Object catch (error, st) {
      _failed('asked about the relay', error, st);
    }
  }

  /// Asks for the band's firmware where it wasn't asked for on the band's
  /// date yet.
  Future<void> _checkDaily() async {
    final known = _status.loop;
    if (known == null || !_ready.contains(known.id) || _updating) {
      return;
    }
    if (known.firmwareChecked case final checked?
        when dayKey(checked) == dayKey(today())) {
      return;
    }
    await _check(known);
  }

  /// Asks for an update for [known] the way the person chose, and
  /// remembers the answer; never Polar directly where the instance was
  /// chosen.
  Future<String?> _check(KnownLoop known) async {
    final String? offered;
    if (known.firmwareVia == FirmwareVia.instance) {
      final relay = _relay();
      final info = await platform.firmwareInfo(known.id);
      offered = await _relayed(() => relay.check(info));
    } else {
      offered = await platform.checkFirmware(known.id);
    }
    final date = today();
    if (_status.loop case final now? when now.id == known.id) {
      _update(
        _with(
          now.copyWith(
            firmwareChecked: DateTime.utc(date.year, date.month, date.day),
            firmwareOffered: () => offered,
          ),
        ),
      );
    }
    return offered;
  }

  FirmwareRelayGateway _relay() =>
      relay ?? (throw const LoopFailed('no relay'));

  /// [ask]'s answer from the instance; its failure (refused, offline) as a
  /// [LoopFailed].
  Future<T> _relayed<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on LoopFailed {
      rethrow;
    } on Object catch (error) {
      throw LoopFailed('relay: ${error.runtimeType}');
    }
  }

  /// Sets the clock of the band remembered, where it is ready.
  Future<void> _setClock() async {
    final known = _status.loop;
    if (known != null && _ready.contains(known.id)) {
      await platform.setClock(known.id);
    }
  }

  /// Keeps what the background job read, then reads the band where it is
  /// ready and the last read long enough ago, or a read was asked for.
  Future<void> _read() async {
    await _takeBackground();
    final asked = _readAsked;
    _readAsked = false;
    final known = _status.loop;
    if (known == null || !_ready.contains(known.id)) {
      return;
    }
    final last = known.lastRead;
    if (_updating ||
        !asked && last != null && now().difference(last) < _readEvery) {
      return;
    }
    await _readBand(known);
  }

  /// Reads [known]'s days and keeps them; throws where the read failed.
  Future<void> _readBand(KnownLoop known) async {
    final lines = LoopLines();
    (await platform.readDays(
      known.id,
      from: _from(known),
      keptUntil: known.keptUntil,
    )).forEach(lines.add);
    await days.take(lines);
    final taken = await _takeSessions(lines);
    await _kept(lines, taken: taken, readAt: now().toUtc());
  }

  /// Keeps what the background job wrote: the file moved aside first, so
  /// that what it writes meanwhile waits for the next time, and deleted
  /// only once kept.
  Future<void> _takeBackground() async {
    final folder = backgroundLines.parent;
    if (backgroundLines.existsSync()) {
      backgroundLines.renameSync(
        p.join(folder.path, 'loop_days.${now().microsecondsSinceEpoch}.taking'),
      );
    }
    if (!folder.existsSync()) {
      return;
    }
    final taking = folder.listSync().whereType<File>().where((file) {
      final name = p.basename(file.path);
      return name.startsWith('loop_days.') && name.endsWith('.taking');
    }).toList()..sort((a, b) => a.path.compareTo(b.path));
    if (taking.isEmpty) {
      return;
    }
    final lines = LoopLines();
    for (final file in taking) {
      lines.addText(file.readAsStringSync());
    }
    await days.take(lines);
    final taken = await _takeSessions(lines);
    for (final file in taking) {
      file.deleteSync();
    }
    await _kept(lines, taken: taken);
  }

  /// Keeps the band's sessions [lines] brought as workouts (D39); the IDs
  /// to remember as taken.
  Future<Set<String>> _takeSessions(LoopLines lines) => takeLoopSessions(
    workouts,
    lines.sessions.values,
    taken: {...?_status.loop?.takenSessions.keys},
  );

  /// Remembers that the days [lines] saw whole are kept, so that the band
  /// may delete them (D38), and the sessions [taken] (D39); tells the
  /// background job.
  Future<void> _kept(
    LoopLines lines, {
    Set<String> taken = const {},
    DateTime? readAt,
  }) async {
    final known = _status.loop;
    if (known == null) {
      return;
    }
    final before = known.keptUntil;
    final complete = lines.completeUntil;
    final keptUntil =
        before != null && complete != null && before.isAfter(complete)
        ? before
        : complete ?? before;
    final forgetBefore = keptUntil?.subtract(_takenKept);
    final takenSessions = {
      for (final MapEntry(:key, :value) in known.takenSessions.entries)
        if (forgetBefore == null || !value.isBefore(forgetBefore)) key: value,
      for (final id in taken)
        if (lines.sessions[id] case final session?) id: session.date,
    };
    _update(
      _with(
        known.copyWith(
          keptUntil: keptUntil,
          lastRead: readAt,
          takenSessions: takenSessions,
        ),
      ),
    );
    await _schedule();
  }

  /// The first day a read of [known] asks for: the day after those kept,
  /// or four weeks back.
  DateTime _from(KnownLoop known) {
    if (known.keptUntil case final kept?) {
      return kept.add(const Duration(days: 1));
    }
    final date = today();
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).subtract(const Duration(days: _firstReadDays));
  }

  /// Has the background job read the band remembered from where the app
  /// stands now.
  Future<void> _schedule() async {
    final known = _status.loop;
    if (known == null) {
      return;
    }
    try {
      await platform.background(
        LoopBackground(
          folder: backgroundLines.parent.path,
          id: known.id,
          from: _from(known),
          keptUntil: known.keptUntil,
        ),
      );
    } on LoopFailed catch (error, st) {
      _failed('read in the background', error, st);
    }
  }

  LoopStatus _with(KnownLoop loop) => _status.copyWith(loop: loop);

  /// Works out the figures the profile gives now, and whether they differ
  /// from the band's.
  Future<void> _compare() async {
    final profile = await _profile.read();
    _current = profile == null ? null : loopFiguresOf(profile, today());
    final sent = _status.loop?.figures;
    final current = _current;
    _update(
      _status.copyWith(
        profileChanged: sent != null && current != null && current != sent,
      ),
    );
  }

  void _update(LoopStatus status) {
    if (status == _status) {
      return;
    }
    final loop = status.loop;
    if (loop != null && loop != _status.loop) {
      _store.save(loop);
    }
    _status = status;
    if (!_changes.isClosed) {
      _changes.add(status);
    }
  }

  void _failed(String what, Object error, StackTrace stackTrace) => log(
    'The Loop not $what: $error',
    name: 'Loop',
    error: error,
    stackTrace: stackTrace,
  );
}
