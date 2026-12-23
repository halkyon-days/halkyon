import 'package:equatable/equatable.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show SharedSpaceGateway, SpaceRole;
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';

/// What a studyset holds, the topics inside it and theirs counted: what is
/// lost with it.
final class const StudysetHoldings({
  final int topics = 0,
  final int cards = 0,
  final int notes = 0,
  final int paths = 0,
  final int files = 0,

  /// Practice scenarios and environments, due today or not.
  final int practice = 0,
}) with Equatable {
  /// Whether nothing is in it.
  bool get isEmpty => topics + cards + notes + paths + files + practice == 0;

  @override
  List<Object?> get props => [topics, cards, notes, paths, files, practice];
}

/// A studyset chosen to be deleted, with what it holds.
typedef StudysetToDelete = ({Studyset studyset, StudysetHoldings holds});

/// Several studysets chosen to be deleted at once, by what deleting does to
/// each (the developer's, 20 Dec 2026): one of the person's own waits in
/// Recently deleted ([recoverable]); a shared one they own goes for every
/// member, for good, as its Share sheet deletes it ([forEveryone]); one
/// somebody else owns isn't theirs to delete, so it stays ([notTheirs]).
/// In each, those that hold something come first.
final class const StudysetsToDelete({
  required final List<StudysetToDelete> recoverable,
  required final List<StudysetToDelete> forEveryone,
  required final List<StudysetToDelete> notTheirs,
}) {
  /// How many are deleted.
  int get count => recoverable.length + forEveryone.length;

  /// How many of those hold something.
  int get notEmpty => [
    ...recoverable,
    ...forEveryone,
  ].where((each) => !each.holds.isEmpty).length;
}

/// Reads what deleting the top studysets [chosen] (their ids) would do and
/// lose. Those gone meanwhile are left out. What they hold is read anew, and
/// never counted lower than the library shows it ([progress]): a studyset
/// whose space is still loading must not pass for an empty one. Who owns a
/// shared one is the instance's to say ([spaces]): a space it doesn't list
/// isn't taken for the person's, and where it can't be asked this fails.
Future<StudysetsToDelete> studysetsToDelete(
  Set<String> chosen, {
  required StudysetRepository studysets,
  required CardRepository cards,
  required NoteRepository notes,
  required LearningPathRepository paths,
  required PdfSourceRepository pdfs,
  required PracticeRepository practice,
  required Map<String, StudyProgress> progress,
  required SharedSpaceGateway spaces,
}) async {
  // With those deleted: a topic waiting in Recently deleted goes for good
  // with the studyset it was in.
  final all = await studysets.withDeleted();
  final top = [
    for (final studyset in notDeleted(all))
      if (chosen.contains(studyset.id)) studyset,
  ];
  final owned = {
    if (top.any((studyset) => studyset.isShared))
      for (final space in await spaces.mine())
        if (space.role == SpaceRole.owner) space.id,
  };
  final cardsIn = <String, int>{};
  for (final card in await cards.allCards()) {
    cardsIn.update(card.studysetId, (n) => n + 1, ifAbsent: () => 1);
  }
  final notesIn = await notes.countsByStudyset();
  final pathsIn = await paths.countsByStudyset();
  final filesIn = await pdfs.countsByStudyset();
  final scenariosIn = await practice.scenarioCountsByStudyset();

  Future<StudysetHoldings> holdingsOf(Studyset studyset) async {
    final subtree = subtreeOf(studyset.id, all);
    final shown = progress[studyset.id];
    int most(Map<String, int> counts, int? shown) {
      final read = subtree.fold(0, (sum, id) => sum + (counts[id] ?? 0));
      return shown != null && shown > read ? shown : read;
    }

    var environments = 0;
    for (final id in subtree) {
      environments += (await practice.environmentsOf(id)).length;
    }
    return StudysetHoldings(
      topics: subtree.length - 1,
      cards: most(cardsIn, shown?.cards),
      notes: most(notesIn, shown?.notes),
      paths: most(pathsIn, shown?.paths),
      files: most(filesIn, shown?.files),
      practice: most(scenariosIn, shown?.practice) + environments,
    );
  }

  final each = [
    for (final studyset in top)
      (studyset: studyset, holds: await holdingsOf(studyset)),
  ];
  List<StudysetToDelete> where(bool Function(Studyset studyset) test) {
    final matching = [
      for (final one in each)
        if (test(one.studyset)) one,
    ];
    return [
      ...matching.where((one) => !one.holds.isEmpty),
      ...matching.where((one) => one.holds.isEmpty),
    ];
  }

  return StudysetsToDelete(
    recoverable: where((studyset) => !studyset.isShared),
    forEveryone: where((studyset) => owned.contains(studyset.sharedIn)),
    notTheirs: where(
      (studyset) => studyset.isShared && !owned.contains(studyset.sharedIn),
    ),
  );
}
