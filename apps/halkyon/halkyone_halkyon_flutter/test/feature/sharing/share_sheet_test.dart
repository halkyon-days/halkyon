import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// The Share sheet (Halkyon's ADR 0044, D29, D30, D31): the people a
/// studyset is shared with first, or sharing it with them; the community
/// after, not for a shared studyset yet (D27); and a Viewer manages
/// nobody and adds nothing.
void main() {
  late FakeStudysetGateway studysets;
  late FakeSharedSpaceServer spaces;
  late String space;

  setUp(() async {
    studysets = FakeStudysetGateway();
    spaces = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('owner', handle: 'owner')
      ..addPerson('person', handle: 'person');
    space = await spaces.as('owner').create('studyset');
    studysets.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(
        StudysetContent(title: 'Japanese', description: RichContent.empty()),
      ),
    );
  });

  Future<void> showStudyset(
    WidgetTester tester, {
    FeedbackServerGateway? feedback,
    FeedbackEnvelopes? envelopes,
    String person = 'person',
  }) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        authGateway: FakeAuthGateway(
          status: SignedIn(authUserId: person, isIdentified: true),
        ),
        studysetGateway: studysets,
        sharedSpaces: spaces.as(person),
        feedbackServerGateway: feedback,
        feedbackEnvelopes: envelopes,
      ),
      location: RoutePaths.studyset('japanese'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets("a studyset of the person's own offers sharing it with "
      'people, then the community', (tester) async {
    await showStudyset(tester);

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(find.text('People'), findsOneWidget);
    expect(find.text('Share with people'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
  });

  testWidgets('sharing it with people opens the shared studyset at once, '
      'never a screen saying it no longer exists', (tester) async {
    await showStudyset(tester, person: 'owner');

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share with people'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Share'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This no longer exists. It may have been deleted on another device.',
      ),
      findsNothing,
    );
    expect(find.text('Japanese'), findsWidgets);
    expect(find.text('Share'), findsOneWidget, reason: 'its screen shows');
  });

  testWidgets('a shared studyset shows its members, its mark, and no '
      'publishing yet', (tester) async {
    await spaces.as('owner').invite(space, 'person', SpaceRole.editor);
    await spaces.joinAll('person');
    studysets.shared['japanese'] = (space: space, viewOnly: false);
    await showStudyset(tester);

    expect(find.text('Shared · private'), findsNothing);
    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();

    expect(find.text('@owner'), findsOneWidget);
    expect(find.byTooltip('Owner'), findsOneWidget);
    expect(find.text('@person'), findsOneWidget);
    expect(find.byTooltip('Editor'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Share with people'), findsNothing);
    expect(
      find.text('Not for studysets shared with people yet.'),
      findsOneWidget,
    );
    // Only the Owner invites and deletes it; anyone leaves.
    expect(find.text('Invite'), findsNothing);
    expect(find.text('Delete for everyone'), findsNothing);
    expect(find.text('Leave'), findsOneWidget);
  });

  testWidgets('the Owner invites by handle or by address in one field, an '
      'address noticed once it is one, each role with its icon', (
    tester,
  ) async {
    spaces.addPerson('ben', handle: 'ben');
    studysets.shared['japanese'] = (space: space, viewOnly: false);
    await showStudyset(tester, person: 'owner');
    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();

    Future<void> invite(String who, {String? role}) async {
      await tester.tap(find.text('Invite').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, who);
      await tester.pump();
      if (role != null) {
        await tester.tap(find.text(role));
        await tester.pump();
      }
    }

    await invite('ann@example');
    // A handle's @ in the field, before what is typed (the developer's,
    // 1 Dec 2026).
    expect(
      find.descendant(of: find.byType(TextField), matching: find.text('@')),
      findsOneWidget,
    );
    expect(find.byIcon(LucideIcons.pencil), findsWidgets);
    expect(find.byIcon(LucideIcons.eye), findsOneWidget);
    final width = tester.getSize(find.byType(AlertDialog)).width;
    await tester.enterText(find.byType(TextField).last, 'ann@example.org');
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.mail), findsOneWidget);
    expect(find.textContaining('They get a link by mail'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(TextField), matching: find.text('@')),
      findsNothing,
    );
    // The longer hint wraps rather than widening the dialog.
    expect(tester.getSize(find.byType(AlertDialog)).width, width);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Invite'),
      ),
    );
    await tester.pumpAndSettle();

    await invite('@ben', role: 'Viewer');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Invite'),
      ),
    );
    await tester.pumpAndSettle();

    final members = await spaces.as('owner').members(space);
    expect(
      [for (final member in members) (member.byEmail, member.role)],
      containsAll([(true, SpaceRole.editor), (false, SpaceRole.viewer)]),
    );
    expect(
      members.where((member) => member.handle == 'ben').single.role,
      SpaceRole.viewer,
    );
  });

  testWidgets('a Viewer adds nothing to it and is told so', (tester) async {
    await spaces.as('owner').invite(space, 'person', SpaceRole.viewer);
    await spaces.joinAll('person');
    studysets.shared['japanese'] = (space: space, viewOnly: true);
    await showStudyset(tester);

    expect(
      find.text('You can view and study this, not change it.'),
      findsOneWidget,
    );
    expect(find.text('Add material'), findsNothing);
    expect(find.text('New sub-studyset'), findsNothing);
  });

  // Deleting stays in the studyset's options, leading to its Share sheet
  // with the way it goes for the person pointed out (the developer's, 27
  // Nov 2026).
  Future<void> chooseDelete(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Finder pointedOut(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byKey(SpaceMembers.deletingKey),
  );

  testWidgets("the Owner's Delete opens the Share sheet at Delete for "
      'everyone', (tester) async {
    final own = await spaces.as('person').create('studyset');
    studysets.shared['japanese'] = (space: own, viewOnly: false);
    await showStudyset(tester);

    await chooseDelete(tester);

    expect(find.text('People'), findsOneWidget);
    expect(pointedOut('Delete for everyone'), findsOneWidget);
    expect(pointedOut('Leave'), findsNothing);
    // Nothing is deleted before it is asked there.
    expect(studysets.deleted, isEmpty);
  });

  testWidgets("a member's Delete, a Viewer's too, opens it at Leave", (
    tester,
  ) async {
    await spaces.as('owner').invite(space, 'person', SpaceRole.viewer);
    await spaces.joinAll('person');
    studysets.shared['japanese'] = (space: space, viewOnly: true);
    await showStudyset(tester);

    await chooseDelete(tester);

    expect(pointedOut('Leave'), findsOneWidget);
    expect(find.text('Delete for everyone'), findsNothing);
  });

  testWidgets('a member who leaves is asked first, and returns to the '
      'library', (tester) async {
    await spaces.as('owner').invite(space, 'person', SpaceRole.editor);
    await spaces.joinAll('person');
    studysets.shared['japanese'] = (space: space, viewOnly: false);
    await showStudyset(tester);
    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Leave Japanese?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Leave'));
    await tester.pumpAndSettle();

    expect(find.byType(SheetScaffold), findsNothing);
    expect(await spaces.as('person').mine(), isEmpty);
  });

  testWidgets('an agent among the members is marked so, and the Owner can '
      'make it an Editor, never the Owner', (tester) async {
    spaces
      ..addPerson('bot', handle: 'claude_bot')
      ..agents.add('bot');
    final own = await spaces.as('person').create('studyset');
    await spaces.as('person').invite(own, 'claude_bot', SpaceRole.viewer);
    studysets.shared['japanese'] = (space: own, viewOnly: false);
    await showStudyset(tester);

    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();

    expect(find.text('@claude_bot'), findsOneWidget);
    expect(find.text('Agent'), findsOneWidget);
    expect(find.byTooltip('Viewer'), findsOneWidget);
    expect(find.byIcon(LucideIcons.bot), findsOneWidget);

    await tester.tap(find.byTooltip('Member options').last);
    await tester.pumpAndSettle();
    expect(find.text('Make owner'), findsNothing);
    expect(find.text('Remove'), findsOneWidget);
    await tester.tap(find.text('Make editor'));
    await tester.pumpAndSettle();
    expect(
      (await spaces.as('person').members(own))
          .singleWhere((member) => member.agent)
          .role,
      SpaceRole.editor,
    );
  });

  testWidgets('an agent invited as an Editor joins as one (ADR 0044, D10, '
      'amended 20 Dec 2026)', (tester) async {
    spaces
      ..addPerson('bot', handle: 'claude_bot')
      ..agents.add('bot')
      ..agentOwners['bot'] = 'person';
    final own = await spaces.as('person').create('studyset');
    studysets.shared['japanese'] = (space: own, viewOnly: false);
    await showStudyset(tester);
    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invite').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'claude_bot');
    await tester.pump();
    await tester.tap(find.text('Editor'));
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Invite'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('@claude_bot'), findsOneWidget);
    expect(find.byTooltip('Editor'), findsOneWidget);
  });

  testWidgets("each member shows their avatar, and a tap on a person's face "
      "opens their profile; an agent's has none (the developer's, 2 Dec "
      '2026)', (tester) async {
    spaces
      ..addPerson('ann', handle: 'ann', avatarUrl: 'https://x.test/a.png')
      ..addPerson('bot', handle: 'claude_bot')
      ..agents.add('bot');
    final own = await spaces.as('person').create('studyset');
    await spaces.as('person').invite(own, 'ann', SpaceRole.editor);
    await spaces.as('person').invite(own, 'claude_bot', SpaceRole.viewer);
    studysets.shared['japanese'] = (space: own, viewOnly: false);
    await showStudyset(tester);
    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();

    Finder rowOf(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(ListTile));
    final avatar = tester.widget<CircleAvatar>(
      find.descendant(of: rowOf('@ann'), matching: find.byType(CircleAvatar)),
    );
    expect(
      (avatar.foregroundImage! as NetworkImage).url,
      'https://x.test/a.png',
    );
    // Its initial, never the handle's @.
    expect(
      find.descendant(of: rowOf('@person'), matching: find.text('P')),
      findsOneWidget,
    );

    expect(
      find.descendant(
        of: rowOf('@claude_bot'),
        matching: find.byTooltip('Profile'),
      ),
      findsNothing,
    );
    await tester.tap(
      find.descendant(of: rowOf('@ann'), matching: find.byType(CircleAvatar)),
    );
    await tester.pumpAndSettle();
    // Their profile's sheet, over the Share sheet: none on this fake instance.
    expect(
      find.text('Nobody on this instance has this handle.'),
      findsOneWidget,
    );
  });

  testWidgets('a member waiting on the person has a red dot on their face, '
      'in the header and the Share sheet, whose button says how many and '
      'opens theirs; nothing of their own or decided counts '
      '(ADR 0065, D17)', (tester) async {
    spaces.addPerson('helper', handle: 'helper');
    final own = await spaces.as('person').create('studyset');
    await spaces.as('person').invite(own, 'helper', SpaceRole.viewer);
    await spaces.joinAll('helper');
    studysets.shared['japanese'] = (space: own, viewOnly: false);
    FeedbackThread thread(
      String id, {
      required String by,
      FeedbackStatus status = FeedbackStatus.open,
      bool mine = false,
    }) => FeedbackThread(
      threadId: id,
      publicId: own,
      studysetTitle: 'Japanese',
      location: '',
      kind: FeedbackKind.suggestion,
      writer: PublicPerson(handle: by),
      target: const FeedbackTarget(
        kind: FeedbackTargetKind.card,
        item: 'card',
        version: 1,
      ),
      createdAt: DateTime.utc(2026, 11, 27),
      body: 'Thread $id',
      status: status,
      forMe: !mine,
      mine: mine,
      space: own,
      studysetId: 'japanese',
    );
    await showStudyset(
      tester,
      envelopes: FakeFeedbackEnvelopes(spaces: {'japanese': own}),
      feedback: FakeFeedbackServerGateway(
        threads: [
          thread('a', by: 'helper'),
          thread('b', by: 'helper'),
          thread('c', by: 'helper', status: FeedbackStatus.declined),
          thread('d', by: 'person', mine: true),
        ],
      ),
    );
    Finder dots(Finder within) => find.descendant(
      of: within,
      matching: find.byWidgetPredicate(
        (widget) => widget is Badge && widget.isLabelVisible,
      ),
    );

    expect(dots(find.byType(MemberFaces)), findsOneWidget);

    await tester.tap(find.byType(MemberFaces));
    await tester.pumpAndSettle();
    final bot = find.ancestor(
      of: find.text('@helper'),
      matching: find.byType(ListTile),
    );
    expect(dots(bot), findsOneWidget);
    expect(find.text('2 suggestions'), findsOneWidget);

    await tester.tap(find.text('2 suggestions'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Thread a'), findsOneWidget);
    expect(find.textContaining('Thread b'), findsOneWidget);
    expect(find.textContaining('Thread d'), findsNothing);
  });
}
