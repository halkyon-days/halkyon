import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';

/// The shelves of the library (ADR 0041, D8, decided by the developer, 10
/// Nov 2026, as Vaia's), in the order they show. The favourites' shelf
/// went to Home on 17 Nov 2026 and came back on 21 Nov, the developer's,
/// Home keeping its own too.
enum LibraryShelf() {
  /// The favourites, however long ago they were used; on no other shelf.
  /// Its name, kept among the folded shelves, is the one it had before.
  starred,

  /// Studied or changed in the last 7 days.
  lastWeek,

  /// Within the last 30 days, before those.
  lastMonth,

  /// Before.
  older,
}

/// What stands on the library's shelves: a studyset, or a course among them
/// (ADR 0079, A6, the developer's, 19 Dec 2026).
sealed class const LibraryItem() with Equatable {
  String get id;
  String get title;
  String? get secondaryTitle;

  /// Whether it is on the favourites' shelf.
  bool get isStarred;

  /// Whether the person archived it.
  bool get isArchived;

  /// When it was last used, given every studyset's [progress]; null where
  /// nothing says.
  DateTime? lastUsed(Map<String, StudyProgress> progress);
}

/// A studyset on the library's shelves.
final class const LibraryStudyset(final Studyset studyset) extends LibraryItem {
  @override
  String get id => studyset.id;
  @override
  String get title => studyset.content.title;
  @override
  String? get secondaryTitle => studyset.content.secondaryTitle;
  @override
  bool get isStarred => studyset.isStarred;
  @override
  bool get isArchived => studyset.isArchived;

  @override
  DateTime? lastUsed(Map<String, StudyProgress> progress) =>
      lastUsedOf(studyset, progress[studyset.id]);

  @override
  List<Object?> get props => [studyset];
}

/// A course on the library's shelves; never a favourite.
final class const LibraryCourse(final Course course) extends LibraryItem {
  @override
  String get id => course.id;
  @override
  String get title => course.content.title;
  @override
  String? get secondaryTitle => course.content.secondaryTitle;
  @override
  bool get isStarred => false;
  @override
  bool get isArchived => course.isArchived;

  @override
  DateTime? lastUsed(Map<String, StudyProgress> progress) =>
      lastActivityOf(course, progress);

  @override
  List<Object?> get props => [course];
}

DateTime? _latest(Iterable<DateTime?> times) {
  DateTime? latest;
  for (final at in times) {
    if (at != null && (latest == null || at.isAfter(latest))) {
      latest = at;
    }
  }
  return latest;
}

/// When [studyset] was last used: the later of when a card in it was last
/// rated ([StudyProgress.lastStudied]) and when it last changed itself;
/// for one from before changes were recorded, when it was made, as its
/// UUID v7 says. Null where nothing says.
DateTime? lastUsedOf(Studyset studyset, StudyProgress? progress) => _latest([
  progress?.lastStudied,
  studyset.updatedAt ?? uuidV7Time(studyset.id),
]);

/// When something last happened in [course] (ADR 0079, A6): the latest of
/// when it was made and when its newest step was added, as their UUID v7s
/// say, the last day a step was marked done, from its midnight, and when a
/// studyset its steps name was last studied, in the course or not, by every
/// studyset's [progress]. Null where nothing says.
DateTime? lastActivityOf(Course course, Map<String, StudyProgress> progress) =>
    _latest([
      uuidV7Time(course.id),
      for (final step in course.steps) ...[
        uuidV7Time(step.id),
        step.content.done,
        if (step.content.subject case StudysetSubject(:final studysetId))
          progress[studysetId]?.lastStudied,
      ],
    ]);

/// [items], the most recently used first; those nothing is known of last,
/// the newest of them first, as ids are time-ordered.
List<LibraryItem> mostRecentFirst(
  List<LibraryItem> items,
  Map<String, StudyProgress> progress,
) {
  final used = {for (final item in items) item.id: item.lastUsed(progress)};
  return [...items]..sort(
    (a, b) => switch ((used[a.id], used[b.id])) {
      (final a?, final b?) when !a.isAtSameMomentAs(b) => b.compareTo(a),
      (_?, null) => -1,
      (null, _?) => 1,
      _ => b.id.compareTo(a.id),
    },
  );
}

/// [items] on their shelves at [now], each shelf's most recently used
/// first; a shelf without any is left out.
Map<LibraryShelf, List<LibraryItem>> shelvesOf(
  List<LibraryItem> items, {
  required Map<String, StudyProgress> progress,
  required DateTime now,
}) {
  LibraryShelf shelfOf(LibraryItem item) {
    if (item.isStarred) {
      return LibraryShelf.starred;
    }
    final age = switch (item.lastUsed(progress)) {
      final at? => now.difference(at),
      null => null,
    };
    return switch (age) {
      final age? when age < const Duration(days: 7) => LibraryShelf.lastWeek,
      final age? when age < const Duration(days: 30) => LibraryShelf.lastMonth,
      _ => LibraryShelf.older,
    };
  }

  final shelves = <LibraryShelf, List<LibraryItem>>{};
  for (final item in mostRecentFirst(items, progress)) {
    (shelves[shelfOf(item)] ??= []).add(item);
  }
  return {
    for (final shelf in LibraryShelf.values) shelf: ?shelves[shelf],
  };
}

/// The subject [studyset] counts under in the library: its own, or
/// [Subject.other] for none or one this app doesn't know.
Subject librarySubjectOf(Studyset studyset) =>
    Subject.byId(studyset.content.subject) ?? Subject.other;

/// Whether [studyset] is listed when the library is narrowed to [subject].
bool filedUnder(Studyset studyset, Subject subject) =>
    librarySubjectOf(studyset) == subject;

/// Whether [course] is listed when the library is narrowed to [subject]: a
/// studyset one of its steps names, among [all] the person's by their ids, is
/// filed under it. One naming none has no subject, so it is under none.
bool courseFiledUnder(
  Course course,
  Subject subject,
  Map<String, Studyset> all,
) {
  final studysets = [...all.values];
  return course.steps.any(
    (step) => switch (step.content.subject) {
      StudysetSubject(:final studysetId) when all.containsKey(studysetId) =>
        (subjectOf(studysetId, studysets) ?? Subject.other) == subject,
      _ => false,
    },
  );
}

/// The subjects [studysets] are filed under, each once, in [Subject]'s
/// order: what the library's dropdown offers.
List<Subject> subjectsInUse(List<Studyset> studysets) {
  final used = {for (final studyset in studysets) librarySubjectOf(studyset)};
  return [
    for (final subject in Subject.values)
      if (used.contains(subject)) subject,
  ];
}

/// Whose studysets the library shows (the developer's: tabs on 16 Nov
/// 2026, a dropdown beside the subjects' in one list on 17 Nov, as Vaia's
/// row), in the order offered, each kept on the device by its name.
enum LibrarySets() {
  /// Every studyset, the person's and those saved.
  all,

  /// What the person made, shared with others or not.
  yours,

  /// Copies of studysets from Explore, and those others shared with them.
  saved;

  /// The sets named [name], else all.
  static LibrarySets named(String? name) => values.firstWhere(
    (sets) => sets.name == name,
    orElse: () => all,
  );

  /// Whether [studyset] is among these sets ([othersOwn] as for
  /// [librarySetsOf]).
  bool holds(Studyset studyset, Set<String> othersOwn) =>
      this == all || librarySetsOf(studyset, othersOwn) == this;

  /// Whether [course] is among these sets: the person's own by you, one
  /// shared with them saved.
  bool holdsCourse(Course course) =>
      this == all || (course.owned ? yours : saved) == this;
}

/// What the library lists (the developer's, 19 Dec 2026): a switch at its
/// top, in the order offered, each kept on the device by its name.
enum LibraryKind() {
  all,
  studysets,
  courses;

  /// The kind named [name], else all.
  static LibraryKind named(String? name) => values.firstWhere(
    (kind) => kind.name == name,
    orElse: () => all,
  );
}

/// Whose [studyset] is: saved for a copy of a published studyset and for
/// one in a space someone else owns ([othersOwn], as the instance last
/// said), the person's otherwise.
LibrarySets librarySetsOf(Studyset studyset, Set<String> othersOwn) =>
    studyset.content.published != null || othersOwn.contains(studyset.sharedIn)
    ? LibrarySets.saved
    : LibrarySets.yours;
