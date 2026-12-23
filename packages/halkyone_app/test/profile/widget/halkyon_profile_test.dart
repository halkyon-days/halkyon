import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// Shows [profile] for someone signed in.
  Future<void> show(WidgetTester tester, HalkyonProfile profile) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(profile, dependencies: TestAppDependencies()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("the person's own tab first: who they are, the app's "
      "highlights, then a row each for the account, the app's sections and "
      "the public profile (the developer's, 27 Nov 2026, as Vaia's)", (
    tester,
  ) async {
    await show(
      tester,
      HalkyonProfile(
        highlights: const [Text('Streak of the app')],
        sections: [
          ProfileEntry(
            title: 'Inbox of the app',
            icon: Icons.inbox,
            trailing: const Text('3 new'),
            builder: (context) => const Text('What came in'),
          ),
        ],
      ),
    );

    expect(find.widgetWithText(AppBar, 'Profile'), findsOneWidget);
    expect(find.byType(CircleAvatar), findsOneWidget);
    final rows = [
      for (final title in ['Account', 'Inbox of the app', 'Public profile'])
        tester.getTopLeft(find.widgetWithText(ListTile, title)).dy,
    ];
    expect(rows, orderedEquals([...rows]..sort()));
    expect(
      tester.getTopLeft(find.text('Streak of the app')).dy,
      lessThan(rows.first),
    );
    expect(find.text('3 new'), findsOneWidget);
    // What each row holds waits on its own screen.
    expect(find.text('Ways to sign in'), findsNothing);
    expect(find.text('What came in'), findsNothing);
    // With no tabs of the app's, no tab row.
    expect(find.byType(ScreenTabs), findsNothing);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Account'), findsOneWidget);
    expect(find.text('Ways to sign in'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inbox of the app'));
    await tester.pumpAndSettle();
    expect(find.text('What came in'), findsOneWidget);

    // A row's screen names it once, in its title.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Public profile'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Public profile'), findsOneWidget);
    expect(find.text('Public profile'), findsOneWidget);
  });

  testWidgets("the app's tabs follow the person's own, in one row with "
      'them', (tester) async {
    await show(
      tester,
      const HalkyonProfile(
        tabs: [ScreenTab(label: 'Statistics', body: Text('Charts'))],
      ),
    );

    expect(
      [
        for (final tab in tester.widgetList<Tab>(find.byType(Tab))) tab.text,
      ],
      ['Profile', 'Statistics'],
    );
    expect(find.text('Public profile'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Charts'), findsOneWidget);
  });

  group("the person's handle and picture in the header", () {
    /// Shows the Profile of someone whose public profile is [profile].
    Future<void> showWith(WidgetTester tester, PublicProfile profile) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dependencies = TestAppDependencies();
      dependencies.profileGateway.profile = profile;
      await tester.pumpWidget(
        testApp(const HalkyonProfile(), dependencies: dependencies),
      );
      await tester.pumpAndSettle();
    }

    const profile = PublicProfile(
      handle: 'ada',
      address: 'ada@halkyon.eu',
    );

    testWidgets('a long press on the handle copies it, @ and all, and says '
        "so (the developer's, 2 Dec 2026)", (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await showWith(tester, profile);

      await tester.longPress(find.text('@ada@halkyon.eu'));
      await tester.pump();

      expect(copied, ['@ada@halkyon.eu']);
      expect(find.text('Handle copied'), findsOneWidget);
    });

    testWidgets('a tap on the handle explains what a handle is, as '
        "Moshidon's sheet does", (tester) async {
      await showWith(tester, profile);

      await tester.tap(find.text('@ada@halkyon.eu'));
      await tester.pumpAndSettle();

      expect(find.text("What's in a handle?"), findsOneWidget);
      expect(find.text('Your handle'), findsOneWidget);
      expect(find.text('@ada@halkyon.eu'), findsNWidgets(2));
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Instance'), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text("What's in a handle?"), findsNothing);
    });

    testWidgets('a tap on the picture shows it large, back leading back', (
      tester,
    ) async {
      await showWith(
        tester,
        const PublicProfile(
          handle: 'ada',
          address: 'ada@halkyon.eu',
          avatarUrl: 'https://halkyon.eu/avatars/a.png',
        ),
      );

      await tester.tap(find.byType(CircleAvatar));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.byType(CircleAvatar), findsOneWidget);
    });

    testWidgets('without a picture, nothing to show large', (tester) async {
      await showWith(tester, profile);

      await tester.tap(find.byType(CircleAvatar));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });
  });
}
