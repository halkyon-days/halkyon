import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';

/// What the band's screen asked last, and how it went.
enum LoopOutcome() {
  sent,
  letGo,

  /// Asked for its firmware (D40): none newer, or one found.
  firmwareCurrent,
  firmwareFound,
  updated,

  /// Its own detection of training set (ADR 0037, D2).
  detectionSet,
  failed,
}

/// The band's screen (ADR 0030, D34, D35, D40): where the band stands,
/// sending a changed profile when the person says, its firmware asked for
/// and updated, and letting it go.
class LoopCubit(final PolarLoop _loop) extends Cubit<LoopState> {
  this : super(LoopState(status: _loop.status));

  StreamSubscription<LoopStatus>? _changes;

  void open() {
    _changes = _loop.changes.listen(
      (status) => emit(
        LoopState(status: status, busy: state.busy, outcome: state.outcome),
      ),
    );
  }

  Future<void> sendProfile() => _do(_loop.sendProfile, LoopOutcome.sent);

  Future<void> letGo() => _do(_loop.letGo, LoopOutcome.letGo);

  Future<void> checkFirmware() => _ask(
    () async => await _loop.checkFirmware() == null
        ? LoopOutcome.firmwareCurrent
        : LoopOutcome.firmwareFound,
  );

  Future<void> updateFirmware() =>
      _do(_loop.updateFirmware, LoopOutcome.updated);

  void setFirmwareVia(FirmwareVia via) => _loop.setFirmwareVia(via);

  Future<void> setTrainingDetection({
    required bool on,
    required int minimumSeconds,
  }) => _do(
    () => _loop.setTrainingDetection(on: on, minimumSeconds: minimumSeconds),
    LoopOutcome.detectionSet,
  );

  Future<void> _do(Future<void> Function() action, LoopOutcome done) =>
      _ask(() async {
        await action();
        return done;
      });

  Future<void> _ask(Future<LoopOutcome> Function() action) async {
    emit(LoopState(status: state.status, busy: true));
    LoopOutcome outcome;
    try {
      outcome = await action();
    } on LoopFailed {
      outcome = LoopOutcome.failed;
    }
    if (!isClosed) {
      emit(LoopState(status: _loop.status, outcome: outcome));
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await super.close();
  }
}

final class const LoopState({
  required final LoopStatus status,

  /// Whether the band is being asked something.
  final bool busy = false,

  /// How the last question went; null until one is done.
  final LoopOutcome? outcome,
}) with Equatable {
  @override
  List<Object?> get props => [status, busy, outcome];
}
