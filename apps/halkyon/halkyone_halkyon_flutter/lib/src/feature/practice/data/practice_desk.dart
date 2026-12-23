import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/todays_practice.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

/// Answers what a paired editor asks (ADR 0082, D7), from the person's
/// practice, studysets and reviews: practice alone, nothing else of the
/// account.
class PracticeDesk(
  final PracticeRepository _practice,
  final StudysetRepository _studysets,
  final ReviewRepository _reviews, {

  /// The app's version, as *Hello* names it.
  required final String _app,
}) {
  late final _today = TodaysPractice(_practice, _studysets, _reviews);

  /// One rating at a time, so that one sent twice at once counts once.
  final _ratings = SerialQueue();

  /// The answer to [ask], null for one that isn't known. Never throws: what
  /// fails is refused, to be asked again.
  Future<PracticeAnswer> answer(PracticeAsk? ask) async {
    try {
      return switch (ask) {
        null => const RefusedAnswer(LinkRefusal.unknown),
        AskHello() => HelloAnswer(app: _app, messages: messagesVersion),
        AskToday() => TodayAnswer([
          for (final (:studyset, :count) in await _today.byTopLevel())
            StudysetToday(
              id: studyset.id,
              title: studyset.content.title,
              count: count,
            ),
        ]),
        AskNext() => await _next(ask),
        AskWay(:final scenarioId, :final at, :final took) => await _way(
          scenarioId,
          at,
          took,
        ),
        AskRate(:final scenarioId, :final rating, :final at, :final took) =>
          await _scenario(scenarioId) == null
              ? const RefusedAnswer(LinkRefusal.gone)
              : await _rate(
                  scenarioId,
                  switch (rating) {
                    SolvedRating.hard => Rating.hard,
                    SolvedRating.good => Rating.good,
                    SolvedRating.easy => Rating.easy,
                  },
                  at,
                  took,
                ),
        AskUndo(:final scenarioId, :final at) => await _undo(scenarioId, at),
        AskEnvironments() => EnvironmentsAnswer({
          // Recently deleted's too, which may come back
          for (final studyset in await _studysets.withDeleted())
            for (final environment in await _practice.environmentsOf(
              studyset.id,
            ))
              environment.id: environment.content.title,
        }),
      };
      // whatever failed, the editor is told so rather than left waiting
    } catch (err, st) {
      reportError(
        'Answering the editor failed',
        name: 'Practice',
        error: err,
        stackTrace: st,
      );
      return const RefusedAnswer(LinkRefusal.failed);
    }
  }

  Future<PracticeAnswer> _next(AskNext ask) async {
    final all = await _studysets.all();
    if (!all.any((studyset) => studyset.id == ask.studysetId)) {
      return const RefusedAnswer(LinkRefusal.gone);
    }
    final today = await _today.of(ask.studysetId, done: ask.done, all: all);
    final environments = {
      // a scenario runs in an environment of its studyset or of one above
      for (final id in {
        ...studiedIn(ask.studysetId, all),
        for (final above in ancestorsOf(ask.studysetId, all)) above.id,
      })
        for (final environment in await _practice.environmentsOf(id))
          environment.id: environment,
    };
    // one whose environment can't be read can't be set up
    final left = [
      for (final scenario in today)
        if (environments.containsKey(scenario.environmentId)) scenario,
    ];
    if (left.isEmpty) {
      return const NextAnswer(scenario: null, left: 0);
    }
    final next = left.firstWhere(
      (scenario) => scenario.environmentId == ask.environmentId,
      orElse: () => left.first,
    );
    return NextAnswer(
      scenario: _sent(next, environments[next.environmentId]!),
      left: left.length,
    );
  }

  static LinkScenario _sent(
    PracticeScenario scenario,
    PracticeEnvironment environment,
  ) => LinkScenario(
    id: scenario.id,
    title: scenario.content.title,
    task: RichMarkdown.write(scenario.content.task),
    setup: scenario.content.setup,
    check: scenario.content.check,
    hints: [
      for (final hint in scenario.content.hints) RichMarkdown.write(hint),
    ],
    hasWay: !(scenario.content.solution?.isBlank ?? true),
    environment: LinkEnvironment(
      id: environment.id,
      title: environment.content.title,
      release: environment.content.release,
      cpus: environment.content.cpus,
      memoryMb: environment.content.memoryMb,
      diskGb: environment.content.diskGb,
      cloudInit: environment.content.cloudInit,
      freshVm: environment.content.freshVm,
    ),
  );

  Future<PracticeAnswer> _way(
    String scenarioId,
    DateTime at,
    Duration took,
  ) async {
    final scenario = await _scenario(scenarioId);
    if (scenario == null) {
      return const RefusedAnswer(LinkRefusal.gone);
    }
    // rated before it is shown, as the sheet does: seen unrated, it would
    // come back as if never failed
    await _rate(scenarioId, Rating.again, at, took);
    return WayAnswer(switch (scenario.content.solution) {
      final way? when !way.isBlank => RichMarkdown.write(way),
      _ => null,
    });
  }

  Future<DoneAnswer> _rate(
    String scenarioId,
    Rating rating,
    DateTime at,
    Duration took,
  ) => _ratings.run(() async {
    if (!await _rated(scenarioId, at)) {
      await _reviews.record(
        cardId: scenarioId,
        rating: rating,
        reviewedAt: at,
        duration: took,
        mode: StudyMode.practice,
      );
    }
    return const DoneAnswer();
  });

  Future<DoneAnswer> _undo(String scenarioId, DateTime at) =>
      _ratings.run(() async {
        if (await _rated(scenarioId, at)) {
          await _reviews.undo(
            cardId: scenarioId,
            reviewedAt: at,
            mode: StudyMode.practice,
          );
        }
        return const DoneAnswer();
      });

  /// Whether [scenarioId] was rated [at] that moment.
  Future<bool> _rated(String scenarioId, DateTime at) async =>
      (await _reviews.reviewsOf({scenarioId})).any(
        (review) =>
            review.mode == StudyMode.practice &&
            review.reviewedAt.isAtSameMomentAs(at),
      );

  /// The scenario [id], wherever it is; null once it is gone.
  Future<PracticeScenario?> _scenario(String id) async {
    for (final studysetId
        in (await _practice.scenarioCountsByStudyset()).keys) {
      for (final scenario in await _practice.scenariosOf(studysetId)) {
        if (scenario.id == id) {
          return scenario;
        }
      }
    }
    return null;
  }
}
