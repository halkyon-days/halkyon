import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_discussion_gateway.dart';
import '../support/fake_settings_gateway.dart';
import '../support/pump_app.dart';
import '../support/test_dependencies.dart';

/// Names longer than the fields allow ([TextLimits]), as an older app, an
/// import or another person's release can bring them: every screen that
/// shows them cuts them short rather than overflowing, which fails a test.
void main() {
  /// [length] characters of a name made of words, as long names are.
  String long(String word, int length) =>
      List.filled(length, word).join(' ').substring(0, length);

  final studysetTitle = long('Japanese', TextLimits.title * 2);
  final kicker = long('日本語', TextLimits.secondary * 2);
  final topicTitle = long('Grammar', TextLimits.title * 2);
  final tagName = long('Particles', TextLimits.name * 3);
  final profileName = long('Deep focus', TextLimits.name * 3);

  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeNoteGateway noteGateway;
  late FakeLearningPathGateway pathGateway;
  late FakeTagGateway tagGateway;
  late FakeSettingsGateway settingsGateway;
  late FakeDiscussionGateway discussions;

  setUp(() async {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: studysetTitle,
            secondaryTitle: kicker,
            description: RichContent.plain(long('About', 400)),
          ),
        ),
      )
      ..receiveRemoteChange(
        'grammar',
        encodeStudysetPayload(StudysetContent.titled(topicTitle)),
        parentId: 'japanese',
      )
      ..receiveRemoteChange(
        'inner',
        encodeStudysetPayload(StudysetContent.titled(topicTitle)),
        parentId: 'grammar',
      );
    cardGateway = FakeCardGateway();
    noteGateway = FakeNoteGateway();
    pathGateway = FakeLearningPathGateway();
    tagGateway = FakeTagGateway();
    settingsGateway = FakeSettingsGateway();
    final someone = PublicPerson(
      handle: long('someone', 30).replaceAll(' ', '_'),
      displayName: long('Someone', TextLimits.name * 3),
    );
    discussions = FakeDiscussionGateway(studysetTitle: studysetTitle)
      ..addQuestion(
        long('Meaning', TextLimits.title * 2),
        by: someone,
        answers: [
          FakeDiscussionGateway().answerBy(long('Answer', 300), by: someone),
        ],
      );

    final cards = CardRepository(cardGateway);
    final cardId = await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain(long('front', 300)),
        back: RichContent.plain(long('back', 300)),
      ),
    );
    final tags = TagRepository(tagGateway, cardChanges: cards.changes);
    await tags.setTagsOf(cardId, {await tags.create(tagName)});
    await NoteRepository(noteGateway).create(
      'japanese',
      NoteContent(
        title: long('Note', TextLimits.title * 2),
        body: RichContent.empty(),
      ),
    );
    await LearningPathRepository(pathGateway).createPath(
      'japanese',
      LearningPathContent.titled(
        long('Path', TextLimits.title * 2),
      ).withSecondaryTitle(long('Book', TextLimits.secondary * 2)),
    );
    final profile = PomodoroProfile(id: 'long', name: profileName);
    await SettingsRepository(settingsGateway).update(
      (settings) => settings.withPomodoro(
        settings.pomodoro.withProfile(profile).withSelected(profile.id),
      ),
    );
    await Future.wait([tags.dispose(), cards.dispose()]);
  });

  for (final (window, width) in [('a phone', 360.0), ('a desktop', 1200.0)]) {
    Future<void> show(
      WidgetTester tester,
      String location, {
      AuthGateway? authGateway,
      SignInAddresses? signInAddresses,
      SharedSpaceGateway? sharedSpaces,
    }) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          authGateway: authGateway,
          signInAddresses: signInAddresses,
          studysetGateway: studysets,
          cardGateway: cardGateway,
          noteGateway: noteGateway,
          pathGateway: pathGateway,
          tagGateway: tagGateway,
          settingsGateway: settingsGateway,
          discussionGateway: discussions,
          sharedSpaces: sharedSpaces,
        ),
        location: location,
      );
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('on $window, Home with a long Pomodoro profile', (
      tester,
    ) async {
      await show(tester, RoutePaths.home);

      expect(find.textContaining('Deep focus'), findsWidgets);
      await tester.tap(find.byTooltip(_profilesTooltip));
      await tester.pumpAndSettle();
    });

    testWidgets('on $window, the library and a long studyset', (
      tester,
    ) async {
      await show(tester, RoutePaths.library);

      expect(find.textContaining('Japanese'), findsWidgets);
    });

    testWidgets("on $window, a long studyset's screen, its parts and topics", (
      tester,
    ) async {
      await show(tester, RoutePaths.studyset('grammar'));

      for (final part in ['Study plan', 'Material']) {
        await openPart(tester, part);
      }
      if (width < 840) {
        await tester.tap(find.byTooltip('Show topics'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('on $window, the card browser with a long tag', (
      tester,
    ) async {
      await show(tester, RoutePaths.cardBrowser('japanese'));

      await tester.tap(find.byTooltip('Detail'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage tags'));
      await tester.pumpAndSettle();
    });

    testWidgets("on $window, a long studyset's discussions and a question", (
      tester,
    ) async {
      await show(
        tester,
        RoutePaths.discussions('pub-1', title: topicTitle),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Meaning'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    });

    testWidgets('on $window, studying a long studyset', (tester) async {
      await show(tester, RoutePaths.study('japanese'));
    });

    testWidgets('on $window, the profile of someone signing in with a long '
        'email address', (tester) async {
      final address =
          '${long('anna', TextLimits.emailAddress - 12)}@example.org';
      await show(
        tester,
        RoutePaths.profile,
        authGateway: FakeAuthGateway(
          status: const SignedIn(authUserId: 'anna', isIdentified: true),
        )..addressOwners[address] = 'anna',
        signInAddresses: MemorySignInAddresses()..addresses['anna'] = address,
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('anna anna'), findsOneWidget);
    });

    testWidgets('on $window, the Inbox with a long studyset someone with a '
        'long handle shared', (tester) async {
      final handle = long('owner', 30).replaceAll(' ', '_');
      final spaces = FakeSharedSpaceServer(FakeSharedKeysServer())
        ..addPerson('owner', handle: handle)
        ..addPerson('person', handle: 'person');
      final space = await spaces.as('owner').create('studyset');
      await spaces.as('owner').invite(space, 'person', SpaceRole.viewer);
      await spaces.joinAll('person');
      studysets.shared['japanese'] = (space: space, viewOnly: true);
      await show(
        tester,
        RoutePaths.profile,
        authGateway: FakeAuthGateway(
          status: const SignedIn(authUserId: 'person', isIdentified: true),
        ),
        sharedSpaces: spaces.as('person'),
      );
      await tester.pumpAndSettle();
      // Behind its row since 27 Nov 2026 (ADR 0067).
      await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
      await tester.pumpAndSettle();

      expect(find.textContaining('@$handle shared'), findsOneWidget);
    });
  }
}

/// The tooltip of the Pomodoro card's profiles button.
const _profilesTooltip = 'Pomodoro profiles';
