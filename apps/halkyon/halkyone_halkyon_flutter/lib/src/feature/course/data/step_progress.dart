import 'dart:async';

import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';

/// How far a studyset's step is (ADR 0079, D4): its focus's `cards`, and
/// how many of them are `learnt`, rated at least once since their last
/// fresh start.
typedef StepProgress = ({int cards, int learnt});

/// Works out the progress of a course's studyset steps, each on the cards
/// its Study button studies (D5): the studyset's, its topics' too where the
/// step takes them (those not archived, as a session leaves them out), and
/// of these those with the chapter's tag, found by its name once renamed;
/// every card where the tag is gone, as a session studies them all then.
class StepProgressReader({
  required final StudysetRepository studysets,
  required final CardRepository cards,
  required final TagRepository tags,
  required final ReviewRepository reviews,
  required final SettingsRepository settings,
}) {
  /// Fires whenever what the progress is worked out from may have changed.
  Stream<void> get changes => _merged([
    studysets.watchAll(),
    cards.changes,
    tags.watch(),
    reviews.changes,
    settings.watch(),
  ]);

  /// The progress of each studyset step of [course] whose studyset is
  /// there, by the step's id.
  Future<Map<String, StepProgress>> of(Course course) async {
    final all = await studysets.all();
    final present = {for (final studyset in all) studyset.id};
    final steps = [
      for (final step in course.steps)
        if (step.content.subject case final StudysetSubject subject
            when present.contains(subject.studysetId))
          (id: step.id, subject: subject),
    ];
    if (steps.isEmpty) {
      return const {};
    }
    final tagging = await tags.read();
    final focused = <String, List<Card>>{};
    for (final (:id, :subject) in steps) {
      final inFocus = await cards.cardsIn(
        subject.topics
            ? studiedIn(subject.studysetId, all)
            : [subject.studysetId],
      );
      final tagged = _withTag(subject, tagging);
      focused[id] = [
        for (final card in inFocus)
          if (tagged == null || tagged.contains(card.id)) card,
      ];
    }
    final schedules = await reviews.schedulesAsStudied([
      for (final cards in focused.values) ...cards,
    ], (await settings.read()).study);
    return {
      for (final MapEntry(key: id, value: cards) in focused.entries)
        id: (
          cards: cards.length,
          learnt: cards
              .where((card) => !(schedules[card.id]?.isNew ?? true))
              .length,
        ),
    };
  }

  /// The cards with the chapter's tag; null for every card: a step without
  /// a chapter, or one whose tag is gone.
  static Set<String>? _withTag(StudysetSubject subject, Tagging tagging) {
    final tag = subject.tag;
    if (tag == null) {
      return null;
    }
    final ids = tagging.idsOf([tag]);
    return ids.isEmpty
        ? null
        : {for (final id in ids) ...tagging.cardsWith(id)};
  }

  static Stream<void> _merged(List<Stream<Object?>> streams) {
    late final StreamController<void> controller;
    final subscriptions = <StreamSubscription<Object?>>[];
    controller = StreamController<void>(
      onListen: () {
        for (final stream in streams) {
          subscriptions.add(
            stream.listen(
              (_) => controller.add(null),
              // A failed read is no change; the next one tells.
              onError: (Object _) {},
            ),
          );
        }
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }
}
