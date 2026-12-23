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

/// A shared studyset's members in its header (Halkyon's ADR 0049, D5): up
/// to four faces, then how many more, those invited left out; kept on the
/// device, so they show offline too; a tap opens the Share sheet.
void main() {
  group('SpaceFaces', () {
    test('keeps the members who joined, by space, across starts', () async {
      final store = MemorySpaceFaceStore();
      final faces = SpaceFaces(store);
      await faces.open();

      expect(faces.of('space'), isEmpty);
      expect(
        await faces.keep('space', [
          member('owner', avatarUrl: 'https://a/o.png'),
          member('bob'),
          member('carol', invited: true),
          const SpaceMember(
            id: 'mailed',
            handle: null,
            displayName: '',
            role: SpaceRole.viewer,
            joinedAt: null,
            invited: true,
            you: false,
            byEmail: true,
          ),
        ]),
        isTrue,
      );
      expect(
        await faces.keep('space', [member('owner'), member('bob')]),
        isTrue,
      );
      expect(
        await faces.keep('space', [member('owner'), member('bob')]),
        isFalse,
      );

      final again = SpaceFaces(store);
      await again.open();
      expect(again.of('space'), [
        (
          member: 'owner',
          handle: 'owner',
          name: 'Owner',
          avatarUrl: null,
          role: SpaceRole.viewer,
          you: false,
          person: null,
        ),
        (
          member: 'bob',
          handle: 'bob',
          name: 'Bob',
          avatarUrl: null,
          role: SpaceRole.viewer,
          you: false,
          person: null,
        ),
      ]);
    });
  });

  group('in the header', () {
    late FakeStudysetGateway studysets;
    late FakeSharedSpaceServer spaces;
    late MemorySpaceFaceStore store;
    late String space;

    setUp(() async {
      studysets = FakeStudysetGateway();
      store = MemorySpaceFaceStore();
      spaces = FakeSharedSpaceServer(FakeSharedKeysServer())
        ..addPerson('owner', handle: 'owner')
        ..addPerson('person', handle: 'person');
      space = await spaces.as('owner').create('studyset');
      for (final name in ['ann', 'ben', 'cat', 'dan']) {
        spaces.addPerson(name, handle: name);
        await spaces.as('owner').invite(space, name, SpaceRole.viewer);
        await spaces.joinAll(name);
      }
      await spaces.as('owner').invite(space, 'person', SpaceRole.editor);
      await spaces.joinAll('person');
      spaces.addPerson('eve', handle: 'eve');
      await spaces.as('owner').invite(space, 'eve', SpaceRole.viewer);
      studysets
        ..receiveRemoteChange(
          'japanese',
          encodeStudysetPayload(
            StudysetContent(
              title: 'Japanese',
              description: RichContent.empty(),
            ),
          ),
        )
        ..shared['japanese'] = (space: space, viewOnly: false);
    });

    Future<void> showStudyset(
      WidgetTester tester, {
      SharedSpaceGateway? gateway,
    }) async {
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
          sharedSpaces: gateway ?? spaces.as('person'),
          spaceFaceStore: store,
        ),
        location: RoutePaths.studyset('japanese'),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    Finder faces() => find.descendant(
      of: find.byType(MemberFaces),
      matching: find.byType(CircleAvatar),
    );

    testWidgets('four faces, then how many more; nobody still invited', (
      tester,
    ) async {
      await showStudyset(tester);

      // The Owner, ann, ben, cat; dan and the person beyond; eve invited.
      expect(faces(), findsNWidgets(4));
      expect(
        find.descendant(
          of: find.byType(MemberFaces),
          matching: find.text('+2'),
        ),
        findsOneWidget,
      );
      expect(store.kept[space], hasLength(6));
    });

    testWidgets('a tap opens the Share sheet', (tester) async {
      await showStudyset(tester);

      await tester.tap(find.byType(MemberFaces));
      await tester.pumpAndSettle();

      expect(find.text('People'), findsOneWidget);
      expect(find.text('@dan'), findsOneWidget);
    });

    testWidgets('offline, the faces kept on the device show', (tester) async {
      await showStudyset(tester);
      await tester.pumpWidget(const SizedBox.shrink());

      await showStudyset(tester, gateway: _Unreachable());

      expect(faces(), findsNWidgets(4));
    });

    testWidgets('the faces stand in for the Share button', (tester) async {
      await showStudyset(tester);

      expect(find.byType(MemberFaces), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Share'), findsNothing);
    });

    testWidgets('a space with the person alone shows the Share button, no '
        'face', (tester) async {
      final alone = await spaces.as('person').create('studyset');
      studysets.shared['japanese'] = (space: alone, viewOnly: false);
      await showStudyset(tester);

      expect(faces(), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Share'), findsOneWidget);
    });

    testWidgets('once someone is invited from the Share button, the faces '
        'take its place', (tester) async {
      final alone = await spaces.as('person').create('studyset');
      studysets.shared['japanese'] = (space: alone, viewOnly: false);
      await showStudyset(tester);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Share'));
      await tester.pumpAndSettle();
      await spaces.as('person').invite(alone, 'ann', SpaceRole.viewer);
      await spaces.joinAll('ann');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(faces(), findsNWidgets(2));
      expect(find.widgetWithText(OutlinedButton, 'Share'), findsNothing);
    });

    testWidgets("a studyset of the person's own shows no faces", (
      tester,
    ) async {
      studysets.shared.remove('japanese');
      await showStudyset(tester);

      expect(find.byType(MemberFaces), findsNothing);
    });
  });
}

/// A member [handle] who joined, named as their handle capitalised.
SpaceMember member(String handle, {bool invited = false, String? avatarUrl}) =>
    SpaceMember(
      id: handle,
      handle: handle,
      displayName: handle[0].toUpperCase() + handle.substring(1),
      role: SpaceRole.viewer,
      joinedAt: invited ? null : DateTime.utc(2026, 11, 17),
      invited: invited,
      you: false,
      avatarUrl: avatarUrl,
    );

/// An instance out of reach.
class _Unreachable() extends Fake implements SharedSpaceGateway;
