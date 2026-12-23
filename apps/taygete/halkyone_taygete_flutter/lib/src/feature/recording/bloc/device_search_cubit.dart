import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

/// Looks for straps or rowers nearby (ADR 0030, D27, D28), once nearby
/// devices are allowed (asked first, as D19 asks when a thing is first
/// needed), until it is closed.
class DeviceSearchCubit(
  final RecorderPlatform _platform,

  /// What it looks for.
  final DeviceKind kind,
) extends Cubit<DeviceSearchState> {
  this : super(const DeviceSearchState());

  StreamSubscription<FoundDevice>? _scan;

  Future<void> open() async {
    final granted = await _platform.ask({RecorderPermission.bluetooth});
    if (isClosed) {
      return;
    }
    if (!granted.contains(RecorderPermission.bluetooth)) {
      emit(const DeviceSearchState(phase: DeviceSearchPhase.refused));
      return;
    }
    emit(const DeviceSearchState(phase: DeviceSearchPhase.searching));
    _scan = _platform
        .scan(kind)
        .listen(
          _seen,
          onError: (Object error) {
            if (error is BluetoothOff && !isClosed) {
              emit(
                const DeviceSearchState(phase: DeviceSearchPhase.bluetoothOff),
              );
            }
          },
        );
  }

  void _seen(FoundDevice device) {
    final before = [
      for (final found in state.found)
        if (found.address == device.address) found,
    ].firstOrNull;
    final seen = FoundDevice(
      address: device.address,
      // Some send their name in one advertisement and not the next.
      name: device.name ?? before?.name,
      rssi: device.rssi,
    );
    emit(
      DeviceSearchState(
        phase: state.phase,
        found: [
          for (final found in state.found)
            if (found.address != device.address) found,
          seen,
        ]..sort((a, b) => b.rssi.compareTo(a.rssi)),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _scan?.cancel();
    await super.close();
  }
}

/// Where the search stands.
enum DeviceSearchPhase() {
  /// Asking for nearby devices.
  asking,

  /// Looking: what it found so far.
  searching,

  /// Nearby devices refused.
  refused,

  /// Bluetooth off.
  bluetoothOff,
}

final class const DeviceSearchState({
  final DeviceSearchPhase phase = DeviceSearchPhase.asking,

  /// The devices seen, the nearest first.
  final List<FoundDevice> found = const [],
}) with Equatable {
  @override
  List<Object?> get props => [phase, found];
}
