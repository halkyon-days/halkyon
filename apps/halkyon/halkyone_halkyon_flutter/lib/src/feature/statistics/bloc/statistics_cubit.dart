import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/model/my_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/model/study_statistics.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// The person's progress as the Profile tab's My progress shows it (the
/// developer's, 27 Nov 2026, as Vaia's): the [range] [back] periods before
/// the current one, only the top-level studyset [only]'s where given; and
/// the time studied in all ([statistics]). Both null while being read.
final class const StatisticsState({
  final StudyStatistics? statistics,
  final MyProgress? progress,
  final ProgressRange range = ProgressRange.week,
  final int back = 0,
  final String? only,

  /// The top-level studysets, to name and pick, in the library's order.
  final List<Studyset> studysets = const [],
}) with Equatable {
  @override
  List<Object?> get props => [
    statistics,
    progress,
    range,
    back,
    only,
    studysets,
  ];
}

/// Works the person's progress out from all their reviews (every device's,
/// as synced), again once reviews or studysets stop changing for a moment,
/// as Home's dashboard does. What waits in Recently deleted counts nowhere,
/// as if it were gone, until it is restored.
class StatisticsCubit(
  final ReviewRepository _reviews,
  final CardRepository _cards,
  final StudysetRepository _studysets,
) extends Cubit<StatisticsState> {
  this : super(const StatisticsState()) {
    _subscriptions.addAll([
      _reviews.changes.listen(_changed),
      _studysets.watchAll().listen(_changed, onError: (_) {}),
    ]);
  }

  /// How long changes must pause before the progress is worked out anew,
  /// as a study session rates card after card.
  static const settleTime = Duration(milliseconds: 300);

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _settling;

  /// The reviews counted and the top-level studyset of each card, as last
  /// read.
  ({List<Review> reviews, Map<String, String> studysetOf})? _lastRead;

  /// Shows a [range] at a time, the current one first.
  void showRange(ProgressRange range) => _show(range: range, back: 0);

  /// Steps [by] periods back (positive) or forward, never past the
  /// current one.
  void step(int by) => _show(back: (state.back + by).clamp(0, 1 << 20));

  /// Shows the top-level studyset [studyset] alone; null for all.
  void narrow(String? studyset) => _show(only: studyset, narrowed: true);

  void _show({
    ProgressRange? range,
    int? back,
    String? only,
    bool narrowed = false,
    List<Studyset>? studysets,
  }) {
    final read = _lastRead;
    final shown = (
      range: range ?? state.range,
      back: back ?? state.back,
      only: narrowed ? only : state.only,
    );
    emit(
      StatisticsState(
        statistics: read == null
            ? null
            : studyStatistics(
                read.reviews,
                now: clock.now(),
                span: StatisticsSpan.days,
              ),
        progress: read == null
            ? null
            : myProgress(
                read.reviews,
                now: clock.now(),
                range: shown.range,
                back: shown.back,
                studysetOf: read.studysetOf,
                only: shown.only,
              ),
        range: shown.range,
        back: shown.back,
        only: shown.only,
        studysets: studysets ?? state.studysets,
      ),
    );
  }

  void _changed(Object? _) {
    _settling?.cancel();
    _settling = Timer(settleTime, () => unawaited(_read()));
  }

  Future<void> _read() async {
    try {
      final everything = await _studysets.withDeleted();
      final kept = notDeleted(everything);
      final keptIds = {for (final studyset in kept) studyset.id};
      final gone = <String>{
        for (final studyset in everything)
          if (!keptIds.contains(studyset.id))
            for (final card in await _cards.cardsOf(studyset.id)) card.id,
      };
      final tops = topLevel(kept);
      final studysetOf = <String, String>{};
      for (final top in tops) {
        for (final id in subtreeOf(top.id, kept)) {
          for (final card in await _cards.cardsOf(id)) {
            studysetOf[card.id] = top.id;
          }
        }
      }
      final counted = [
        for (final review in await _reviews.all())
          if (!gone.contains(review.cardId)) review,
      ];
      if (isClosed) {
        return;
      }
      _lastRead = (reviews: counted, studysetOf: studysetOf);
      final only = state.only;
      _show(
        studysets: tops,
        // A studyset gone since is shown no longer.
        only: tops.any((top) => top.id == only) ? only : null,
        narrowed: true,
      );
    } on Object catch (error) {
      // The next change reads again.
      log('Working out the progress failed', name: 'Statistics', error: error);
    }
  }

  @override
  Future<void> close() async {
    _settling?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
