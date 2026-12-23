import 'package:flag/flag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A signed-in person's app as a test makes one: who it is for, and the
/// way to Switch account.
class const _PersonApp(final SignedIn person) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: testLocalizationsDelegates,
    supportedLocales: HalkyonAppLocalizations.supportedLocales,
    home: Scaffold(
      body: Builder(
        builder: (context) => Column(
          children: [
            Text('Home of ${person.authUserId}'),
            TextButton(
              onPressed: () => showAccountSwitcher(context),
              child: const Text('Switch account'),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  final builtIn = Instance.parse('learn.halkyon.eu')!;
  final other = Instance.parse('learn.example.org')!;
  late MemoryInstanceStore store;
  late List<Instance> opened;
  late List<TestAppDependencies> dependencies;
  late List<Instance> forgotten;
  late MemoryDocumentShelf shelf;

  setUp(() {
    store = MemoryInstanceStore();
    opened = [];
    dependencies = [];
    forgotten = [];
    shelf = MemoryDocumentShelf();
  });

  /// Starts the app on a device that [usedBefore] the choice existed, with
  /// [answering] instances answering a check, saying where they keep data
  /// as [locations] has it, and nobody signed in on each where [signedOut]
  /// (a device starting there); the app is build [build], and each
  /// instance answering works with builds from its [minimums] on.
  Future<InstanceChoice> start(
    WidgetTester tester, {
    bool usedBefore = false,
    bool signedOut = false,
    Set<Instance> answering = const {},
    Map<Instance, InstanceLocations> locations = const {},
    Map<Instance, int> minimums = const {},
    int? appBuild = 10,
    SubdivisionNames subdivisionNames = const MemorySubdivisionNames({}),
    AppFrame? frame,
    InstanceChoice? only,
  }) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final choice =
        only ??
        InstanceChoice(
          store,
          builtIn: builtIn,
          forget: (instance) async => forgotten.add(instance),
          sharesStorage: (a, b) => false,
        );
    if (only == null) {
      await choice.load(usedBefore: usedBefore);
    }
    await tester.pumpWidget(
      InstanceGate(
        frame: frame ?? testFrame(),
        choice: choice,
        checker: FakeInstanceChecker(answering, locations, minimums),
        appBuild: appBuild,
        shelf: shelf,
        countryNames: MemoryCountryNames(const {
          'CH': {'en': 'Switzerland'},
          'DE': {'en': 'Germany'},
          'US': {'en': 'United States'},
        }),
        subdivisionNames: subdivisionNames,
        readLook: () async => (themeMode: ThemeMode.light, locale: null),
        open: (instance) async {
          opened.add(instance);
          final opening = TestAppDependencies(
            serverName: instance.name,
            gateway: FakeAuthGateway(
              status: signedOut ? const SignedOut() : FakeAuthGateway.person,
            ),
          );
          dependencies.add(opening);
          return opening;
        },
        app: SessionGate(
          look: (context) => (themeMode: ThemeMode.light, locale: null),
          app: _PersonApp.new,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return choice;
  }

  testWidgets('an app with a name of its own greets with that name alone, '
      "in its own colour (Halkyon Days' ADR 0045, D18)", (tester) async {
    final strawberry = AppFrame(
      name: (context) => 'Myrmex',
      product: (context) => 'Myrmex',
      productAlone: true,
      icon: testIcon,
      exampleAddress: 'myrmex.example.org',
      firstStartSubtitle: (context) => 'Choose the instance.',
      theme: (brightness) =>
          appTheme(brightness, primary: AppPrimary.strawberry),
      localizationsDelegates: testLocalizationsDelegates,
      supportedLocales: HalkyonAppLocalizations.supportedLocales,
      launchScreen: const SizedBox(),
    );
    await start(tester, signedOut: true, frame: strawberry);

    expect(find.bySemanticsLabel('Welcome to Myrmex'), findsOneWidget);
    expect(find.text('Halkyon'), findsNothing);
    expect(
      tester.widget<Text>(find.text('Myrmex')).style?.color,
      AppPrimary.strawberry.deep,
    );
  });

  Future<void> openSwitcher(WidgetTester tester) async {
    await tester.tap(find.text('Switch account'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new install asks for the instance first, opens the '
      "build's in one tap, and asks how to start there", (tester) async {
    await start(tester, signedOut: true);

    // The wordmark says it to screen readers, naming the app.
    expect(find.bySemanticsLabel('Welcome to Halkyon Test'), findsOneWidget);
    expect(
      find.text('Choose the instance to keep your notes on.'),
      findsOneWidget,
      reason: "the app's own words",
    );
    expect(opened, isEmpty, reason: 'nothing made anywhere yet');
    expect(find.byType(TextField), findsNothing, reason: 'no address asked');

    await tester.tap(find.text('learn.halkyon.eu'));
    await tester.pumpAndSettle();

    expect(opened, [builtIn]);
    expect(find.text('Start on learn.halkyon.eu:'), findsOneWidget);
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

  testWidgets('an instance may say where more precisely: a state, a region', (
    tester,
  ) async {
    await start(
      tester,
      answering: {builtIn},
      locations: {
        builtIn: const InstanceLocations(data: 'US-CA', backups: 'DE-BY'),
      },
      subdivisionNames: const MemorySubdivisionNames({
        'DE-BY': {'en': 'Bavaria'},
        'US-CA': {'en': 'California'},
      }),
    );

    expect(
      find.text(
        'Data: California, United States\nBackups: Bavaria, Germany (EU)',
      ),
      findsOne,
    );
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
    expect(
      find.widgetWithText(TextField, 'test.example.org'),
      findsOneWidget,
      reason: "the app's example address as the hint",
    );

    await tester.enterText(find.byType(TextField), 'nowhere.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('No instance of Halkyon Test answers at nowhere.example.org.'),
      findsOneWidget,
    );
    expect(opened, isEmpty);

    await tester.enterText(find.byType(TextField), 'learn.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(opened, [other]);
  });

  testWidgets('an instance over plain HTTP is refused before anything is '
      'sent there', (tester) async {
    await start(tester, answering: {other});
    await tester.tap(find.text('Another instance'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'http://learn.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('reaches instances over HTTPS only'),
      findsOneWidget,
    );
    expect(opened, isEmpty);
  });

  testWidgets('a single word is no address, said at once rather than looked '
      "for (the developer's review, 9 Nov 2026)", (tester) async {
    await start(tester, answering: {other});
    await tester.tap(find.text('Another instance'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'todo');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text("This isn't an address."), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(opened, isEmpty);
  });

  testWidgets('an instance kept from before over plain HTTP is never opened: '
      'another is used, or it is removed', (tester) async {
    final insecure = Instance.parse('http://learn.example.net')!;
    store = MemoryInstanceStore((
      current: insecure,
      known: [builtIn, insecure],
    ));
    await start(tester, answering: {builtIn});

    expect(opened, isEmpty, reason: 'nothing sent over plain HTTP');
    expect(find.textContaining('learn.example.net is reached over'), findsOne);

    await tester.tap(find.text('Use another instance'));
    await tester.pumpAndSettle();
    expect(opened, [builtIn]);
    expect(store.kept?.known, [builtIn, insecure], reason: 'kept, unused');
    expect(forgotten, isEmpty);
  });

  testWidgets('an instance kept from before over plain HTTP can be removed '
      'from the device', (tester) async {
    final insecure = Instance.parse('http://learn.example.net')!;
    store = MemoryInstanceStore((
      current: insecure,
      known: [insecure],
    ));
    await start(tester, answering: {builtIn});

    await tester.tap(find.text('Remove from this device'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(forgotten, [insecure]);
    expect(opened, [builtIn]);
    expect(store.kept?.known, [builtIn]);
  });

  testWidgets('an install from before goes on without asking', (tester) async {
    await start(tester, usedBefore: true);

    expect(opened, [builtIn]);
    expect(find.text('Home of person-1'), findsOneWidget);
  });

  testWidgets('Switch account moves between the accounts on the device, '
      'closing the app on the one before, and removes one not in '
      'use', (tester) async {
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
    expect(find.text('Signed in'), findsOne, reason: 'the account in use');
    await tester.tap(find.text('learn.example.org'));
    await tester.pumpAndSettle();
    expect(opened, [builtIn, other]);
    expect(dependencies.first.disposed, isTrue);
    expect(find.text('Home of person-1'), findsOneWidget);

    await openSwitcher(tester);
    await tester.tap(find.byTooltip('Remove account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(forgotten, [builtIn]);
    expect(store.kept?.known, [other]);
  });

  testWidgets("a web app's one instance, the one serving it, opens at once "
      'and offers no other (ADR 0046, D10)', (tester) async {
    final choice = InstanceChoice.only(other);
    await start(tester, answering: {other}, signedOut: true, only: choice);

    expect(choice.switchable, isFalse);
    expect(choice.known, [other]);
    expect(opened, [other], reason: 'no first start choosing one');
    expect(find.text('Start on learn.example.org:'), findsOneWidget);
    expect(find.text('Use another instance'), findsNothing);
  });

  testWidgets('signed out, the start screen names the instance and offers '
      'another, through Switch account', (tester) async {
    store = MemoryInstanceStore((
      current: builtIn,
      known: [builtIn],
    ));
    await start(tester, answering: {builtIn, other}, signedOut: true);

    expect(find.text('Start on learn.halkyon.eu:'), findsOneWidget);
    await tester.tap(find.text('Use another instance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add account'));
    await tester.pumpAndSettle();
    expect(
      find.text('Choose the instance for the account to add.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'learn.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(opened, [builtIn, other]);
    expect(find.text('Start on learn.example.org:'), findsOneWidget);
  });

  testWidgets("an instance whose app doesn't open says so, and tries "
      'again', (tester) async {
    store = MemoryInstanceStore((
      current: builtIn,
      known: [builtIn],
    ));
    final choice = InstanceChoice(
      store,
      builtIn: builtIn,
      forget: (instance) async {},
      sharesStorage: (a, b) => false,
    );
    await choice.load(usedBefore: false);
    var attempts = 0;
    await tester.pumpWidget(
      InstanceGate(
        frame: testFrame(),
        choice: choice,
        checker: FakeInstanceChecker(),
        appBuild: 10,
        shelf: shelf,
        countryNames: MemoryCountryNames(const {}),
        readLook: () async => (themeMode: ThemeMode.light, locale: null),
        open: (instance) async {
          if (++attempts == 1) {
            throw StateError('disk unavailable');
          }
          return TestAppDependencies();
        },
        app: const Directionality(
          textDirection: TextDirection.ltr,
          child: Text('the app'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Couldn't open the app on learn.halkyon.eu."), findsOne);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('the app'), findsOne);
  });

  testWidgets("an instance whose app doesn't open can be left for another, "
      'kept on the device', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    store = MemoryInstanceStore((
      current: builtIn,
      known: [builtIn],
    ));
    final choice = InstanceChoice(
      store,
      builtIn: builtIn,
      forget: (instance) async => forgotten.add(instance),
      sharesStorage: (a, b) => false,
    );
    await choice.load(usedBefore: false);
    await tester.pumpWidget(
      InstanceGate(
        frame: testFrame(),
        choice: choice,
        checker: FakeInstanceChecker({other}),
        appBuild: 10,
        shelf: shelf,
        countryNames: MemoryCountryNames(const {}),
        readLook: () async => (themeMode: ThemeMode.light, locale: null),
        open: (instance) async {
          opened.add(instance);
          // The build's own instance is gone, as learn.halkyon.li went.
          if (instance == builtIn) {
            throw StateError('no server');
          }
          return TestAppDependencies();
        },
        app: const Directionality(
          textDirection: TextDirection.ltr,
          child: Text('the app'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Couldn't open the app on learn.halkyon.eu."), findsOne);

    await tester.tap(find.text('Use another instance'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'learn.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('the app'), findsOne);
    expect(opened, [builtIn, other]);
    expect(choice.current, other);
    expect(
      choice.known,
      [builtIn, other],
      reason: 'its account stays, to come back to or remove',
    );
    expect(forgotten, isEmpty);
  });

  // The oldest build an instance still works with (its basics'
  // `minimum_app_build`): an older app is held at a screen in its place,
  // and one that can't ask goes on, under the minimum it last read (the
  // developer's, 15 Dec 2026).
  group('an app older than its instance works with', () {
    const tooOld =
        'This version of Halkyon Test is too old for learn.halkyon.eu. '
        'Update it to go on: nothing on this device is lost.';

    testWidgets('is held at a screen saying so, the app closed', (
      tester,
    ) async {
      await start(
        tester,
        usedBefore: true,
        answering: {builtIn},
        minimums: {builtIn: 11},
      );

      expect(find.text(tooOld), findsOne);
      expect(find.textContaining('Home of'), findsNothing);
      expect(dependencies.every((each) => each.disposed), isTrue);
    });

    testWidgets("opens as ever from the instance's oldest build on", (
      tester,
    ) async {
      await start(
        tester,
        usedBefore: true,
        answering: {builtIn},
        minimums: {builtIn: 10},
      );

      expect(find.textContaining('Home of'), findsOne);
      expect(find.text(tooOld), findsNothing);
    });

    testWidgets('opens as ever where the instance is out of reach and '
        'nothing was read before', (tester) async {
      await start(tester, usedBefore: true);

      expect(find.textContaining('Home of'), findsOne);
    });

    testWidgets('is held under the minimum last read while the instance is '
        'out of reach, opening nothing', (tester) async {
      await start(
        tester,
        usedBefore: true,
        answering: {builtIn},
        minimums: {builtIn: 11},
      );
      await tester.pumpWidget(const SizedBox());
      opened.clear();

      await start(tester, usedBefore: true);

      expect(find.text(tooOld), findsOne);
      expect(opened, isEmpty);
    });

    testWidgets('opens once Check again finds the instance taking it', (
      tester,
    ) async {
      final minimums = {builtIn: 11};
      await start(
        tester,
        usedBefore: true,
        answering: {builtIn},
        minimums: minimums,
      );
      minimums[builtIn] = 10;

      await tester.tap(find.text('Check again'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Home of'), findsOne);
    });

    testWidgets('offers Switch account', (tester) async {
      await start(
        tester,
        usedBefore: true,
        answering: {builtIn},
        minimums: {builtIn: 11},
      );

      await tester.tap(find.text('Switch account'));
      await tester.pumpAndSettle();

      expect(find.text('Accounts'), findsOne);
    });

    testWidgets("is never held where it doesn't know its build (a "
        'development build)', (tester) async {
      await start(
        tester,
        usedBefore: true,
        answering: {builtIn},
        minimums: {builtIn: 99},
        appBuild: null,
      );

      expect(find.textContaining('Home of'), findsOne);
    });
  });
}
