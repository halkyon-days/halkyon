import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/pick_up.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';

/// The home dashboard: the streak, the study goal and how far it got, the
/// studysets to pick up learning in, the week with its rest days and the
/// cards falling due, the activity of the past year, and how the person
/// arranged it. It follows every rating, card,
/// studyset and setting, here or synced.
class HomeBloc(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final ReviewRepository _reviews,
  final SettingsRepository _settings,
  final PathProgressRepository _pathProgress,
) extends Bloc<HomeEvent, HomeState> {
  this : super(const HomeStateLoading()) {
    on<HomeEventStarted>(_onStarted);
    on<HomeEventChanged>((event, emit) => _refresh(emit));
    on<HomeEventRestDayToggled>(
      (event, emit) => _settings.update(
        (settings) => settings.copyWith(
          restDays: settings.restDays.contains(event.day)
              ? ({...settings.restDays}..remove(event.day))
              : {...settings.restDays, event.day},
        ),
      ),
    );
    on<HomeEventGoalSet>(
      (event, emit) =>
          _settings.update((settings) => settings.withGoal(event.goal)),
    );
    on<HomeEventLayoutChanged>(
      (event, emit) => _settings.update(
        (settings) => settings.copyWith(home: event.layout),
      ),
    );
  }

  final _subscriptions = <StreamSubscription<Object?>>[];
  var _settingsNow = const PersonSettings();
  var _studysetsNow = const <Studyset>[];

  /// How often the dashboard was worked out, so that a slow, older working
  /// out never overwrites a newer one.
  var _refreshes = 0;

  /// Waits for a burst of changes to end, e.g. ratings in a study session
  /// while this tab stays open below it, so the dashboard is worked out once
  /// rather than after every one.
  Timer? _settling;

  /// How long changes must pause before the dashboard is worked out anew.
  static const settleTime = Duration(milliseconds: 300);

  void _onStarted(HomeEventStarted event, Emitter<HomeState> emit) {
    void changed(Object? _) {
      _settling?.cancel();
      _settling = Timer(settleTime, () {
        if (!isClosed) {
          add(const HomeEventChanged());
        }
      });
    }

    _subscriptions.addAll([
      _reviews.changes.listen(changed),
      _cards.changes.listen(changed),
      _pathProgress.changes.listen(changed),
      _settings.watch().listen((settings) {
        _settingsNow = settings;
        changed(null);
      }, onError: (_) {}),
      _studysets.watchAll().listen((studysets) {
        _studysetsNow = studysets;
        changed(null);
      }, onError: (_) {}),
    ]);
  }

  Future<void> _refresh(Emitter<HomeState> emit) async {
    final refresh = ++_refreshes;
    try {
      final now = clock.now();
      // What waits in Recently deleted counts nowhere, as if it were gone,
      // until it is restored.
      final everything = await _studysets.withDeleted();
      final kept = {for (final studyset in notDeleted(everything)) studyset.id};
      final waiting = {
        for (final studyset in everything)
          if (!kept.contains(studyset.id)) studyset.id,
      };
      final allCards = await _cards.allCards();
      final cards = [
        for (final card in allCards)
          if (!waiting.contains(card.studysetId)) card,
      ];
      final gone = {
        for (final card in allCards)
          if (waiting.contains(card.studysetId)) card.id,
      };
      final reviews = [
        for (final review in await _reviews.all())
          if (!gone.contains(review.cardId)) review,
      ];
      final steps = await _pathProgress.doneTimes();
      final ratings = [
        for (final review in reviews)
          if (review.mode.rates) review.reviewedAt,
      ];
      final activity = StudyActivity.of(
        ratings: ratings,
        // An imported card is no one's writing here (decided 2026-10-01).
        written: [
          for (final card in cards)
            if (!card.imported) ?card.createdAt,
        ],
        steps: steps,
        imported: [
          for (final card in cards)
            if (card.imported) ?card.createdAt,
        ],
      );
      // Cards resting in an archived studyset fall due nowhere.
      final resting = {
        for (final studyset in _studysetsNow)
          if (studyset.isArchived) ...subtreeOf(studyset.id, _studysetsNow),
      };
      final active = [
        for (final card in cards)
          if (!resting.contains(card.studysetId)) card.id,
      ];
      final schedules = _reviews.schedulesFrom(reviews, active);
      final pickUp = pickUpOf(notDeleted(everything), {
        for (final card in cards) card.id: card.studysetId,
      }, reviews);
      if (refresh != _refreshes) {
        return;
      }
      final settings = _settingsNow;
      emit(
        HomeStateLoaded(
          now: now,
          activity: activity,
          restDays: settings.restDays,
          streak: studyStreak(activity, settings.restDays, now),
          due: dueByDay([
            for (final schedule in schedules.values) ?schedule.due,
          ], localDay(now)),
          pickUp: pickUp,
          goal: settings.goal,
          goalProgress: switch (settings.goal) {
            final goal? => goalProgress(goal, ratings, now),
            null => 0,
          },
          layout: settings.home,
        ),
      );
    } on Object catch (error) {
      log('Working out the dashboard failed', name: 'Home', error: error);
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

/// What happens on the home dashboard.
sealed class const HomeEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The dashboard opens: follow what it shows.
final class const HomeEventStarted() extends HomeEvent;

/// Something it shows changed: work it out anew.
final class const HomeEventChanged() extends HomeEvent;

/// Rest on [day], or not any more.
final class const HomeEventRestDayToggled(
  /// The day, a local date without a time.
  final DateTime day,
) extends HomeEvent {
  @override
  List<Object?> get props => [day];
}

/// Study for [goal]; none when null.
final class const HomeEventGoalSet(
  /// The goal.
  final StudyGoal? goal,
) extends HomeEvent {
  @override
  List<Object?> get props => [goal];
}

/// Arrange the dashboard as [layout].
final class const HomeEventLayoutChanged(
  /// The layout.
  final HomeLayout layout,
) extends HomeEvent {
  @override
  List<Object?> get props => [layout];
}

/// The home dashboard, as it shows.
sealed class const HomeState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Working it out.
final class const HomeStateLoading() extends HomeState;

/// The dashboard.
final class const HomeStateLoaded({
  /// When it was worked out.
  required final DateTime now,

  /// What the person studied, by day.
  required final StudyActivity activity,

  /// The days the person rests.
  required final Set<DateTime> restDays,

  /// The streak, in days.
  required final int streak,

  /// How many cards fall due on each day.
  required final Map<DateTime, int> due,

  /// The studysets to pick up learning in, the one studied last first.
  required final List<PickUp> pickUp,

  /// The study goal; null without one.
  required final StudyGoal? goal,

  /// How many cards were rated in the goal's period.
  required final int goalProgress,

  /// How the dashboard is arranged.
  required final HomeLayout layout,
}) extends HomeState {
  @override
  List<Object?> get props => [
    now,
    activity,
    restDays,
    streak,
    due,
    pickUp,
    goal,
    goalProgress,
    layout,
  ];
}
