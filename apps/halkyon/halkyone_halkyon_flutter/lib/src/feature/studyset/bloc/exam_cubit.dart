import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_progress.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/exam_coverage.dart';

/// The exams a studyset plans for and the one the person prepares for:
/// [plans] (its author's, then those offered from level tags; null until
/// read), the [choice] made, the [plan] chosen as it is now, and [progress]
/// with what it covers (null until worked out, or without a choice).
final class const ExamState({
  final List<ExamPlan>? plans,
  final ExamChoice? choice,
  final ExamPlan? plan,
  final ExamProgress? progress,
}) with Equatable {
  @override
  List<Object?> get props => [plans, choice, plan, progress];
}

/// The exam plans of the studyset [_studysetId] and the person's choice
/// among them (decided 2026-10-14): reads them as the studyset changes, and
/// how far the person has come with the plan chosen as its cards, reviews,
/// paths, their progress, PDFs and tags change; writes the choice and the
/// author's plans into the studyset.
///
/// Every screen of a studyset holds one, those beneath the one in view and
/// beneath a study session too, and a reading decodes every card the
/// studyset studies (thousands in a language's), so it reads only what a
/// change can have changed, once changes settle ([settle]): the plans when
/// studysets, cards or tags change, the progress alone when reviews, paths,
/// their progress or PDFs do, and that only while an exam is chosen. A
/// change of the studyset itself (the choice, its author's plans) shows at
/// once.
class ExamCubit({
  required final StudysetRepository _studysets,
  required final CardRepository _cards,
  required final TagRepository _tags,
  required final ReviewRepository _reviews,
  required final LearningPathRepository _paths,
  required final PathProgressRepository _pathProgress,
  required final PdfSourceRepository _pdfs,
  required final String _studysetId,
}) extends Cubit<ExamState> {
  this : super(const ExamState()) {
    _subscriptions = [
      _studysets.watchAll().listen(_studysetsChanged, onError: (Object _) {}),
      _cards.changes.listen((_) => _changed(plans: true)),
      _tags.watch().listen(_taggingChanged, onError: (Object _) {}),
      for (final changes in [
        _reviews.changes,
        _paths.changes,
        _pathProgress.changes,
        _pdfs.changes,
      ])
        changes.listen((_) => _changed(plans: false)),
    ];
  }

  /// How long reading waits after the last change: a session's ratings, an
  /// import's cards and a sync's changes come in bursts.
  static const settle = Duration(seconds: 2);

  late final _coverage = ExamCoverage(
    studysets: _studysets,
    cards: _cards,
    tags: _tags,
    paths: _paths,
  );
  late final List<StreamSubscription<Object?>> _subscriptions;
  Studyset? _studyset;

  /// The studysets and the tagging as last seen: watching them anew
  /// anywhere hands every listener the same again, which changes nothing.
  List<Studyset>? _all;
  Tagging? _tagging;

  /// Whether the plans must be read again, rather than only the progress.
  var _plansStale = true;

  /// The reading waiting for changes to settle.
  Timer? _waiting;

  /// Reads the plans and the progress, one reading at a time: a burst of
  /// changes reads once more, not once each.
  late final _reads = CoalescingRunner(
    _read,
    onError: (error, _) {
      // The next change reads them again.
      _plansStale = true;
      log('Reading the exam plans failed', name: 'Exam', error: error);
    },
  );

  void _studysetsChanged(List<Studyset> all) {
    if (listEquals(all, _all)) {
      return;
    }
    _all = all;
    final before = _studyset;
    _studyset = all.where((each) => each.id == _studysetId).firstOrNull;
    // Their tree decides whose cards' tags the plans come from.
    _plansStale = true;
    if (before == null || before.content != _studyset?.content) {
      _waiting?.cancel();
      _refresh();
    } else {
      _changed(plans: true);
    }
  }

  void _taggingChanged(Tagging tagging) {
    final before = _tagging;
    _tagging = tagging;
    // The first is no change: the first reading, which the studysets'
    // first list starts, reads the tagging after it.
    if (before != null && before != tagging) {
      _changed(plans: true);
    }
  }

  /// Reads again once changes settle: the plans too when [plans]; the
  /// progress alone otherwise, which nothing shows without an exam chosen.
  void _changed({required bool plans}) {
    if (plans) {
      _plansStale = true;
    } else if (_studyset?.content.exam == null) {
      return;
    }
    _waiting?.cancel();
    _waiting = Timer(settle, _refresh);
  }

  void _refresh() => unawaited(_reads.run());

  Future<void> _read() async {
    if (isClosed) {
      return;
    }
    final choice = _studyset?.content.exam;
    final known = _plansStale ? null : state.plans;
    _plansStale = false;
    final plans = known ?? await _coverage.plansOf(_studysetId);
    final plan = switch (choice) {
      final choice? =>
        plans.where((plan) => plan.id == choice.plan).firstOrNull,
      null => null,
    };
    final progress = plan == null
        ? null
        : await _coverage.progressOf(
            _studysetId,
            plan,
            reviews: _reviews,
            pathProgress: _pathProgress,
            pdfs: _pdfs,
          );
    if (!isClosed) {
      emit(
        ExamState(plans: plans, choice: choice, plan: plan, progress: progress),
      );
    }
  }

  /// What a plan may cover: the studyset's topics (each with how deep it
  /// sits) and the names of the tags its cards carry.
  Future<({List<({Studyset studyset, int depth})> topics, List<String> tags})>
  coverable() async => (
    topics: await _coverage.topicsOf(_studysetId),
    tags: await _coverage.tagNamesOf(_studysetId),
  );

  /// Prepares for the exam [planId] on [date]; none for null.
  Future<void> choose(String? planId, DateTime? date) async {
    final studyset = _studyset;
    if (studyset == null) {
      return;
    }
    await _studysets.updateContent(
      _studysetId,
      studyset.content.withExam(
        planId == null || date == null
            ? null
            : ExamChoice(
                plan: planId,
                date: DateTime(date.year, date.month, date.day),
              ),
      ),
    );
  }

  /// Keeps [plan] among the author's plans, in place of the one with its id.
  Future<void> savePlan(ExamPlan plan) async {
    final studyset = _studyset;
    if (studyset == null) {
      return;
    }
    final plans = studyset.content.examPlans;
    await _studysets.updateContent(
      _studysetId,
      studyset.content.withExamPlans(
        plans.any((each) => each.id == plan.id)
            ? [
                for (final each in plans)
                  if (each.id == plan.id) plan else each,
              ]
            : [...plans, plan],
      ),
    );
  }

  /// Removes the author's plan [planId], and the choice of it.
  Future<void> deletePlan(String planId) async {
    final studyset = _studyset;
    if (studyset == null) {
      return;
    }
    var content = studyset.content.withExamPlans([
      for (final plan in studyset.content.examPlans)
        if (plan.id != planId) plan,
    ]);
    if (content.exam?.plan == planId) {
      content = content.withExam(null);
    }
    await _studysets.updateContent(_studysetId, content);
  }

  @override
  Future<void> close() async {
    _waiting?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
