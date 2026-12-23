import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

/// A signed-in person's app as a test makes one: whose it is, and the
/// account's tiles.
class const _PersonApp(final SignedIn person) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    localizationsDelegates: testLocalizationsDelegates,
    supportedLocales: HalkyonAppLocalizations.supportedLocales,
    home: Scaffold(
      body: ListView(
        children: [
          Text('App of ${person.authUserId}'),
          const AccountTiles(deleteMessage: 'Your notes are deleted.'),
        ],
      ),
    ),
  );
}

const _password = 'correct horse battery';

/// *Keep me signed in* (Halkyon's ADR 0046, D14): a box on the browser's
/// sign-in screens, unticked at every sign-in, and a switch in Settings.
void main() {
  late FakeAuthGateway gateway;
  late TestAppDependencies dependencies;
  late FakeSignInKeeping keeping;

  setUp(() {
    gateway = FakeAuthGateway(status: const SignedOut());
    keeping = FakeSignInKeeping();
    dependencies = TestAppDependencies(gateway: gateway)..keeping = keeping;
  });

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppFrameScope(
        frame: testFrame(),
        child: AppScope(
          dependencies: dependencies,
          child: SessionGate(
            look: (context) => (themeMode: ThemeMode.light, locale: null),
            app: _PersonApp.new,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Finder box() => find.widgetWithText(CheckboxListTile, 'Keep me signed in');

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(FilledButton, label).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// Signs in with a password as Anna, ticking the box where [tick].
  Future<String> signInWithPassword(
    WidgetTester tester, {
    required bool tick,
  }) async {
    final anna = dependencies.passwordGateway.addAccount(
      'anna@example.org',
      password: _password,
      crypto: dependencies.crypto,
    );
    await start(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<CheckboxListTile>(box()).value,
      isFalse,
      reason: 'unticked at every sign-in',
    );
    if (tick) {
      await tester.tap(box());
      await tester.pumpAndSettle();
    }
    await tester.enterText(field('Email address'), 'anna@example.org');
    await tester.enterText(field('Password'), _password);
    await tapButton(tester, 'Continue');
    await tester.enterText(
      field('Code from your authenticator app'),
      fakeTotpCode,
    );
    await tapButton(tester, 'Sign in');
    expect(find.text('App of ${anna.person}'), findsOneWidget);
    return anna.person;
  }

  group('signing in with a password', () {
    testWidgets('hands the box to the keeping, unticked as it opens and as '
        'it is ticked', (tester) async {
      await signInWithPassword(tester, tick: true);

      expect(keeping.chosen, [false, true]);
    });

    testWidgets('left unticked, hands that over', (tester) async {
      await signInWithPassword(tester, tick: false);

      expect(keeping.chosen, [false]);
    });

    testWidgets('closed without signing in, takes the choice back', (
      tester,
    ) async {
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(box());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(keeping.chosen, [false, true, null]);
    });

    testWidgets("a waiting account's wait takes the sheet's place, the "
        'choice going with it', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: _password,
        crypto: dependencies.crypto,
      );
      dependencies.passwordGateway.accountWaits[anna.person] = fakeWaitOf(
        anna.person,
        handle: 'anna',
      );
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(box());
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'anna@example.org');
      await tester.enterText(field('Password'), _password);
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Sign in');

      expect(find.text('Code from your authenticator app'), findsNothing);
      expect(keeping.chosen, [false, true]);
    });

    testWidgets('on a device, no box: its keyring keeps everyone signed in', (
      tester,
    ) async {
      dependencies.keeping = const DeviceSignInKeeping();
      await start(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Keep me signed in'), findsNothing);
    });
  });

  group("Settings' switch", () {
    Future<void> startSignedIn(WidgetTester tester) async {
      final keeps = dependencies.keeping;
      gateway = FakeAuthGateway();
      dependencies = TestAppDependencies(gateway: gateway)..keeping = keeps;
      await start(tester);
    }

    Finder toggle() => find.widgetWithText(SwitchListTile, 'Keep me signed in');

    testWidgets('shows whether the session is kept, and changes it', (
      tester,
    ) async {
      keeping.isKept = true;
      await startSignedIn(tester);
      expect(tester.widget<SwitchListTile>(toggle()).value, isTrue);

      await tester.tap(toggle());
      await tester.pumpAndSettle();

      expect(keeping.choices, [false]);
      expect(tester.widget<SwitchListTile>(toggle()).value, isFalse);

      await tester.tap(toggle());
      await tester.pumpAndSettle();

      expect(keeping.choices, [false, true]);
      expect(tester.widget<SwitchListTile>(toggle()).value, isTrue);
    });

    testWidgets('a browser refusing says so, the switch as it was', (
      tester,
    ) async {
      await startSignedIn(tester);
      keeping.failure = Exception('storage refused');

      await tester.tap(toggle());
      await tester.pumpAndSettle();

      expect(
        find.text("This browser couldn't keep you signed in."),
        findsOneWidget,
      );
      expect(tester.widget<SwitchListTile>(toggle()).value, isFalse);
    });

    testWidgets('on a device, no switch', (tester) async {
      dependencies.keeping = const DeviceSignInKeeping();
      await startSignedIn(tester);

      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Keep me signed in'), findsNothing);
    });
  });
}
