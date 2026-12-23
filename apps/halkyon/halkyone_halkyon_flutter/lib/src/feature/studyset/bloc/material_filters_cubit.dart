import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/model/material_filters.dart';

/// What narrows a studyset's notes and paths while its screen shows,
/// following the person's tags through every change (the developer's, 19
/// Dec 2026). Never kept: the screen opens unnarrowed.
class MaterialFiltersCubit(final TagRepository _tags)
    extends Cubit<MaterialFilters> {
  this : super(const MaterialFilters());

  StreamSubscription<void>? _following;

  /// Starts following the tags.
  void start() {
    _following ??= _tags.watch().listen(
      (tagging) => emit(state.withTagging(tagging)),
      onError: (Object error) =>
          log('Reading tags failed', name: 'Filters', error: error),
    );
  }

  /// Narrows the notes to [tagId]; null for none.
  void noteTagChosen(String? tagId) => emit(state.withNoteTag(tagId));

  /// Narrows the paths to [tagId]; null for none.
  void pathTagChosen(String? tagId) => emit(state.withPathTag(tagId));

  /// Narrows the paths to those come as far as any of [progress].
  void pathProgressChosen(Set<PathProgress> progress) =>
      emit(state.withPathProgress(progress));

  @override
  Future<void> close() async {
    unawaited(_following?.cancel());
    await super.close();
  }
}
