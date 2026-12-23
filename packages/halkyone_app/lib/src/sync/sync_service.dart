import 'dart:async';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/src/sync/app_compatibility.dart';
import 'package:halkyone_app/src/sync/network/mobile_data_gate.dart';
import 'package:halkyone_app/src/sync/pending_changes_store.dart';
import 'package:halkyone_app/src/sync/storage_keeping.dart';
import 'package:halkyone_app/src/sync/sync_status.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// Syncs once and calls `onMerge` whenever changes from other devices arrive.
typedef SyncOnce = Future<void> Function({required VoidCallback onMerge});

/// Opens the server's stream of changes elsewhere (Halkyon's ADR 0054,
/// D12): `true` as it connects, then `false` for each change made on
/// another device in a space the person syncs.
typedef ChangeFeed = Stream<bool> Function();

/// The longest wait before a lost [ChangeFeed] is opened again.
const _longestReconnectWait = Duration(minutes: 5);

/// Keeps one person's local database in sync, on triggers: once at start,
/// shortly after local changes, when the app resumes, every few minutes,
/// and shortly after the server told of a change elsewhere, over [changes]
/// or a push ([changedElsewhere]; Halkyon's ADR 0054).
///
/// Continuous sync (the engine's live mode) comes once it has been hardened.
/// A failed sync, for example without a connection, is logged and retried on
/// the next trigger; [status] tells how the last one went.
///
/// It counts the changes made here that haven't reached the server: every
/// save asks for a sync ([requestSync]), and a sync that goes through takes
/// those made before it started. The engine itself can't say, as the server
/// only tells it what it has at the start of each sync. [pendingChanges]
/// keeps the count while the app is closed.
///
/// On mobile data it syncs as the device's [mobileData] gate allows (ADR
/// 0042): held back, nothing runs, and the status asks until the person
/// answers ([answer], [syncNow]) or puts it off ([notNow]); Wi-Fi, or an
/// answer, syncs at once.
///
/// In a browser its status says whether the browser keeps what is stored
/// ([storage], Halkyon's ADR 0046, D5), which [askToKeepStorage] asks again.
class SyncService(
  final SyncOnce _syncOnce, {

  /// How long after a local change the sync waits for further changes.
  final Duration debounce = const Duration(seconds: 2),

  /// How often it syncs while nothing else triggers it.
  final Duration interval = const Duration(minutes: 5),

  /// Where the count of changes not on the server yet is kept; only in
  /// memory when null.
  final PendingChangesStore? pendingChanges,

  /// Whether a sync went through on this device before, as [pendingChanges]
  /// kept it: read as the person's data opens, so the first status has it.
  final bool syncedBefore = false,

  /// What the device's network allows: the device's, shared by every
  /// person's sync; everything goes where null.
  final MobileDataGate? mobileData,

  /// Whether the browser keeps what is stored; null on a device, which
  /// keeps it.
  final StorageKeeping? storage,

  /// The server's stream of changes elsewhere, open while this runs and
  /// opened again as it is lost: 5 seconds later, twice as long each time
  /// up to 5 minutes, at once as the app comes back; none where null.
  final ChangeFeed? changes,
}) implements SyncRequests {
  final _merges = StreamController<void>.broadcast();
  final _synced = StreamController<void>.broadcast();
  final _statusChanges = StreamController<SyncStatus>.broadcast();
  Timer? _debounceTimer;
  Timer? _periodic;
  AppLifecycleListener? _lifecycle;
  bool _stopping = false;

  // The connection of [changes], or the wait before it is opened again.
  StreamSubscription<bool>? _listening;
  Timer? _reconnect;
  var _connected = false;
  var _lost = 0;

  // What the status is made of, with the gate's.
  var _syncing = false;
  DateTime? _lastSyncedAt;
  SyncFailure? _failure;
  late var _syncedHere = syncedBefore;

  /// The changes waiting when *Not now* was chosen; the banner asks again
  /// once more wait. Null while it wasn't, or the network changed since.
  int? _notNowAt;

  /// What the gate allowed when last seen, to sync as soon as it allows
  /// more: from [start] on.
  var _allowed = SyncAllowance.everything;

  /// The status last published; made anew until one is.
  SyncStatus? _published;

  /// One sync at a time; a trigger during a sync runs one more afterwards.
  late final _syncs = CoalescingRunner(
    _syncTriggered,
    onError: (error, st) => log(
      'Syncing stopped',
      name: 'SyncService',
      error: error,
      stackTrace: st,
    ),
  );

  /// The changes made here not on the server yet.
  var _pending = 0;

  /// Reading the count kept from before: begun at [start] or by the first
  /// sync, whichever comes first, and done before that sync, which takes
  /// those changes too.
  late final Future<void> _restoring = _restore();

  /// Keeps the count, one write at a time and the latest last: a burst of
  /// saves writes it twice, not once each.
  late final _writes = CoalescingRunner(
    () async {
      // Once stopping, the person's folder may be about to go.
      if (pendingChanges case final store? when !_stopping) {
        await store.write((pending: _pending, synced: _syncedHere));
      }
    },
    onError: (error, _) =>
        log('Keeping the pending changes failed', name: 'Sync', error: error),
  );

  /// Fires whenever a sync brought changes from other devices.
  @override
  Stream<void> get merges => _merges.stream;

  /// Tells [merges] that content reads otherwise now, though no sync
  /// brought it: a shared space's key opened only now, so its rows synced
  /// before read blank until then.
  void contentOpened() {
    if (!_merges.isClosed) {
      _merges.add(null);
    }
  }

  /// Fires after every sync that went through: this device's changes are on
  /// the server now, and there is a connection.
  Stream<void> get synced => _synced.stream;

  /// Where sync stands on this device since the app started.
  SyncStatus get status => _published ?? _make();

  /// Every change of [status].
  Stream<SyncStatus> get statusChanges => _statusChanges.stream;

  /// Whether files may go up and come down now: not on mobile data unless
  /// the setting or the person's answer says so (ADR 0042).
  bool get filesAllowed => mobileData?.filesAllowed ?? true;

  SyncAllowance get _allowance =>
      mobileData?.allowance ?? SyncAllowance.everything;

  /// Completes once no sync is under way or asked for: a headless run
  /// waits for the start's sync (Halkyon's ADR 0054, D4), then reads
  /// [status].
  Future<void> get idle => _syncs.idle;

  /// Syncs now, then on the triggers.
  void start() {
    unawaited(_restoring);
    _allowed = _allowance;
    mobileData?.addListener(_gateChanged);
    storage?.addListener(_publish);
    _periodic = Timer.periodic(interval, (_) => _run());
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_resumed()));
    _connect();
    _run();
  }

  /// Opens [changes]: a change told syncs once changes settle, as does
  /// connecting again, which catches up on those missed meanwhile.
  void _connect() {
    final feed = changes;
    if (feed == null || _stopping) {
      return;
    }
    _reconnect?.cancel();
    _reconnect = null;
    final again = _connected;
    _connected = true;
    _listening = feed().listen(
      (opened) {
        _lost = 0;
        if (!opened || again) {
          changedElsewhere();
        }
      },
      onError: (Object error) => _connectionLost(),
      onDone: _connectionLost,
      cancelOnError: true,
    );
  }

  void _connectionLost() {
    _listening = null;
    if (_stopping) {
      return;
    }
    final wait = const Duration(seconds: 5) * (1 << _lost.clamp(0, 10));
    _lost++;
    _reconnect = Timer(
      wait < _longestReconnectWait ? wait : _longestReconnectWait,
      _connect,
    );
  }

  /// Back in the app: the network asked again first, as a move made while
  /// away may not have been reported (ADR 0042), then a sync; a lost
  /// [changes] opened again at once.
  Future<void> _resumed() async {
    if (_reconnect != null) {
      _connect();
    }
    final before = _allowed;
    await mobileData?.refresh();
    if (_allowed.index <= before.index) {
      // A gate opening wider has synced already (_gateChanged).
      _run();
    }
  }

  /// Syncs shortly, once local changes have settled; a change was saved.
  @override
  void requestSync() {
    _setPending(_pending + 1);
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, _run);
  }

  /// Syncs shortly, once changes settle: another device changed something
  /// in a space the person syncs, as the server told over [changes] or a
  /// push to the open app (Halkyon's ADR 0054, D5).
  void changedElsewhere() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, _run);
  }

  /// Syncs now, without waiting for local changes to settle: the person
  /// asked, which on mobile data held back is *Sync now* (ADR 0042, D3).
  void syncNow() {
    _debounceTimer?.cancel();
    if (_allowance == SyncAllowance.nothing && mobileData != null) {
      answer(SyncAllowance.everything);
    } else {
      _run();
    }
  }

  /// The person answered the banner on mobile data: *Sync now*
  /// ([SyncAllowance.everything]) or *Without files* ([SyncAllowance.rows]),
  /// for this connection.
  void answer(SyncAllowance allowance) {
    _notNowAt = null;
    mobileData?.answer(allowance);
  }

  /// The person put the banner off until more changes wait.
  void notNow() {
    _notNowAt = _pending;
    _publish();
  }

  /// Chooses what the device syncs on mobile data unasked.
  Future<void> chooseMobileData(MobileData choice) async {
    await mobileData?.choose(choice);
  }

  /// Asks the browser again to keep what is stored (D5); the status says
  /// its answer.
  Future<void> askToKeepStorage() async {
    await storage?.ask();
    _publish();
  }

  /// Stops syncing. A sync in progress finishes first, so the database can be
  /// closed once this completes.
  Future<void> dispose() async {
    _stopping = true;
    _debounceTimer?.cancel();
    _periodic?.cancel();
    _reconnect?.cancel();
    unawaited(_listening?.cancel());
    _lifecycle?.dispose();
    mobileData?.removeListener(_gateChanged);
    storage?.removeListener(_publish);
    await _syncs.idle;
    await _merges.close();
    await _synced.close();
    await _statusChanges.close();
  }

  void _gateChanged() {
    final allowed = _allowance;
    if (allowed != _allowed) {
      // Another connection, or an answer: Not now no longer stands.
      _notNowAt = null;
    }
    final more = allowed.index > _allowed.index;
    _allowed = allowed;
    _publish();
    if (more) {
      _run();
    }
  }

  void _run() {
    if (!_stopping) {
      unawaited(_syncs.run());
    }
  }

  Future<void> _syncTriggered() async {
    await _restoring;
    await mobileData?.ready;
    if (_stopping) {
      return;
    }
    if (_allowance == SyncAllowance.nothing) {
      // Held back: the status says so and asks.
      _publish();
      return;
    }
    _syncing = true;
    _publish();
    // Those saved before the sync starts go with it; those saved while it
    // runs, perhaps too late for it, wait for the next.
    final sending = _pending;
    try {
      await _syncOnce(onMerge: () => _merges.add(null));
      _pending -= sending;
      _lastSyncedAt = clock.now();
      _failure = null;
      _syncedHere = true;
      _syncing = false;
      _publish();
      _persistPending();
      _synced.add(null);
    } on Object catch (error, st) {
      log('Sync failed', name: 'SyncService', error: error, stackTrace: st);
      _failure = (
        at: clock.now(),
        appMismatch: error is AppServerMismatchException,
      );
      _syncing = false;
      _publish();
    }
  }

  SyncStatus _make() {
    final gate = mobileData;
    final heldBack = !_syncing && _allowance == SyncAllowance.nothing;
    return SyncStatus(
      syncing: _syncing,
      lastSyncedAt: _lastSyncedAt,
      failure: _failure,
      pending: _pending,
      syncedHere: _syncedHere,
      heldBack: heldBack,
      asking: heldBack && (_notNowAt == null || _pending > _notNowAt!),
      filesHeld: _allowance == SyncAllowance.rows,
      mobileData: gate != null && gate.offered ? gate.mobileData : null,
      storageKept: storage?.kept,
    );
  }

  void _publish() {
    final status = _make();
    if (status == _published) {
      return;
    }
    _published = status;
    if (!_statusChanges.isClosed) {
      _statusChanges.add(status);
    }
  }

  Future<void> _restore() async {
    final kept = (await pendingChanges?.read())?.pending ?? 0;
    if (kept > 0) {
      _setPending(_pending + kept);
    }
  }

  void _setPending(int pending) {
    _pending = pending;
    _publish();
    _persistPending();
  }

  void _persistPending() {
    if (pendingChanges != null && !_stopping) {
      unawaited(_writes.run());
    }
  }
}
