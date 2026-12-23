import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/bloc/courses_cubit.dart';

import '../../../support/eventually.dart';

void main() {
  late FakeCourseGateway gateway;
  late CourseRepository courses;
  late StudysetRepository studysets;

  setUp(() {
    gateway = FakeCourseGateway();
    courses = CourseRepository(gateway);
    studysets = StudysetRepository(FakeStudysetGateway());
  });

  tearDown(() async {
    await courses.dispose();
    await studysets.dispose();
  });

  test('the courses, and the studysets their steps name', () async {
    final go = await studysets.create(
      StudysetContent(title: 'Go', description: RichContent.empty()),
    );
    final course = await courses.create(
      CourseContent(title: 'Cloud', description: RichContent.empty()),
    );
    await courses.addStep(course, StudysetSubject(studysetId: go));
    final cubit = CoursesCubit(courses, studysets);
    addTearDown(cubit.close);

    await eventually(() => cubit.state.courses != null);
    expect(cubit.state.courses!.single.steps, hasLength(1));
    expect(cubit.state.studysets[go]?.content.title, 'Go');

    await courses.create(
      CourseContent(title: 'Flutter', description: RichContent.empty()),
    );
    await eventually(() => cubit.state.courses!.length == 2);
  });

  test("courses that can't be read say so", () async {
    gateway.failReads = Exception('unreadable');
    final cubit = CoursesCubit(courses, studysets);
    addTearDown(cubit.close);

    await eventually(() => cubit.state.failed);
    expect(cubit.state.courses, isNull);
  });
}
