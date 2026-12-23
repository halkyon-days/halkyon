import 'package:flag/flag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_sessions.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/widget/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/memory_device_settings_store.dart';
import '../support/pump_app.dart';
import '../support/test_dependencies.dart';

void main() {
  final builtIn = Instance.parse('learn.halkyon.eu')!;
  final other = Instance.parse('learn.example.org')!;
  late MemoryInstanceStore store;
  late List<Instance> opened;
  late List<Instance> forgotten;

  setUp(() {
    store = MemoryInstanceStore();
    opened = [];
    forgotten = [];
  });

  /// Starts the app on a device that [usedBefore] the choice existed, with
  /// [answering] instances answering a check, saying where they keep data
  /// as [locations] has it.
  Future<InstanceChoice> start(
    WidgetTester tester, {
    bool usedBefore = false,
    Set<Instance> answering = const {},
    Map<Instance, InstanceLocations> locations = const {},
  }) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final choice = InstanceChoice(
      store,
      builtIn: builtIn,
      forget: (instance) async => forgotten.add(instance),
      sharesStorage: (a, b) => false,
    );
    await choice.load(usedBefore: usedBefore);
    await tester.pumpWidget(
      InstanceGate(
        frame: halkyonFrame,
        choice: choice,
        checker: FakeInstanceChecker(answering, locations),
        appBuild: 1,
        shelf: MemoryDocumentShelf(),
        countryNames: MemoryCountryNames(const {
          'CH': {'en': 'Switzerland'},
        }),
        readLook: () async => (await MemoryDeviceSettingsStore().read()).look,
        open: (instance) async {
          opened.add(instance);
          return testDependencies();
        },
        app: const HalkyonSessions(),
      ),
    );
    await tester.pumpAndSettle();
    return choice;
  }

  /// Opens Settings › Switch account, further down Settings.
  Future<void> openSwitcher(WidgetTester tester) async {
    await openTab(tester, 'Profile');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Switch account'),
      200,
      // Settings' list; its citation preview is a scroll view of its own.
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // Built, but perhaps still below the window's edge.
    await tester.ensureVisible(find.text('Switch account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Switch account'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new install asks for the instance first, and opens the '
      "build's in one tap", (tester) async {
    await start(tester);

    // The wordmark says it to screen readers.
    expect(find.bySemanticsLabel('Welcome to Halkyon'), findsOneWidget);
    expect(opened, isEmpty, reason: 'nothing made anywhere yet');
    expect(find.byType(TextField), findsNothing, reason: 'no address asked');

    await tester.tap(find.text('learn.halkyon.eu'));
    await tester.pumpAndSettle();

    expect(opened, [builtIn]);
    expect(tab('Home'), findsOneWidget);
  });

  testWidgets("the build's instance shows where it keeps people's data, "
      'once it says', (tester) async {
    await start(
      tester,
      answering: {builtIn},
      locations: {
        builtIn: const InstanceLocations(data: 'EU', backups: 'CH'),
      },
    );

    expect(find.text('Data: European Union\nBackups: Switzerland'), findsOne);
    expect(find.byType(Flag), findsOne);
  });

  testWidgets('an instance saying nothing, or not answering, comes with the '
      'app, without a flag', (tester) async {
    await start(tester);

    expect(find.text('Comes with the app'), findsOne);
    expect(find.byType(Flag), findsNothing);
  });

  testWidgets('another instance is checked before the app moves there', (
    tester,
  ) async {
    await start(tester, answering: {other});

    await tester.tap(find.text('Another instance'));
    await tester.pumpAndSettle();
    expect(
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<TextField>(),
      isNotNull,
      reason: 'the address is typed at once',
    );

    await tester.enterText(find.byType(TextField), 'nowhere.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No instance of Halkyon answers at nowhere.example.org.',
      ),
      findsOneWidget,
    );
    expect(opened, isEmpty);

    await tester.enterText(find.byType(TextField), 'learn.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(opened, [other]);
  });

  testWidgets('an install from before goes on without asking', (tester) async {
    await start(tester, usedBefore: true);

    expect(opened, [builtIn]);
    expect(tab('Home'), findsOneWidget);
  });

  testWidgets('Settings switches between the accounts on the device, and '
      'removes one not in use', (tester) async {
    store = MemoryInstanceStore((
      current: builtIn,
      known: [builtIn, other],
    ));
    await start(
      tester,
      answering: {builtIn, other},
      locations: {
        other: const InstanceLocations(
          data: 'CH',
          backups: InstanceLocations.noBackups,
        ),
      },
    );
    await openSwitcher(tester);
    expect(find.text('learn.halkyon.eu'), findsWidgets);
    // Each account with where its instance says it keeps people's data.
    expect(find.text('Data: Switzerland\nNo backups'), findsOne);
    expect(find.byType(Flag), findsOne);
    await tester.tap(find.text('learn.example.org'));
    await tester.pumpAndSettle();
    expect(opened, [builtIn, other]);
    expect(tab('Home'), findsOneWidget, reason: 'a new app, on Home');

    await openSwitcher(tester);
    await tester.tap(find.byTooltip('Remove account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(forgotten, [builtIn]);
    expect(store.kept?.known, [other]);
  });
}
