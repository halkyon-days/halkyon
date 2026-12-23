import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Home's Today's practice (ADR 0082, D6).
void main() {
  late FakePracticeGateway practiceGateway;
  late FakeReviewGateway reviewGateway;

  setUp(() {
    practiceGateway = FakePracticeGateway();
    reviewGateway = FakeReviewGateway();
  });

  Future<void> showHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'git',
            encodeStudysetPayload(StudysetContent.titled('Git')),
          )
          ..receiveRemoteChange(
            'branches',
            encodeStudysetPayload(StudysetContent.titled('Branches')),
            parentId: 'git',
          )
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        practiceGateway: practiceGateway,
        reviewGateway: reviewGateway,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('without practice, Home shows none', (tester) async {
    await showHome(tester);

    expect(find.text("Today's practice"), findsNothing);
  });

  testWidgets('Home lists each top-level studyset with practice left today, '
      'its topics counted in it, and starts it on a tap', (tester) async {
    await tester.runAsync(() async {
      final practice = PracticeRepository(practiceGateway);
      final env = await practice.createEnvironment(
        'git',
        const EnvironmentContent(title: 'Git on Ubuntu'),
      );
      for (final (studyset, title) in [
        ('git', 'Merge'),
        ('branches', 'Rebase'),
      ]) {
        await practice.createScenario(
          studyset,
          env.id,
          ScenarioContent(
            title: title,
            task: RichContent.plain('Do it.'),
            check: 'true',
          ),
        );
      }
      await practice.dispose();
    });
    await showHome(tester);

    expect(find.text("Today's practice"), findsOneWidget);
    expect(find.text('2 scenarios'), findsOneWidget);
    expect(find.text('Japanese'), findsNothing);

    await tester.tap(find.text('2 scenarios'));
    await tester.pumpAndSettle();
    expect(find.text("Today's practice · 2 left"), findsOneWidget);
    await tester.tap(find.text('I solved it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Good'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(reviewGateway.rows, hasLength(1));
    expect(find.text('1 scenario'), findsOneWidget);
  });
}
