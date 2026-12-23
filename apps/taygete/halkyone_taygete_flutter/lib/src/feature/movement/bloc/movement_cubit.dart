import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/data/moving_more.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/model/movement_settings.dart';

/// The Moving more screen (ADR 0037, D3): the person's settings, whether the
/// phone counts steps, and whether turning on was refused.
class MovementCubit(final MovingMore _movement) extends Cubit<MovementState> {
  this : super(MovementState(settings: _movement.read()));

  /// Asks the phone whether it counts steps.
  Future<void> open() async {
    final available = await _movement.platform.available();
    if (!isClosed) {
      emit(state._with(available: available));
    }
  }

  /// Changes the settings to [settings], the job's words [texts].
  Future<void> change(MovementSettings settings, MovementTexts texts) async {
    final turningOn = settings.on && !state.settings.on;
    emit(state._with(settings: settings, refused: false));
    final kept = await _movement.write(settings, texts);
    if (!isClosed) {
      emit(state._with(settings: kept, refused: turningOn && !kept.on));
    }
  }
}

final class const MovementState({
  required final MovementSettings settings,

  /// Whether the phone counts steps; null until asked.
  final bool? available,

  /// Whether the permissions were refused as it was turned on.
  final bool refused = false,
}) with Equatable {
  MovementState _with({
    MovementSettings? settings,
    bool? available,
    bool? refused,
  }) => MovementState(
    settings: settings ?? this.settings,
    available: available ?? this.available,
    refused: refused ?? this.refused,
  );

  @override
  List<Object?> get props => [settings, available, refused];
}
