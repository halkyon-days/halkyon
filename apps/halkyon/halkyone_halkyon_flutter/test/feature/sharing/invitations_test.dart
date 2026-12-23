import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// Inviting by mail and by link, joining, and what is new (Halkyon's ADR
/// 0044, D37 to D40), on the screens: the Owner's Share sheet, the
/// Library's Join with a link, a link the app opens, the Inbox and the
/// library's card.
void main() {
  late FakeStudysetGateway studysets;
  late FakeSharedSpaceServer spaces;
  late String space;

  setUp(() {
    studysets = FakeStudysetGateway();
    spaces = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('owner', handle: 'owner')
      ..addPerson('person', handle: 'person');
  });

  /// Japanese, in [space] where it is shared.
  void japanese({String? sharedIn, bool viewOnly = false}) {
    studysets.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(
        StudysetContent(title: 'Japanese', description: RichContent.empty()),
      ),
    );
    if (sharedIn != null) {
      studysets.shared['japanese'] = (space: sharedIn, viewOnly: viewOnly);
    }
  }

  Future<void> show(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        authGateway: FakeAuthGateway(
          status: const SignedIn(authUserId: 'person', isIdentified: true),
        ),
        studysetGateway: studysets,
        sharedSpaces: spaces.as('person'),
      ),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  // Where others are in it, their faces stand in for the Share button.
  Future<void> openShare(WidgetTester tester) async {
    final faces = find.byType(MemberFaces);
    await tester.tap(
      faces.evaluate().isNotEmpty ? faces : find.text('Share'),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the Owner invites by mail, and the invitation shows by email '
      'alone', (tester) async {
    space = await spaces.as('person').create('studyset');
    japanese(sharedIn: space);
    await show(tester, RoutePaths.studyset('japanese'));
    await openShare(tester);

    await tester.tap(find.text('Invite'));
    await tester.pumpAndSettle();
    // One field: the address is noticed as one.
    await tester.enterText(
      find.widgetWithText(TextField, 'Handle or email address'),
      'dana@example.org',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Invite').last);
    await tester.pumpAndSettle();

    expect(spaces.mailed.single.address, 'dana@example.org');
    expect(find.text('Invitation mailed to dana@example.org'), findsOneWidget);
    expect(find.text('Invited by email'), findsOneWidget);
  });

  testWidgets('the Owner switches the link on, and copies it', (tester) async {
    space = await spaces.as('person').create('studyset');
    japanese(sharedIn: space);
    await show(tester, RoutePaths.studyset('japanese'));
    await openShare(tester);

    expect(find.text('Copy link'), findsNothing);
    await tester.tap(find.text('Join by link'));
    await tester.pumpAndSettle();
    expect(find.text('Copy link'), findsOneWidget);
    expect(await spaces.as('person').joinLink(space), isNotNull);
  });

  testWidgets("a member who isn't the Owner sees no link to switch", (
    tester,
  ) async {
    space = await spaces.as('owner').create('studyset');
    await spaces.as('owner').invite(space, 'person', SpaceRole.editor);
    await spaces.joinAll('person');
    japanese(sharedIn: space);
    await show(tester, RoutePaths.studyset('japanese'));
    await openShare(tester);

    expect(find.text('Join by link'), findsNothing);
  });

  testWidgets("the Library joins by a space's link pasted", (tester) async {
    space = await spaces.as('owner').create('studyset');
    final link = (await spaces.as('owner').setJoinLink(space, on: true))!;
    await show(tester, RoutePaths.library);

    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join with a link'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Link or code'),
      link,
    );
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('@owner wants to share a studyset with you'),
      findsOneWidget,
    );
    expect(find.text('You can view and study it.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'You joined. The studyset arrives in your Library with the next sync.',
      ),
      findsOneWidget,
    );
    expect((await spaces.as('person').mine()).single.id, space);
  });

  testWidgets('a mailed link the app opens asks for the address and its '
      'code', (tester) async {
    space = await spaces.as('owner').create('studyset');
    await spaces
        .as('owner')
        .inviteByEmail(
          space,
          'dana@example.org',
          SpaceRole.editor,
          'en',
        );
    await show(tester, '/join/${spaces.mailed.single.token}');

    expect(
      find.text('@owner wants to share a studyset with you'),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Email address'),
      'dana@example.org',
    );
    await tester.pump();
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(
      find.text('A code is on its way to dana@example.org.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Code from the mail'),
      'WRONG',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();
    expect(find.text("That code isn't right."), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Code from the mail'),
      spaces.codeFor('dana@example.org'),
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();
    expect((await spaces.as('person').mine()).single.role, SpaceRole.editor);
  });

  testWidgets('a studyset shared with the person is New on its card and in '
      'the Inbox until they open it', (tester) async {
    space = await spaces.as('owner').create('studyset');
    await spaces.as('owner').invite(space, 'person', SpaceRole.viewer);
    await spaces.joinAll('person');
    japanese(sharedIn: space, viewOnly: true);
    await show(tester, RoutePaths.profile);
    await tester.pumpAndSettle();
    // Behind its row since 27 Nov 2026 (ADR 0067).
    await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
    await tester.pumpAndSettle();

    expect(find.text('Shared with you'), findsOneWidget);
    expect(find.text('@owner shared Japanese with you'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect((await spaces.as('person').mine()).single.isNew, isFalse);
    await tester.tap(find.text('Library').last);
    await tester.pumpAndSettle();
    expect(find.text('New'), findsNothing);
  });

  testWidgets("the library's card says New before it is opened", (
    tester,
  ) async {
    space = await spaces.as('owner').create('studyset');
    await spaces.as('owner').invite(space, 'person', SpaceRole.viewer);
    await spaces.joinAll('person');
    japanese(sharedIn: space, viewOnly: true);
    await show(tester, RoutePaths.library);
    // Shared by someone else, it is in the one list (17 Nov 2026).

    expect(find.text('New'), findsOneWidget);
  });

  testWidgets('an invitation by @handle waits in the Inbox, counted on the '
      'Profile tab, until the person joins (ADR 0049, D1)', (tester) async {
    space = await spaces.as('owner').create('studyset');
    await spaces.as('owner').invite(space, 'person', SpaceRole.editor);
    await show(tester, RoutePaths.profile);
    await tester.pumpAndSettle();
    // Behind its row since 27 Nov 2026 (ADR 0067).
    await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
    await tester.pumpAndSettle();

    expect(await spaces.as('person').mine(), isEmpty);
    expect(find.text('Invitations'), findsOneWidget);
    expect(
      find.text('@owner wants to share a studyset with you'),
      findsOneWidget,
    );
    expect(find.text('You can view, study and change it.'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();

    expect((await spaces.as('person').mine()).single.role, SpaceRole.editor);
    expect(find.text('Invitations'), findsNothing);
    expect(
      find.text(
        'You joined. The studyset arrives in your Library with the next sync.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('declining an invitation leaves nothing behind (D3)', (
    tester,
  ) async {
    space = await spaces.as('owner').create('studyset');
    await spaces.as('owner').invite(space, 'person', SpaceRole.viewer);
    await show(tester, RoutePaths.profile);
    await tester.pumpAndSettle();
    // Behind its row since 27 Nov 2026 (ADR 0067).
    await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(await spaces.as('person').invitations(), isEmpty);
    expect(await spaces.as('person').mine(), isEmpty);
    expect(
      [for (final m in await spaces.as('owner').members(space)) m.handle],
      ['owner'],
    );
    expect(find.text('Invitations'), findsNothing);
  });

  testWidgets("an invitation for the person's agent is theirs to answer "
      '(D4)', (tester) async {
    spaces
      ..addPerson('claude', handle: 'claude')
      ..agents.add('claude')
      ..agentOwners['claude'] = 'person';
    space = await spaces.as('owner').create('studyset');
    await spaces.as('owner').invite(space, 'claude', SpaceRole.viewer);
    await show(tester, RoutePaths.profile);
    await tester.pumpAndSettle();
    // Behind its row since 27 Nov 2026 (ADR 0067).
    await tester.tap(find.widgetWithText(ListTile, 'Inbox'));
    await tester.pumpAndSettle();

    expect(
      find.text('@owner wants to share a studyset with your agent @claude'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();

    expect(
      [
        for (final m in await spaces.as('owner').members(space))
          (m.handle, m.invited),
      ],
      [('owner', false), ('claude', false)],
    );
  });
}
