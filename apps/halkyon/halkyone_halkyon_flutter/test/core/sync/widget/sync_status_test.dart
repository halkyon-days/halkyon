import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  /// What the next sync does: null goes through, anything else is thrown.
  late Object? nextSync;

  /// Shows the app, with [pending] changes kept from before that haven't
  /// reached the server.
  Future<void> showApp(WidgetTester tester, {int pending = 0}) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        syncOnce: ({required onMerge}) => switch (nextSync) {
          final Object error => Future<void>.error(error),
          null => Future<void>.value(),
        },
        pendingChanges: MemoryPendingChangesStore(pending),
      ),
    );
    await tester.pump();
  }

  // The tab and the button merge the dot's label into their own.
  Finder trouble() => find.bySemanticsLabel(RegExp('Sync needs attention'));

  Future<void> openSettings(WidgetTester tester) async {
    await openTab(tester, 'Profile');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  setUp(() => nextSync = null);

  testWidgets('shows nothing while sync goes through', (tester) async {
    await showApp(tester);
    await openTab(tester, 'Profile');

    expect(trouble(), findsNothing);
  });

  testWidgets('a failed sync puts a dot on the Settings cogs, never on a '
      'tab, and Settings says what is wrong', (tester) async {
    nextSync = Exception('No connection');
    await showApp(tester);

    expect(trouble(), findsOneWidget, reason: "Home's cog");
    await openTab(tester, 'Profile');
    expect(trouble(), findsOneWidget, reason: "Profile's cog");

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Sync is failing'), findsOneWidget);
    expect(find.textContaining('Last attempt failed at'), findsOneWidget);
    expect(
      find.text('No sync has completed since the app started'),
      findsOneWidget,
    );
  });

  testWidgets('Settings counts the changes that wait to sync, until a sync '
      'takes them', (tester) async {
    nextSync = Exception('No connection');
    await showApp(tester, pending: 2);
    await openSettings(tester);

    expect(find.text('Sync is failing'), findsOneWidget);
    expect(find.text('2 changes wait to sync'), findsOneWidget);

    nextSync = null;
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(find.text('Everything synced'), findsOneWidget);
    expect(find.textContaining('wait to sync'), findsNothing);
  });

  testWidgets('Sync now syncs, and the trouble goes once a sync went '
      'through', (tester) async {
    nextSync = Exception('No connection');
    await showApp(tester);
    await openSettings(tester);

    nextSync = null;
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();

    expect(find.text('Everything synced'), findsOneWidget);
    expect(find.textContaining('Last completed at'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(trouble(), findsNothing);
  });

  testWidgets("when the app and the server don't match, Home says so and "
      'leads to Settings, until a sync goes through', (tester) async {
    nextSync = const AppServerMismatchException();
    await showApp(tester);

    const banner =
        "This app can't sync with learn.example.org any more. Update it to "
        'keep syncing.';
    expect(find.text(banner), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(MaterialBanner),
        matching: find.text('More'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text("This app can't sync with learn.example.org"),
      findsOneWidget,
    );
    expect(
      find.text(
        'Update the app. If it is up to date, the server needs an update. '
        'What you do meanwhile stays on this device and syncs afterwards.',
      ),
      findsOneWidget,
    );

    nextSync = null;
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openTab(tester, 'Home');
    expect(find.text(banner), findsNothing);
  });

  testWidgets('an ordinary failure shows no banner on Home', (tester) async {
    nextSync = Exception('No connection');
    await showApp(tester);

    expect(find.textContaining('Update it to keep syncing'), findsNothing);
  });
}
