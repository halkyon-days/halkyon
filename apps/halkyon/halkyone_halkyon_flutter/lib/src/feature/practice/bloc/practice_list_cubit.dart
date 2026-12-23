import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/todays_practice.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// A studyset's practice (ADR 0082, D3): its own environments and
/// scenarios, and the environments of the studysets above it, which its
/// scenarios may run in too, and each scenario's schedule (ADR 0082, D5),
/// through every change of either.
class PracticeListCubit(
  final PracticeRepository _practice,
  final StudysetRepository _studysets,
  final ReviewRepository _reviews,
  final String _studysetId,
) extends Cubit<PracticeListState> {
  this : super(const PracticeListState());

  late final _today = TodaysPractice(_practice, _studysets, _reviews);

  StreamSubscription<PracticeListState>? _reading;

  /// Starts following the practice.
  void start() {
    _reading ??=
        watchReads(
          // the studysets too: their study options set the day's limits
          _today.changes,
          _read,
          what: 'practice',
          logName: 'Practice',
        ).listen(
          emit,
          onError: (Object error) {
            log('Reading practice failed', name: 'Practice', error: error);
            emit(
              PracticeListState(
                loaded: true,
                failed: true,
                environments: state.environments,
                above: state.above,
                scenarios: state.scenarios,
                schedules: state.schedules,
                today: state.today,
                offered: state.offered,
              ),
            );
          },
        );
  }

  Future<PracticeListState> _read() async {
    final all = await _studysets.all();
    final scenarios = await _practice.scenariosOf(_studysetId);
    final today = await _today.of(_studysetId, all: all);
    return PracticeListState(
      loaded: true,
      environments: await _practice.environmentsOf(_studysetId),
      above: [
        // the nearest first
        for (final studyset in ancestorsOf(_studysetId, all).reversed)
          for (final environment in await _practice.environmentsOf(
            studyset.id,
          ))
            (environment: environment, studyset: studyset.content.title),
      ],
      scenarios: scenarios,
      schedules: await _reviews.schedulesOf([
        for (final scenario in scenarios) scenario.id,
      ], mode: StudyMode.practice),
      today: today,
      offered: subjectOf(_studysetId, all)?.practises ?? false,
    );
  }

  /// Today's practice over the studyset and its topics as it stands now,
  /// without those [done] in the session (ADR 0082, D6).
  Future<List<PracticeScenario>> today({Set<String> done = const {}}) =>
      _today.of(_studysetId, done: done);

  @override
  Future<void> close() async {
    await _reading?.cancel();
    await super.close();
  }
}

/// A studyset's practice as its tab shows it.
final class const PracticeListState({
  /// Whether it was read at all.
  final bool loaded = false,

  /// Whether the last reading failed.
  final bool failed = false,

  /// Its own environments, in order.
  final List<PracticeEnvironment> environments = const [],

  /// The environments of the studysets above it, the nearest first, each
  /// with its studyset's title.
  final List<({PracticeEnvironment environment, String studyset})> above =
      const [],

  /// Its own scenarios, in order.
  final List<PracticeScenario> scenarios = const [],

  /// Each scenario's schedule, by its id.
  final Map<String, CardSchedule> schedules = const {},

  /// Today's practice over it and its topics, in the order it comes.
  final List<PracticeScenario> today = const [],

  /// Whether its subject takes practice, so that Add material offers it
  /// (ADR 0082, D3): one of coding's, its top studyset's.
  final bool offered = false,
}) with Equatable {
  /// Every environment its scenarios may run in: its own, then those above.
  List<PracticeEnvironment> get usable => [
    ...environments,
    for (final held in above) held.environment,
  ];

  @override
  List<Object?> get props => [
    loaded,
    failed,
    environments,
    above,
    scenarios,
    schedules,
    today,
    offered,
  ];
}
