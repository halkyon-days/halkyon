import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/copy_updater.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';

/// Whether a newer release of the published studyset the copy [_rootId]
/// came from is out, and taking it, never by itself (ADR 0005, rule 4).
class CopyUpdatesBloc(
  final ExploreRepository _explore, {
  required final String _rootId,
}) extends Bloc<CopyUpdatesEvent, CopyUpdatesState> {
  this : super(const CopyUpdatesState()) {
    on<CopyUpdatesEventChecked>(_onChecked);
    on<CopyUpdatesEventTaken>(_onTaken);
  }

  Future<void> _onChecked(
    CopyUpdatesEventChecked event,
    Emitter<CopyUpdatesState> emit,
  ) async {
    try {
      emit(CopyUpdatesState(update: await _explore.updateOf(_rootId)));
    } on Object catch (error) {
      // Offered when the instance answers; nothing to say otherwise.
      log('Checking for a newer release failed', name: 'Explore', error: error);
    }
  }

  Future<void> _onTaken(
    CopyUpdatesEventTaken event,
    Emitter<CopyUpdatesState> emit,
  ) async {
    final update = state.update;
    if (update == null || state.taking) {
      return;
    }
    emit(CopyUpdatesState(update: update, taking: true));
    try {
      final toSettle = await _explore.takeUpdate(_rootId, update.version);
      emit(
        CopyUpdatesState(
          outcome: CopyUpdated(version: update.version, toSettle: toSettle),
        ),
      );
    } on Object catch (error) {
      log('Taking a newer release failed', name: 'Explore', error: error);
      emit(CopyUpdatesState(update: update, outcome: const CopyUpdateFailed()));
    }
  }
}

/// What taking a release came to, said once.
sealed class const CopyUpdatesOutcome() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The copy holds release [version] now; [toSettle] cards, notes and steps
/// have a conflict to settle.
final class const CopyUpdated({
  required final int version,
  final int toSettle = 0,
}) extends CopyUpdatesOutcome {
  @override
  List<Object?> get props => [version, toSettle];
}

/// The instance couldn't be reached; nothing changed.
final class const CopyUpdateFailed() extends CopyUpdatesOutcome;

/// A newer release to offer ([update], null for none), whether it is being
/// taken, and what the last try came to ([outcome]).
final class const CopyUpdatesState({
  final CopyUpdate? update,
  final bool taking = false,
  final CopyUpdatesOutcome? outcome,
}) with Equatable {
  @override
  List<Object?> get props => [update, taking, outcome];
}

/// What happens to the copy's updates.
sealed class const CopyUpdatesEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The copy shows: ask whether a newer release is out.
final class const CopyUpdatesEventChecked() extends CopyUpdatesEvent;

/// The person takes the newer release.
final class const CopyUpdatesEventTaken() extends CopyUpdatesEvent;
