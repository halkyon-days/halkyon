import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show SharedSpaceGateway, SpaceRole;
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_content/halkyone_content.dart' show joinTokenOf;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/course_studyset_offer.dart';

/// Sharing a course offers to let its members into the studysets of its
/// steps that the person owns (ADR 0079, A5; the developer's, 18 Dec 2026:
/// by @handle invitations, each with their role in the course). The person
/// is Ada; Bob and Kim have handles, Eve has none.
void main() {
  late FakeSharedSpaceServer server;
  late SharedSpaceGateway ada;
  late String courseSpace;
  late String goSpace;
  late String theirSpace;
  late List<Studyset> studysets;

  Studyset studyset(String id, {String? space, String? parent}) => Studyset(
    id: id,
    parentId: parent,
    content: StudysetContent(title: id, description: RichContent.empty()),
    sharedIn: space,
  );

  /// [person], who has no handle, in [space] of [owner] by its link.
  Future<void> joinsByLink(String person, String space, String owner) async {
    final link = await server.as(owner).setJoinLink(space, on: true);
    await server.as(person).joinByLink(joinTokenOf(link!)!);
  }

  CourseStudysetOffers offers() =>
      SharedCourseStudysetOffers(ada, () async => studysets);

  Course course({
    bool owned = true,
    bool shared = true,
    List<String> steps = const ['Go', 'Go', 'Channels', 'Theirs', 'Private'],
  }) => Course(
    id: 'c1',
    content: CourseContent(title: 'Cloud', description: RichContent.empty()),
    space: courseSpace,
    owned: owned,
    shared: shared,
    steps: [
      for (final (i, studyset) in steps.indexed)
        CourseStep(
          id: 's$i',
          courseId: 'c1',
          position: 'a$i',
          content: StepContent(subject: StudysetSubject(studysetId: studyset)),
        ),
      CourseStep(
        id: 'own',
        courseId: 'c1',
        position: 'a9',
        content: StepContent(
          subject: OwnSubject(title: 'Exam', description: RichContent.empty()),
        ),
      ),
    ],
  );

  setUp(() async {
    server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('ada', handle: 'ada')
      ..addPerson('bob', handle: 'bob')
      ..addPerson('kim', handle: 'kim');
    ada = server.as('ada');
    courseSpace = await ada.create('course');
    goSpace = await ada.create('studyset');
    // the person is in Eve's studyset, which isn't theirs to share
    theirSpace = await server.as('eve').create('studyset');
    await joinsByLink('ada', theirSpace, 'eve');
    studysets = [
      studyset('Go', space: goSpace),
      studyset('Channels', space: goSpace, parent: 'Go'),
      studyset('Theirs', space: theirSpace),
      studyset('Private'),
    ];

    await ada.invite(courseSpace, 'bob', SpaceRole.editor);
    await ada.invite(courseSpace, 'kim', SpaceRole.viewer);
    // Kim is in Go already
    await ada.invite(goSpace, 'kim', SpaceRole.viewer);
    await server.joinAll('bob');
    await server.joinAll('kim');
    await joinsByLink('eve', courseSpace, 'ada');
  });

  test("names the person's own shared studysets of its steps, once a space, "
      "and the course's members missing there, each with their role; "
      "another's studyset, one not shared and those in already are left "
      'out', () async {
    final offer = (await offers().of(course()))!;

    expect(offer.studysets, [(space: goSpace, name: 'Go')]);
    expect(
      [for (final p in offer.people) (p.handle, p.role)],
      [('bob', SpaceRole.editor), (null, SpaceRole.viewer)],
    );
    expect(offer.invitable, hasLength(1), reason: 'Eve has no handle');
  });

  test('a topic stands for the studyset it is in, by whose name its members '
      'know it', () async {
    final offer = (await offers().of(course(steps: ['Channels'])))!;

    expect(offer.studysets, [(space: goSpace, name: 'Go')]);
  });

  test('invites each member with a handle to each studyset chosen, with '
      'their role; one without a handle is not invited', () async {
    final offer = (await offers().of(course()))!;

    await offers().invite(offer, {goSpace});

    expect(
      [
        for (final member in await ada.members(goSpace))
          if (member.invited) (member.handle, member.role),
      ],
      [('bob', SpaceRole.editor)],
    );
  });

  test('invites no one where nothing was chosen', () async {
    await offers().invite((await offers().of(course()))!, const {});

    expect((await ada.members(goSpace)).any((m) => m.invited), isFalse);
  });

  test('nothing is offered for a course someone else owns, one not shared, '
      'nor where everyone who can be invited is in or invited', () async {
    expect(await offers().of(course(owned: false)), isNull);
    expect(await offers().of(course(shared: false)), isNull);

    await offers().invite((await offers().of(course()))!, {goSpace});
    expect(await offers().of(course()), isNull);
  });

  test('nothing is offered where no one else is in the course: those only '
      'invited wait to join it first', () async {
    final alone = await ada.create('course');
    await ada.invite(alone, 'bob', SpaceRole.editor);

    expect(
      await offers().of(
        Course(
          id: 'c2',
          content: course().content,
          space: alone,
          shared: true,
          steps: course().steps,
        ),
      ),
      isNull,
    );
  });
}
