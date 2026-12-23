import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/hint_readings_adder.dart';

/// Where adding readings to a studyset's hints stands.
sealed class const HintReadingsState() with Equatable;

/// Not started: the sheet says what it will do.
final class const HintReadingsStateReady() extends HintReadingsState {
  @override
  List<Object?> get props => [];
}

/// Under way: [done] of [total] hints looked at.
final class const HintReadingsStateRunning({
  final int done = 0,
  final int total = 0,
}) extends HintReadingsState {
  @override
  List<Object?> get props => [done, total];
}

/// Done, with what it came to.
final class const HintReadingsStateDone(final HintReadingsAdded added)
    extends HintReadingsState {
  @override
  List<Object?> get props => [added];
}

/// Stopped by an error (the instance out of reach, say); what was saved
/// before stays, and running again goes on from there.
final class const HintReadingsStateFailed() extends HintReadingsState {
  @override
  List<Object?> get props => [];
}

/// Adds readings to the hints of the studyset [_studysetId] and its topics
/// once asked to (the developer's, 17 Nov 2026), telling how far it came.
class HintReadingsCubit(
  final HintReadingsAdder _adder,
  final String _studysetId, {

  /// The cards to add readings to; null for every card.
  final Set<String>? only,
}) extends Cubit<HintReadingsState> {
  this : super(const HintReadingsStateReady());

  /// Adds the readings; again after a failure.
  Future<void> run() async {
    if (state is HintReadingsStateRunning) {
      return;
    }
    emit(const HintReadingsStateRunning());
    try {
      final added = await _adder.addTo(
        _studysetId,
        only: only,
        onProgress: (done, total) {
          if (!isClosed) {
            emit(HintReadingsStateRunning(done: done, total: total));
          }
        },
      );
      if (!isClosed) {
        emit(HintReadingsStateDone(added));
      }
    } on Object catch (error, st) {
      log(
        'Adding readings to hints failed',
        name: 'HintReadings',
        error: error,
        stackTrace: st,
      );
      if (!isClosed) {
        emit(const HintReadingsStateFailed());
      }
    }
  }
}
