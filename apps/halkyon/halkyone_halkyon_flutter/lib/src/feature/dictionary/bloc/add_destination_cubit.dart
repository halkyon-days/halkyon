import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// A studyset words may be added to, and how deep inside the studyset
/// they are added from it sits (0 for that studyset itself).
typedef AddDestination = ({Studyset studyset, int depth});

/// Where words added from a studyset go, and the others they could go to.
final class const AddDestinationState({
  /// The studyset and its topics but archived ones, in the order of the
  /// tree; null until read.
  final List<AddDestination>? options,

  /// The id of the one words go to; null until read.
  final String? chosen,
}) with Equatable {
  /// The one words go to; null until read.
  Studyset? get chosenStudyset => options
      ?.where((option) => option.studyset.id == chosen)
      .firstOrNull
      ?.studyset;

  @override
  List<Object?> get props => [options, chosen];
}

/// Where words added from the studyset [_studysetId] go (decided
/// 2026-10-16): the topic the person chose for it, or the studyset itself,
/// and choosing another. Follows the choice as it changes elsewhere too
/// (another screen, another device).
class AddDestinationCubit(
  final DictionaryAdder _adder,
  final SettingsRepository _settings,
  final String _studysetId,
) extends Cubit<AddDestinationState> {
  this : super(const AddDestinationState()) {
    _subscription = _settings.watch().listen(
      (_) => unawaited(_read()),
      // A failed read keeps the choice shown; the next change reads again.
      onError: (Object _) {},
    );
  }

  late final StreamSubscription<void> _subscription;

  Future<void> _read() async {
    // A locked studyset takes nothing (the reading of 22 Oct).
    final options = [
      for (final studyset in await _adder.destinationsOf(_studysetId))
        if (!studyset.isLocked) studyset,
    ];
    final chosen = await _adder.destinationOf(_studysetId);
    final byId = {for (final studyset in options) studyset.id: studyset};
    int depthOf(Studyset studyset) => switch (byId[studyset.parentId]) {
      final parent? when studyset.id != _studysetId => depthOf(parent) + 1,
      _ => 0,
    };
    if (!isClosed) {
      emit(
        AddDestinationState(
          options: [
            for (final studyset in options)
              (studyset: studyset, depth: depthOf(studyset)),
          ],
          chosen: chosen,
        ),
      );
    }
  }

  /// Sends the words added from now on to the studyset [id].
  Future<void> choose(String id) async {
    emit(AddDestinationState(options: state.options, chosen: id));
    await _adder.chooseDestination(_studysetId, id);
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
