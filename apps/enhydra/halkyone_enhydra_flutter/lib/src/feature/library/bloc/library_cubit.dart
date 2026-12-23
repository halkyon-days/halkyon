import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';

/// The instance's library as every screen shows it (ADR 0038, D16): the
/// catalogue, the lessons the person did, the recordings kept on the
/// device and those being fetched.
final class const LibraryState({
  final bool loaded = false,
  final LibraryCatalogue? _catalogue,
  final Set<DoneLesson> lessonsDone = const {},

  /// The served names kept on the device.
  final Set<String> kept = const {},

  /// The served names being fetched to keep.
  final Set<String> keeping = const {},
}) with Equatable {
  /// The catalogue: an empty one until read.
  LibraryCatalogue get catalogue => _catalogue ?? _empty;

  static const _empty = LibraryCatalogue(
    items: [],
    courses: [],
    categories: [],
  );

  /// How many of [course]'s lessons are done.
  int doneOf(LibraryCourse course) => course.lessons
      .where(
        (lesson) =>
            lessonsDone.contains((course: course.id, item: lesson.item)),
      )
      .length;

  LibraryState copyWith({
    bool? loaded,
    LibraryCatalogue? catalogue,
    Set<DoneLesson>? lessonsDone,
    Set<String>? kept,
    Set<String>? keeping,
  }) => LibraryState(
    loaded: loaded ?? this.loaded,
    catalogue: catalogue ?? this.catalogue,
    lessonsDone: lessonsDone ?? this.lessonsDone,
    kept: kept ?? this.kept,
    keeping: keeping ?? this.keeping,
  );

  @override
  List<Object?> get props => [
    loaded,
    _catalogue,
    lessonsDone,
    kept,
    keeping,
  ];
}

/// Holds the library for Explore, its screens, Today's favourites and
/// Settings' credits (ADR 0038, D16): the catalogue read as the person's app
/// opens (where the instance answers, else the copy kept), and the lessons
/// done read again whenever they change.
class LibraryCubit(
  final LibraryRepository _library,
  final LessonRepository _lessons,
) extends Cubit<LibraryState> {
  this : super(const LibraryState());

  StreamSubscription<void>? _changes;

  late final _reads = CoalescingRunner(
    _read,
    onError: (error, stackTrace) =>
        log('The library not read: $error', name: 'Library'),
  );

  /// Reads it, and follows the lessons done.
  void open() {
    _changes = _lessons.changes.listen((_) => unawaited(_readLessons()));
    unawaited(_reads.run());
  }

  /// Reads the catalogue again.
  Future<void> refresh() => _reads.run();

  Future<void> _read() async {
    final catalogue = await _library.read();
    final kept = await _library.kept();
    final done = await _lessonsDone();
    if (!isClosed) {
      emit(
        state.copyWith(
          loaded: true,
          catalogue: catalogue,
          kept: kept,
          lessonsDone: done,
        ),
      );
    }
  }

  Future<Set<DoneLesson>> _lessonsDone() async {
    try {
      return await _lessons.done();
    } on Object catch (error) {
      log('The lessons done not read: $error', name: 'Library');
      return const {};
    }
  }

  Future<void> _readLessons() async {
    final done = await _lessonsDone();
    if (!isClosed) {
      emit(state.copyWith(lessonsDone: done));
    }
  }

  /// Keeps [lesson] as done now; throws `KeysMissing` where this device
  /// can't seal.
  Future<void> markDone(DoneLesson lesson) async {
    await _lessons.markDone(lesson, clock.now());
    await _readLessons();
  }

  /// Keeps the recording [served] on the device; throws where it can't be
  /// fetched.
  Future<void> keep(String served) async {
    emit(state.copyWith(keeping: {...state.keeping, served}));
    try {
      await _library.keep(served);
    } finally {
      if (!isClosed) {
        emit(
          state.copyWith(
            keeping: {...state.keeping}..remove(served),
            kept: await _library.kept(),
          ),
        );
      }
    }
  }

  /// Deletes the recording [served] from the device.
  Future<void> delete(String served) async {
    await _library.delete(served);
    if (!isClosed) {
      emit(state.copyWith(kept: await _library.kept()));
    }
  }

  @override
  Future<void> close() {
    unawaited(_changes?.cancel());
    return super.close();
  }
}
