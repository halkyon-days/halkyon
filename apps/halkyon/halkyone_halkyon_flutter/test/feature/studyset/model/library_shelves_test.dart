import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/model/library_shelves.dart'
    hide shelvesOf;
import 'package:halkyone_halkyon_flutter/src/feature/studyset/model/library_shelves.dart'
    as shelves_of
    show shelvesOf;

/// The library as Vaia's (ADR 0041, D8, the developer's decisions of 10 Nov
/// 2026): the favourites first, on a shelf of their own (back on 21 Nov
/// 2026, the developer's, beside Home's), then by when each was last
/// studied or changed, in the last 7 days, the last month and before;
/// narrowed to a subject.
void main() {
  final now = DateTime.utc(2026, 11, 10, 12);

  Studyset studyset(
    String id, {
    DateTime? updatedAt,
    bool starred = false,
    String? subject,
  }) => Studyset(
    id: id,
    content: StudysetContent(
      title: id,
      description: RichContent.empty(),
      subject: subject,
    ),
    updatedAt: updatedAt,
    starredAt: starred ? DateTime.utc(2026) : null,
  );

  Map<LibraryShelf, List<LibraryItem>> shelvesOf(
    List<Studyset> studysets, {
    required Map<String, StudyProgress> progress,
    required DateTime now,
    List<Course> courses = const [],
  }) => shelves_of.shelvesOf(
    [
      for (final studyset in studysets) LibraryStudyset(studyset),
      for (final course in courses) LibraryCourse(course),
    ],
    progress: progress,
    now: now,
  );

  StudyProgress studied(DateTime at) => StudyProgress(
    cards: 1,
    due: 0,
    reviewsDue: 0,
    mature: 0,
    lastStudied: at,
  );

  test('shelves by the later of the last rating and the last change, the '
      'most recent first in each shelf', () {
    final shelves = shelvesOf(
      [
        studyset('changed-today', updatedAt: now),
        studyset('studied-3-days-ago', updatedAt: DateTime.utc(2026, 1, 2)),
        studyset('changed-2-weeks-ago', updatedAt: DateTime.utc(2026, 10, 27)),
        studyset('old', updatedAt: DateTime.utc(2026, 1, 2)),
        studyset('yesterday', updatedAt: now.subtract(const Duration(days: 1))),
      ],
      progress: {
        'studied-3-days-ago': studied(now.subtract(const Duration(days: 3))),
        'old': studied(DateTime.utc(2026, 2)),
      },
      now: now,
    );

    List<String> ids(LibraryShelf shelf) => [
      for (final studyset in shelves[shelf] ?? const <LibraryItem>[])
        studyset.id,
    ];
    expect(ids(LibraryShelf.lastWeek), [
      'changed-today',
      'yesterday',
      'studied-3-days-ago',
    ]);
    expect(ids(LibraryShelf.lastMonth), ['changed-2-weeks-ago']);
    expect(ids(LibraryShelf.older), ['old']);
  });

  test('the favourites on a shelf of their own, first, however long ago '
      'they were used, the most recent first, and on no other shelf '
      "(the developer's, 21 Nov 2026)", () {
    final shelves = shelvesOf(
      [
        studyset('recent', updatedAt: now),
        studyset('starred-old', updatedAt: DateTime.utc(2025), starred: true),
        studyset('starred-new', updatedAt: now, starred: true),
      ],
      progress: const {},
      now: now,
    );

    expect(shelves.keys, [LibraryShelf.starred, LibraryShelf.lastWeek]);
    expect(
      [
        for (final studyset in shelves[LibraryShelf.starred]!) studyset.id,
      ],
      ['starred-new', 'starred-old'],
    );
    expect(shelves[LibraryShelf.lastWeek]!.single.id, 'recent');
  });

  test("the favourites' shelf keeps the name a fold was kept by before it "
      'went, so a shelf folded then is folded again', () {
    expect(LibraryShelf.starred.name, 'starred');
  });

  test('a studyset from before changes were recorded counts from when it '
      'was made, its UUID v7 saying when', () {
    final shelves = shelvesOf(
      [
        // Made at 2026-11-08 00:00 UTC.
        studyset('01a1b874-6c00-7000-8000-000000000000'),
        studyset('not-a-uuid'),
      ],
      progress: const {},
      now: now,
    );

    expect(shelves[LibraryShelf.lastWeek]!.single.id, startsWith('01a1'));
    expect(shelves[LibraryShelf.older]!.single.id, 'not-a-uuid');
  });

  test("the subjects in use, in the list's order; one without a subject, "
      'or one this app does not know, counts as Other', () {
    final studysets = [
      studyset('rust', subject: 'software-engineering'),
      studyset('japanese', subject: 'languages'),
      studyset('notes'),
      studyset('origami', subject: 'paper-folding'),
      studyset('korean', subject: 'languages'),
    ];

    expect(subjectsInUse(studysets), [
      Subject.softwareEngineering,
      Subject.languages,
      Subject.other,
    ]);
    expect(
      [
        for (final studyset in studysets)
          if (filedUnder(studyset, Subject.other)) studyset.id,
      ],
      ['notes', 'origami'],
    );
    expect(filedUnder(studysets.first, Subject.softwareEngineering), isTrue);
    expect(filedUnder(studysets.first, Subject.languages), isFalse);
  });

  test('Saved holds copies and what others own; By you the rest, '
      "shared or not (the developer's, 16 Nov 2026)", () {
    final copy = Studyset(
      id: 'copy',
      content: StudysetContent(
        title: 'Copy',
        description: RichContent.empty(),
        published: const PublishedRef(publication: 'p', item: 'i', version: 1),
      ),
    );
    final alices = Studyset(
      id: 'alices',
      content: StudysetContent(title: 'A', description: RichContent.empty()),
      sharedIn: 'alice',
    );
    final shared = Studyset(
      id: 'shared',
      content: StudysetContent(title: 'S', description: RichContent.empty()),
      sharedIn: 'own',
    );
    const othersOwn = {'alice'};

    expect(librarySetsOf(studyset('mine'), othersOwn), LibrarySets.yours);
    expect(librarySetsOf(shared, othersOwn), LibrarySets.yours);
    expect(librarySetsOf(copy, othersOwn), LibrarySets.saved);
    expect(librarySetsOf(alices, othersOwn), LibrarySets.saved);
    expect(LibrarySets.named('saved'), LibrarySets.saved);
    expect(LibrarySets.named(null), LibrarySets.all);
    expect(LibrarySets.named('gone'), LibrarySets.all);
    expect(LibrarySets.all.holds(copy, othersOwn), isTrue);
    expect(LibrarySets.all.holds(studyset('mine'), othersOwn), isTrue);
    expect(LibrarySets.yours.holds(copy, othersOwn), isFalse);
    expect(LibrarySets.saved.holds(shared, othersOwn), isFalse);
    expect(LibrarySets.saved.holds(alices, othersOwn), isTrue);
  });

  group("a course among the studysets (ADR 0079, A6, the developer's, 19 Dec "
      '2026)', () {
    /// A UUID v7 made at [at], told apart by [n].
    String madeAt(DateTime at, [int n = 0]) {
      final ms = at.millisecondsSinceEpoch.toRadixString(16).padLeft(12, '0');
      return '${ms.substring(0, 8)}-${ms.substring(8)}-7000-8000-'
          '${n.toString().padLeft(12, '0')}';
    }

    final january = DateTime.utc(2026);

    CourseStep step({
      DateTime? added,
      DateTime? done,
      String? studysetId,
      int n = 1,
    }) => CourseStep(
      id: madeAt(added ?? january, n),
      courseId: 'c',
      position: 'a$n',
      content: StepContent(
        subject: studysetId == null
            ? OwnSubject(title: 'Exam', description: RichContent.empty())
            : StudysetSubject(studysetId: studysetId),
        done: done,
      ),
    );

    Course course({
      DateTime? made,
      List<CourseStep> steps = const [],
      bool owned = true,
      DateTime? starredAt,
    }) => Course(
      id: madeAt(made ?? january),
      content: CourseContent(title: 'C', description: RichContent.empty()),
      steps: steps,
      owned: owned,
      starredAt: starredAt,
    );

    test('its last activity is the latest of its making, its newest step, '
        'its last step done and the last study of a studyset it names', () {
      expect(lastActivityOf(course(), const {}), january);

      final added = DateTime.utc(2026, 10, 3, 8);
      final steps = [step(added: added, studysetId: 'go'), step(n: 2)];
      expect(lastActivityOf(course(steps: steps), const {}), added);

      final day = DateTime(2026, 10, 20);
      expect(
        lastActivityOf(
          course(
            steps: [
              ...steps,
              step(n: 3, done: day),
              step(n: 4, done: DateTime(2026, 10, 5)),
            ],
          ),
          const {},
        ),
        day,
      );

      final at = now.subtract(const Duration(days: 2));
      expect(
        lastActivityOf(course(steps: steps), {
          'go': studied(at),
          'elsewhere': studied(now),
        }),
        at,
        reason: "a studyset it doesn't name counts nothing",
      );
    });

    test('it stands on the shelves by it, among the studysets, and never on '
        "the favourites', though it was one before", () {
      final shelves = shelvesOf(
        [
          studyset('today', updatedAt: now),
          studyset(
            'four-days',
            updatedAt: now.subtract(const Duration(days: 4)),
          ),
        ],
        courses: [
          course(
            steps: [step(studysetId: 'go')],
            starredAt: now,
          ),
        ],
        progress: {
          'go': studied(now.subtract(const Duration(days: 2))),
        },
        now: now,
      );
      expect(shelves.keys, [LibraryShelf.lastWeek]);
      expect(
        [for (final item in shelves[LibraryShelf.lastWeek]!) item.title],
        ['today', 'C', 'four-days'],
      );
    });

    test("it is under the subjects of its steps' studysets, a topic under "
        "its top's, and under none without any or with one gone", () {
      final all = {
        for (final each in [
          studyset('go', subject: 'software-engineering'),
          studyset('notes'),
          Studyset(
            id: 'kana',
            parentId: 'japanese',
            content: StudysetContent(
              title: 'Kana',
              description: RichContent.empty(),
            ),
          ),
          studyset('japanese', subject: 'languages'),
        ])
          each.id: each,
      };
      bool under(Subject subject, List<CourseStep> steps) =>
          courseFiledUnder(course(steps: steps), subject, all);

      final go = [step(studysetId: 'go'), step(n: 2)];
      expect(under(Subject.softwareEngineering, go), isTrue);
      expect(under(Subject.languages, go), isFalse);
      expect(under(Subject.languages, [step(studysetId: 'kana')]), isTrue);
      expect(under(Subject.other, [step(studysetId: 'notes')]), isTrue);
      expect(under(Subject.other, [step()]), isFalse);
      expect(under(Subject.other, [step(studysetId: 'gone')]), isFalse);
    });

    test("By you holds the person's own, Saved those shared with them", () {
      expect(LibrarySets.yours.holdsCourse(course()), isTrue);
      expect(LibrarySets.saved.holdsCourse(course()), isFalse);
      expect(LibrarySets.yours.holdsCourse(course(owned: false)), isFalse);
      expect(LibrarySets.saved.holdsCourse(course(owned: false)), isTrue);
      expect(LibrarySets.all.holdsCourse(course(owned: false)), isTrue);
    });

    test('what the library lists is read by its name, all without one', () {
      expect(LibraryKind.named('courses'), LibraryKind.courses);
      expect(LibraryKind.named(null), LibraryKind.all);
      expect(LibraryKind.named('gone'), LibraryKind.all);
    });
  });
}
