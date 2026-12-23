import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_discussion_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeDiscussionGateway discussions;

  setUp(() {
    studysets = FakeStudysetGateway();
    discussions = FakeDiscussionGateway();
  });

  Future<void> show(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        authGateway: FakeAuthGateway(
          status: const SignedIn(
            authUserId: 'person-2',
            isIdentified: true,
          ),
        ),
        studysetGateway: studysets,
        discussionGateway: discussions,
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Types [text] into the editor on screen.
  Future<void> typeInEditor(WidgetTester tester, String text) async {
    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));
    final editorState =
        tester.widget<AppFlowyEditor>(find.byType(AppFlowyEditor)).editorState
          ..selection = Selection.collapsed(Position(path: [0]));
    await tester.pump(const Duration(seconds: 1));
    await editorState.insertTextAtCurrentSelection(text);
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets("a copy's menu opens its discussions; a question opens with its "
      'answers, and is read', (tester) async {
    studysets.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(
        StudysetContent(
          title: 'Japanese',
          description: RichContent.empty(),
          license: 'CC-BY-SA-4.0',
          published: const PublishedRef(
            publication: 'pub-1',
            item: 'root',
            version: 2,
          ),
          publishedAt: 'halkyon.eu/@alice/japanese',
        ),
      ),
    );
    final question = discussions.addQuestion(
      'Meaning of は here?',
      answers: [discussions.answerBy('The topic marker.')],
    );
    discussions.addQuestion('Elsewhere', publicId: 'pub-2');
    await show(tester, RoutePaths.studyset('japanese'));

    await tester.tap(find.byTooltip('Options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discussions'));
    await tester.pumpAndSettle();

    expect(find.text('Meaning of は here?'), findsOneWidget);
    expect(find.text('Elsewhere'), findsNothing);
    expect(find.textContaining('1 answer'), findsOneWidget);

    await tester.tap(find.text('Meaning of は here?'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('The topic marker.', findRichText: true), findsOneWidget);
    expect(find.textContaining('carol'), findsOneWidget);
    expect(discussions.seen, [question.question.id]);
  });

  testWidgets('asking about a topic posts the question and opens it', (
    tester,
  ) async {
    await show(
      tester,
      RoutePaths.discussions(
        'pub-1',
        topic: 'grammar',
        version: 2,
        title: 'Grammar',
      ),
    );
    expect(find.text('No questions yet'), findsOneWidget);

    await tester.tap(find.text('Ask a question'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'は or が?',
    );
    await typeInEditor(tester, 'Which goes after 私?');
    await tester.tap(find.text('Post'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final asked = discussions.questions.values.single;
    expect(asked.question.title, 'は or が?');
    expect(
      asked.target,
      const DiscussionTarget(
        kind: DiscussionTargetKind.studyset,
        item: 'grammar',
        version: 2,
      ),
    );
    expect(find.text('Question'), findsOneWidget);
    expect(find.text('は or が?'), findsOneWidget);
  });

  testWidgets('the asker accepts an answer, answers and comments', (
    tester,
  ) async {
    const bob = PublicPerson(handle: 'bob');
    discussions = FakeDiscussionGateway(me: bob);
    final answer = discussions.answerBy('The topic marker.');
    final question = discussions.addQuestion(
      'Meaning of は here?',
      answers: [answer],
    );
    await show(
      tester,
      RoutePaths.discussion('pub-1', question.question.id),
    );

    await tester.tap(find.text('Accept'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Answer accepted.'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);

    await tester.tap(find.text('Write an answer'));
    await tester.pumpAndSettle();
    await typeInEditor(tester, 'Thanks, I see.');
    await tester.tap(find.text('Post'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Answer posted.'), findsOneWidget);
    expect(find.text('Thanks, I see.', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Add a comment').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Good to know.');
    // Post enables a frame after the text.
    await tester.pump();
    await tester.tap(find.text('Post'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Comment posted.'), findsOneWidget);
    expect(find.text('Good to know.'), findsOneWidget);
  });

  testWidgets('without a public profile, the person reads and is told how to '
      'take part', (tester) async {
    discussions = FakeDiscussionGateway(
      refusal: DiscussionRefusal.noProfile,
    );
    final question = discussions.addQuestion('Meaning of は here?');
    await show(tester, RoutePaths.discussions('pub-1'));

    expect(find.text('Meaning of は here?'), findsOneWidget);
    expect(find.text('Ask a question'), findsNothing);
    expect(find.textContaining('make a public profile'), findsOneWidget);

    await tester.tap(find.text('Meaning of は here?'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Write an answer'), findsNothing);
    expect(find.text('Add a comment'), findsNothing);
    expect(find.textContaining('make a public profile'), findsOneWidget);
    expect(discussions.seen, [question.question.id]);
  });

  testWidgets('the inbox lists the discussions the person follows, new ones '
      'counted on the Profile tab', (tester) async {
    discussions = FakeDiscussionGateway(author: true)
      ..addQuestion('Meaning of は here?');
    await show(tester, RoutePaths.profile);
    await tester.pumpAndSettle();
    // Behind its row since 27 Nov 2026 (ADR 0067).
    await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
    await tester.pumpAndSettle();

    expect(find.text('Discussions'), findsOneWidget);
    expect(find.text('Meaning of は here?'), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    await tester.tap(find.text('Meaning of は here?'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Question'), findsOneWidget);
    expect(discussions.seen, hasLength(1));
  });
}
