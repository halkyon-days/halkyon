import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/sync/network/mobile_data_gate.dart';
import 'package:halkyone_app/src/sync/sync_service.dart';
import 'package:halkyone_app/src/sync/sync_status.dart';

/// Where sync stands on this device, for the trouble dot, the Settings card,
/// the banner on Home and the one on mobile data; and syncing now, or as
/// the person answered on mobile data, when they ask.
///
/// It follows the sync from the moment it is made: an app that made it
/// without being told to follow showed its first status for good (Taygete's,
/// Myrmex's and Enhydra's banner on mobile data, 1 Dec 2026).
class SyncStatusBloc(final SyncService _sync)
    extends Bloc<SyncStatusEvent, SyncStatus> {
  this : super(_sync.status) {
    on<SyncStatusEventFollowed>(
      (event, emit) => emit.forEach(
        _sync.statusChanges,
        onData: (status) => status,
      ),
    );
    on<SyncStatusEventSyncRequested>((event, emit) => _sync.syncNow());
    on<SyncStatusEventAnswered>(
      (event, emit) => _sync.answer(event.allowance),
    );
    on<SyncStatusEventNotNow>((event, emit) => _sync.notNow());
    on<SyncStatusEventMobileDataChosen>(
      (event, emit) => _sync.chooseMobileData(event.choice),
    );
    on<SyncStatusEventKeepStorageAsked>(
      (event, emit) => _sync.askToKeepStorage(),
    );
    add(const SyncStatusEventFollowed());
  }
}

/// What happens to the sync status.
sealed class const SyncStatusEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The bloc was made: follow the sync. The bloc adds it itself.
final class const SyncStatusEventFollowed() extends SyncStatusEvent;

/// The person asked to sync now.
final class const SyncStatusEventSyncRequested() extends SyncStatusEvent;

/// The person answered the banner on mobile data (ADR 0042, D3).
final class const SyncStatusEventAnswered(final SyncAllowance allowance)
    extends SyncStatusEvent {
  @override
  List<Object?> get props => [allowance];
}

/// The person put the banner on mobile data off.
final class const SyncStatusEventNotNow() extends SyncStatusEvent;

/// The person chose what the device syncs on mobile data unasked (D5).
final class const SyncStatusEventMobileDataChosen(final MobileData choice)
    extends SyncStatusEvent {
  @override
  List<Object?> get props => [choice];
}

/// The person asked the browser again to keep what is stored (Halkyon's
/// ADR 0046, D5).
final class const SyncStatusEventKeepStorageAsked() extends SyncStatusEvent;
