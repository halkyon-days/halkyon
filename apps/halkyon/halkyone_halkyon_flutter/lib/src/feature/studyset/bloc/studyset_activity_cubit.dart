import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';

/// How a studyset was studied: whether anything in it was, and how long it
/// was studied on each of the last seven days, today last.
typedef StudysetActivityState = ({bool studied, List<Duration> week});

/// Reads how the studysets [_studysetIds] (a studyset and everything inside
/// it) were studied, from the reviews of their cards on this device, and
/// again after each review recorded; null until read.
class StudysetActivityCubit(
  final CardRepository _cards,
  final ReviewRepository _reviews,
  final List<String> _studysetIds,
) extends Cubit<StudysetActivityState?> {
  this : super(null) {
    _changes = _reviews.changes.listen((_) => unawaited(_read()));
    unawaited(_read());
  }

  late final StreamSubscription<void> _changes;

  Future<void> _read() async {
    try {
      final cardIds = <String>{
        for (final id in _studysetIds)
          for (final card in await _cards.cardsOf(id)) card.id,
      };
      final reviews = await _reviews.reviewsOf(cardIds);
      final now = clock.now();
      final today = DateTime(now.year, now.month, now.day);
      final week = List.filled(7, Duration.zero);
      var studied = false;
      for (final review in reviews) {
        // A fresh start of a card's progress is no studying.
        if (!review.mode.rates) {
          continue;
        }
        studied = true;
        final at = review.reviewedAt.toLocal();
        // Rounded: a day with a clock change is 23 or 25 hours long.
        final daysAgo =
            today.difference(DateTime(at.year, at.month, at.day)).inHours / 24;
        final index = 6 - daysAgo.round();
        if (index >= 0 && index < 7) {
          week[index] += review.studyTime;
        }
      }
      if (!isClosed) {
        emit((studied: studied, week: week));
      }
    } on Object catch (error) {
      log('Reading how a studyset was studied failed', error: error);
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await super.close();
  }
}
