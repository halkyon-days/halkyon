import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_progress.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';

/// What exam plans cover in a studyset (decided 2026-10-14), read from the
/// person's repositories: the studysets a plan takes whole (each with
/// everything it studies inside), and the cards and learning paths of the
/// plan's tags anywhere in the studyset (paths since 2026-10-17). The study session reads the cards alone ([cardsOf]),
/// the study plan everything ([progressOf]).
class ExamCoverage({
  required final StudysetRepository _studysets,
  required final CardRepository _cards,
  required final TagRepository _tags,
  required final LearningPathRepository _paths,
}) {
  /// The plans the studyset [studysetId] offers: its author's, then those
  /// offered from the level tags its cards carry ([automaticExamPlans]).
  Future<List<ExamPlan>> plansOf(String studysetId) async {
    final all = await _studysets.all();
    final studyset = all.where((each) => each.id == studysetId).firstOrNull;
    if (studyset == null) {
      return const [];
    }
    return [
      ...studyset.content.examPlans,
      ...automaticExamPlans(await tagNamesOf(studysetId)),
    ];
  }

  /// The names of the tags the cards and learning paths the studyset
  /// [studysetId] studies carry, in alphabetical order.
  Future<List<String>> tagNamesOf(String studysetId) async {
    final all = await _studysets.all();
    final tagging = await _tags.read();
    final names = <String>{};
    for (final id in studiedIn(studysetId, all)) {
      for (final card in await _cards.cardsOf(id)) {
        names.addAll([for (final tag in tagging.of(card.id)) tag.name]);
      }
    }
    for (final id in studiedIn(studysetId, all)) {
      for (final path in await _paths.pathsOf(id)) {
        names.addAll([for (final tag in tagging.ofPath(path.id)) tag.name]);
      }
    }
    return names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  /// The topics a plan of the studyset [studysetId] may take whole: the
  /// studysets inside it (not deleted), in tree order, each with how deep
  /// it sits below it (1 for its children).
  Future<List<({Studyset studyset, int depth})>> topicsOf(
    String studysetId,
  ) async {
    final all = notDeleted(await _studysets.all());
    final topics = <({Studyset studyset, int depth})>[];
    final seen = {studysetId};
    void visit(String id, int depth) {
      for (final child in childrenOf(id, all)) {
        if (seen.add(child.id)) {
          topics.add((studyset: child, depth: depth));
          visit(child.id, depth + 1);
        }
      }
    }

    visit(studysetId, 1);
    return topics;
  }

  /// The plan [planId] of the studyset [studysetId]; null for one it no
  /// longer offers.
  Future<ExamPlan?> planOf(String studysetId, String planId) async => [
    for (final plan in await plansOf(studysetId))
      if (plan.id == planId) plan,
  ].firstOrNull;

  /// The studysets [plan] takes whole within [studysetId], each with what
  /// it studies inside (archived ones rest).
  Future<Set<String>> studysetsOf(String studysetId, ExamPlan plan) async {
    final all = await _studysets.all();
    final inside = subtreeOf(studysetId, all).toSet();
    return {
      for (final topic in plan.topics)
        if (inside.contains(topic)) ...studiedIn(topic, all),
    };
  }

  /// The cards [plan] covers in the studyset [studysetId], each with the
  /// studyset it is in, each studyset's in its order: those of the
  /// studysets it takes whole, and those of its tags anywhere the studyset
  /// studies.
  Future<List<({String studysetId, Card card})>> cardsOf(
    String studysetId,
    ExamPlan plan,
  ) async {
    final all = await _studysets.all();
    final whole = await studysetsOf(studysetId, plan);
    final tagging = await _tags.read();
    final tagged = <String>{
      for (final name in plan.tags)
        if (tagging.named(name) case final tag?) ...tagging.cardsWith(tag.id),
    };
    return [
      for (final id in studiedIn(studysetId, all))
        for (final card in await _cards.cardsOf(id))
          if (whole.contains(id) || tagged.contains(card.id))
            (studysetId: id, card: card),
    ];
  }

  /// How far the person has come with what [plan] covers in [studysetId]:
  /// its cards by [reviews], the steps of its learning paths (those of the
  /// studysets it takes whole, and those of its tags anywhere the studyset
  /// studies) by [pathProgress], its PDFs' pages by how far each was read.
  Future<ExamProgress> progressOf(
    String studysetId,
    ExamPlan plan, {
    required ReviewRepository reviews,
    required PathProgressRepository pathProgress,
    required PdfSourceRepository pdfs,
  }) async {
    final cards = [
      for (final (studysetId: _, :card) in await cardsOf(studysetId, plan))
        card,
    ];
    final schedules = await reviews.schedulesOf([
      for (final card in cards) card.id,
    ]);
    final newCards = cards
        .where((card) => schedules[card.id]?.isNew ?? true)
        .length;
    final now = clock.now();
    final startOfToday = startOfLocalDay(now);
    final startedToday = cards
        .where(
          (card) =>
              schedules[card.id]?.firstReviewedAt?.isBefore(startOfToday) ==
              false,
        )
        .length;
    final due = cards.where((card) {
      final schedule = schedules[card.id];
      return !(schedule?.isNew ?? true) &&
          !schedule!.due!.isAfter(now) &&
          !card.isBuried(startOfToday);
    }).length;
    final all = await _studysets.all();
    final whole = await studysetsOf(studysetId, plan);
    final tagging = await _tags.read();
    final taggedPaths = <String>{
      for (final name in plan.tags)
        if (tagging.named(name) case final tag?) ...tagging.pathsWith(tag.id),
    };
    var steps = 0;
    var stepsDone = 0;
    var pages = 0;
    var pagesRead = 0;
    for (final id in studiedIn(studysetId, all)) {
      for (final path in await _paths.pathsOf(id)) {
        if (!whole.contains(id) && !taggedPaths.contains(path.id)) {
          continue;
        }
        final pathSteps = await _paths.stepsOf(path.id);
        final progress = await pathProgress.of({
          for (final step in pathSteps) step.id: step.kind,
        });
        steps += pathSteps.length;
        stepsDone += pathSteps
            .where((step) => progress[step.id]?.done ?? false)
            .length;
      }
      if (!whole.contains(id)) {
        continue;
      }
      final sources = await pdfs.sourcesOf(id);
      final furthest = await pdfs.furthestPages(
        pdfIds: {for (final source in sources) source.id},
      );
      for (final source in sources) {
        final count = source.content.pageCount ?? 0;
        pages += count;
        pagesRead += (furthest[source.id] ?? 0).clamp(0, count);
      }
    }
    return (
      cards: cards.length,
      newCards: newCards,
      startedToday: startedToday,
      due: due,
      steps: steps,
      stepsDone: stepsDone,
      pages: pages,
      pagesRead: pagesRead,
    );
  }
}
