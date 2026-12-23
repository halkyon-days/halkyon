import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/reading_deadlines.dart';

/// The person's reading deadlines today (see [readingDeadlinesOf]), worked
/// out anew after every change of their PDFs, their reading or their
/// studysets.
class ReadingDeadlinesBloc(
  final PdfSourceRepository _pdfs,
  final StudysetRepository _studysets,
) extends Bloc<ReadingDeadlinesEvent, ReadingDeadlinesState> {
  this : super(const ReadingDeadlinesState()) {
    on<ReadingDeadlinesEventStarted>((event, emit) async {
      emit(await _read());
      await emit.forEach(
        // The studysets too: archiving one hides its PDFs' deadlines.
        _anyOf([_pdfs.changes, _studysets.watchAll()]).asyncMap((_) => _read()),
        onData: (state) => state,
        onError: (error, _) {
          log('Reading deadlines failed', name: 'PDFs', error: error);
          return state;
        },
      );
    });
  }

  Future<ReadingDeadlinesState> _read() async {
    final everything = await _studysets.withDeleted();
    final kept = notDeleted(everything);
    final keptIds = {for (final studyset in kept) studyset.id};
    return ReadingDeadlinesState(
      loaded: true,
      deadlines: readingDeadlinesOf(
        await _pdfs.all(),
        furthest: await _pdfs.furthestPages(),
        today: calendarDayOf(clock.now()),
        // Archived with what is inside, or waiting in Recently deleted.
        resting: {
          for (final Studyset studyset in everything)
            if (!keptIds.contains(studyset.id)) studyset.id,
          for (final Studyset studyset in kept)
            if (studyset.isArchived) ...subtreeOf(studyset.id, kept),
        },
      ),
    );
  }
}

/// Fires on every event of any of [streams].
Stream<void> _anyOf(List<Stream<Object?>> streams) => Stream.multi((listener) {
  final subscriptions = [
    for (final stream in streams) stream.listen((_) => listener.add(null)),
  ];
  listener.onCancel = () async {
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  };
});

/// The reading deadlines, as Home and the timeline show them.
final class const ReadingDeadlinesState({
  /// Whether they were worked out.
  final bool loaded = false,

  /// The deadlines.
  final ReadingDeadlines deadlines = (current: const [], upcoming: const []),
}) with Equatable {
  @override
  List<Object?> get props => [loaded, deadlines];
}

/// What happens to the deadlines.
sealed class const ReadingDeadlinesEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Follow the PDFs, their reading and the studysets.
final class const ReadingDeadlinesEventStarted() extends ReadingDeadlinesEvent;
