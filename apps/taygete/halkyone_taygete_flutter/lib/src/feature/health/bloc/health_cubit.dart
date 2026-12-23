import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_connect.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_store.dart';

/// What the Health Connect screen shows (ADR 0030, D31).
final class const HealthState({
  /// Whether this phone has it; null until asked.
  final HealthAvailability? availability,
  final HealthSettings settings = const HealthSettings(),

  /// Whether Health Connect is asking the person now.
  final bool asking = false,

  /// Whether the person refused what was just asked for.
  final bool refused = false,
}) with Equatable {
  HealthState copyWith({
    HealthAvailability? availability,
    HealthSettings? settings,
    bool? asking,
    bool? refused,
  }) => HealthState(
    availability: availability ?? this.availability,
    settings: settings ?? this.settings,
    asking: asking ?? this.asking,
    refused: refused ?? this.refused,
  );

  @override
  List<Object?> get props => [availability, settings, asking, refused];
}

/// The Health Connect screen's switches.
class HealthCubit(final HealthConnect _health) extends Cubit<HealthState> {
  this : super(HealthState(settings: _health.settings));

  StreamSubscription<HealthSettings>? _changes;

  /// Asks whether Health Connect is here, and follows the settings.
  Future<void> open() async {
    _changes = _health.changes.listen(
      (settings) => emit(state.copyWith(settings: settings)),
    );
    final availability = await _health.platform.availability();
    if (!isClosed) {
      emit(state.copyWith(availability: availability));
    }
  }

  /// Turns writing [on], Health Connect asking first.
  Future<void> setWriting({required bool on}) async {
    emit(state.copyWith(asking: on, refused: false));
    final writes = await _health.setWriting(on: on);
    if (!isClosed) {
      emit(state.copyWith(asking: false, refused: on && !writes));
    }
  }

  /// Turns reading [on], Health Connect asking first.
  Future<void> setReading({required bool on}) async {
    emit(state.copyWith(asking: on, refused: false));
    final reads = await _health.setReading(on: on);
    if (!isClosed) {
      emit(state.copyWith(asking: false, refused: on && !reads));
    }
  }

  /// Turns reading other apps' weights [on] (D64), Health Connect asking
  /// first.
  Future<void> setReadingWeights({required bool on}) async {
    emit(state.copyWith(asking: on, refused: false));
    final reads = await _health.setReadingWeights(on: on);
    if (!isClosed) {
      emit(state.copyWith(asking: false, refused: on && !reads));
    }
  }

  /// Takes [app]'s sessions, or no longer.
  Future<void> setApp(String app, {required bool on}) =>
      _health.setApp(app, on: on);

  /// Whether weights read have somewhere to go on this phone.
  bool get readsWeightsHere => _health.weights != null;

  /// Opens Health Connect's settings.
  Future<void> openSettings() => _health.platform.openSettings();

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await super.close();
  }
}
