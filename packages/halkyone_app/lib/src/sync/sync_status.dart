import 'package:equatable/equatable.dart';
import 'package:halkyone_app/src/sync/network/mobile_data_gate.dart';

/// A failed sync: when, and whether because this app and the server don't
/// match.
typedef SyncFailure = ({DateTime at, bool appMismatch});

/// Where sync stands on this device since the app started. Only the most
/// recent outcome counts: one sync that goes through clears a failure.
final class const SyncStatus({
  /// Whether a sync is running now.
  final bool syncing = false,

  /// When a sync last went through since the app started, or null.
  final DateTime? lastSyncedAt,

  /// How the most recent sync failed, or null if it went through (or none
  /// has run yet).
  final SyncFailure? failure,

  /// How many changes made on this device haven't reached the server yet,
  /// as it counts them: the saves since the last sync that went through.
  final int pending = 0,

  /// Whether a sync ever went through on this device for this person, this
  /// run or before: until one has, their library may be on its way.
  final bool syncedHere = false,

  /// Whether sync is held back on mobile data, the device asking (ADR
  /// 0042): nothing goes until the person answers or Wi-Fi comes.
  final bool heldBack = false,

  /// Whether the banner asks: held back, and not put off by *Not now*
  /// since the last change waiting.
  final bool asking = false,

  /// Whether files wait for an unmetered network while rows sync.
  final bool filesHeld = false,

  /// What the device syncs on mobile data unasked; null where it is never on
  /// mobile data (a desktop), so Settings offers nothing.
  final MobileData? mobileData,

  /// Whether the browser keeps what is stored (Halkyon's ADR 0046, D5):
  /// where false, it may clear the rows, those not synced yet with them;
  /// null on a device, or until the browser answered.
  final bool? storageKept,
}) with Equatable {
  /// Whether sync needs the person's attention: its last outcome was a
  /// failure. A sync running meanwhile doesn't hide it.
  bool get hasTrouble => failure != null;

  /// Whether the last sync failed because this app and the server don't
  /// match: one of them needs an update.
  bool get appMismatch => failure?.appMismatch ?? false;

  @override
  List<Object?> get props => [
    syncing,
    lastSyncedAt,
    failure,
    pending,
    syncedHere,
    heldBack,
    asking,
    filesHeld,
    mobileData,
    storageKept,
  ];
}
