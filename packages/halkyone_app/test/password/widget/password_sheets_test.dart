import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A signed-in person's app as a test makes one: whose it is.
class const _PersonApp(final SignedIn person) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(body: Text('App of ${person.authUserId}')),
  );
}

void main() {
  late FakeAuthGateway gateway;
  late TestAppDependencies dependencies;

  setUp(() {
    gateway = FakeAuthGateway(status: const SignedOut());
    dependencies = TestAppDependencies(gateway: gateway);
  });

  /// Starts signed out, on a phone tall enough for every sheet.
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

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(FilledButton, label).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// The labels of the fields asking for words of the recovery phrase.
  List<String> wordLabels() => [
    for (final element in find.byType(TextField).evaluate())
      if ((element.widget as TextField).decoration?.labelText case final label?
          when label.startsWith('Word '))
        label,
  ];

  /// Types the recovery phrase's words the check asks for, or [wrong] in
  /// each.
  Future<void> typeCheckedWords(
    WidgetTester tester,
    String phrase, {
    String? wrong,
  }) async {
    final words = wordsOf(phrase);
    for (final label in wordLabels()) {
      await tester.enterText(
        field(label),
        wrong ?? words[int.parse(label.substring('Word '.length)) - 1],
      );
    }
  }

  group('signed out', () {
    testWidgets('offers a passkey where the device has them, and says when '
        'there is none for the instance (ADR 0084, D15)', (tester) async {
      dependencies.passkeys.isSupported = true;
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign in with a passkey'));
      await tester.pumpAndSettle();

      expect(
        find.text('Your password manager has no passkey for this instance.'),
        findsOneWidget,
      );
      expect(gateway.status, const SignedOut());
    });

    testWidgets('signs in with the address, the password and a code, the '
        'keys kept on the device', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      await start(tester);
      expect(find.text('Create an account'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'anna@example.org');
      await tester.enterText(field('Password'), 'correct horse');
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from your authenticator app'),
        '000000',
      );
      await tapButton(tester, 'Sign in');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );

      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Sign in');

      expect(find.text('App of ${anna.person}'), findsOneWidget);
      expect(dependencies.keys.kept.keys, [anna.person]);
      expect(dependencies.addresses.addresses[anna.person], 'anna@example.org');
    });

    group('warns, before the app opens, that a session was ended for its '
        'wrong proofs', () {
      late FakePasswordAccount anna;

      Future<void> signInAsAnna(WidgetTester tester) async {
        anna = dependencies.passwordGateway.addAccount(
          'anna@example.org',
          password: 'correct horse',
          crypto: dependencies.crypto,
        )..sessionEndedForProofsAt = DateTime.utc(2026, 10, 19, 8, 30);
        await start(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
        await tester.pumpAndSettle();
        await tester.enterText(field('Email address'), 'anna@example.org');
        await tester.enterText(field('Password'), 'correct horse');
        await tapButton(tester, 'Continue');
        await tester.enterText(
          field('Code from your authenticator app'),
          fakeTotpCode,
        );
        await tapButton(tester, 'Sign in');
      }

      testWidgets('saying when, then dismissed', (tester) async {
        await signInAsAnna(tester);

        expect(find.text('Someone tried your password'), findsOneWidget);
        expect(find.textContaining('2026'), findsOneWidget);
        expect(find.textContaining('change your password'), findsOneWidget);
        expect(find.text('App of ${anna.person}'), findsNothing);

        await tapButton(tester, 'Dismiss');
        expect(find.text('App of ${anna.person}'), findsOneWidget);
        expect(anna.sessionEndedForProofsAt, isNull);
      });

      testWidgets('or kept for later', (tester) async {
        await signInAsAnna(tester);

        await tester.tap(find.widgetWithText(TextButton, 'Remind me later'));
        await tester.pumpAndSettle();
        expect(find.text('App of ${anna.person}'), findsOneWidget);
        expect(anna.sessionEndedForProofsAt, isNotNull);
      });
    });

    testWidgets('an account never finished signs in with a code by mail, '
        'then sets up its authenticator and keeps its recovery '
        'codes', (tester) async {
      final carla = dependencies.passwordGateway.addAccount(
        'carla@example.org',
        password: 'battery staple',
        crypto: dependencies.crypto,
        finished: false,
      );
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'carla@example.org');
      await tester.enterText(field('Password'), 'battery staple');
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Sign in');

      expect(find.textContaining('never finished'), findsOneWidget);
      await tester.enterText(
        field('Code from the email'),
        dependencies.passwordGateway.codeFor('carla@example.org'),
      );
      await tapButton(tester, 'Sign in');

      expect(find.byType(QrCodeView), findsOneWidget);
      expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      expect(find.text('1. AAAA-0001'), findsOneWidget);
      await tester.tap(find.text('Save as a file'));
      await tester.pumpAndSettle();
      expect(dependencies.fileSaver.saved.single.name, contains('codes'));
      expect(
        utf8.decode(dependencies.fileSaver.saved.single.bytes),
        startsWith('1. AAAA-0001\n2. AAAA-0002'),
      );
      await tapButton(tester, "I've kept them");

      expect(find.text('App of ${carla.person}'), findsOneWidget);
      expect(carla.finished, isTrue);
    });

    testWidgets('a lost authenticator: asks for its reset with a code by '
        'mail, saying when it takes effect', (tester) async {
      dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'anna@example.org');
      await tester.enterText(field('Password'), 'correct horse');
      await tapButton(tester, 'Continue');
      await tester.tap(find.text('Lost your authenticator?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset with a code by email'));
      await tester.pumpAndSettle();
      await tester.enterText(
        field('Code from the email'),
        dependencies.passwordGateway.codeFor('anna@example.org'),
      );
      await tapButton(tester, 'Reset');

      expect(
        find.textContaining('Your authenticators are reset on'),
        findsOneWidget,
      );
    });

    testWidgets('creates an account: the phrase written down and checked '
        'before the code, the handle chosen while it travels (ADR 0020, '
        'D29), then the authenticator', (tester) async {
      await start(tester);
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'ben@example.org');
      await tapButton(tester, 'Continue');
      await tester.enterText(field('New password'), 'a new password');
      await tester.enterText(field('New password again'), 'another');
      await tapButton(tester, 'Continue');
      expect(find.text('The two passwords differ.'), findsOneWidget);
      await tester.enterText(field('New password again'), 'a new password');
      await tapButton(tester, 'Continue');

      expect(find.text('Your recovery phrase'), findsOneWidget);
      expect(find.text('1. abandon', findRichText: true), findsOneWidget);
      expect(
        dependencies.passwordGateway.mailed,
        isEmpty,
        reason: 'nothing reaches the instance before the phrase is checked',
      );
      await tapButton(tester, "I've written it down");
      expect(wordLabels(), hasLength(3));
      await typeCheckedWords(tester, fakePhrase, wrong: 'wrong');
      await tapButton(tester, 'Continue');
      expect(
        find.text(
          "These aren't the words. Look again at what you wrote down.",
        ),
        findsOneWidget,
      );
      await typeCheckedWords(tester, fakePhrase);
      await tapButton(tester, 'Continue');

      expect(
        find.textContaining('A code is on its way to ben@example.org.'),
        findsOneWidget,
      );
      await tester.enterText(field('Handle'), 'admin');
      await tester.pump();
      expect(find.text('Checking…'), findsOneWidget);
      await tester.pump(HandleCheckCubit.pause);
      await tester.pumpAndSettle();
      expect(
        find.text('This handle is kept for the instance.'),
        findsOneWidget,
      );
      // A handle refused goes no further.
      await tapButton(tester, 'Continue');
      expect(field('Code from the email'), findsNothing);
      await tester.enterText(field('Handle'), 'ben');
      await tester.pump(HandleCheckCubit.pause);
      await tester.pumpAndSettle();
      expect(find.text('@ben is free'), findsOneWidget);
      await tapButton(tester, 'Continue');

      await tester.enterText(
        field('Code from the email'),
        dependencies.passwordGateway.codeFor('ben@example.org'),
      );
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      await tapButton(tester, "I've kept them");

      final ben = dependencies.passwordGateway.accounts['ben@example.org']!;
      expect(find.text('App of ${ben.person}'), findsOneWidget);
      expect(ben.password, 'a new password');
      expect(ben.finished, isTrue);
      expect(dependencies.keys.kept.keys, [ben.person]);
      expect(dependencies.passwordGateway.handles[ben.person], 'ben');
    });

    testWidgets('a handle taken while the code travels is asked again, the '
        'code kept', (tester) async {
      await start(tester);
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'ben@example.org');
      await tapButton(tester, 'Continue');
      await tester.enterText(field('New password'), 'a new password');
      await tester.enterText(field('New password again'), 'a new password');
      await tapButton(tester, 'Continue');
      await tapButton(tester, "I've written it down");
      await typeCheckedWords(tester, fakePhrase);
      await tapButton(tester, 'Continue');
      await tester.enterText(field('Handle'), 'ben');
      await tester.pump(HandleCheckCubit.pause);
      await tester.pumpAndSettle();
      await tapButton(tester, 'Continue');
      dependencies.passwordGateway.handles['someone-else'] = 'ben';

      final code = dependencies.passwordGateway.codeFor('ben@example.org');
      await tester.enterText(field('Code from the email'), code);
      await tapButton(tester, 'Continue');
      expect(find.text('Someone else has this handle.'), findsOneWidget);
      await tester.enterText(field('Handle'), 'ben_k');
      await tester.pump(HandleCheckCubit.pause);
      await tester.pumpAndSettle();
      expect(find.text('Someone else has this handle.'), findsNothing);
      await tapButton(tester, 'Continue');
      await tester.enterText(field('Code from the email'), code);
      await tapButton(tester, 'Continue');

      expect(field('Code from your authenticator app'), findsOneWidget);
    });

    testWidgets('gets back in with the recovery phrase', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'forgotten',
        crypto: dependencies.crypto,
      );
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot your password?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I have my recovery phrase'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'anna@example.org');
      await tester.enterText(field('Recovery phrase'), fakePhrase);
      await tester.enterText(field('New password'), 'remembered at last');
      await tester.enterText(field('New password again'), 'remembered at last');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Sign in');

      expect(find.text('App of ${anna.person}'), findsOneWidget);
      expect(anna.password, 'remembered at last');
    });

    /// Signs in as far as the code: the sign-in sheet, [address] and
    /// [password] entered.
    Future<void> credentials(
      WidgetTester tester, {
      String address = 'anna@example.org',
      String password = 'correct horse',
    }) async {
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), address);
      await tester.enterText(field('Password'), password);
      await tapButton(tester, 'Continue');
    }

    testWidgets("refuses an instance that can't prove it knows the "
        'password, signing nobody in', (tester) async {
      dependencies.passwordGateway
        ..addAccount(
          'anna@example.org',
          password: 'correct horse',
          crypto: dependencies.crypto,
        )
        ..provesPassword = false;
      await start(tester);
      await credentials(tester);
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Sign in');

      expect(
        find.textContaining("The instance couldn't prove it knows your"),
        findsOneWidget,
      );
      expect(find.textContaining('App of'), findsNothing);
      expect(dependencies.keys.kept, isEmpty);
    });

    testWidgets('a lost authenticator: asks for its reset with the recovery '
        'phrase, saying when it takes effect', (tester) async {
      dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      await start(tester);
      await credentials(tester);
      await tester.tap(find.text('Lost your authenticator?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset with your recovery phrase'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Recovery phrase'), otherFakePhrase);
      await tapButton(tester, 'Reset');
      expect(
        find.text("The address or the recovery phrase isn't right."),
        findsOneWidget,
      );

      await tester.enterText(field('Recovery phrase'), fakePhrase);
      await tapButton(tester, 'Reset');

      expect(
        find.textContaining('Your authenticators are reset on'),
        findsOneWidget,
      );
    });

    testWidgets('once the reset of the authenticators took effect, the '
        'password alone signs in, an authenticator set up first', (
      tester,
    ) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      )..authenticatorReset = DateTime.utc(2026, 9, 30);
      await start(tester);
      await credentials(tester);
      await tester.tap(find.text('Lost your authenticator?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in without a code'));
      await tester.pumpAndSettle();

      expect(find.byType(QrCodeView), findsOneWidget);
      expect(find.textContaining('App of'), findsNothing);
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      expect(find.text('1. AAAA-0001'), findsOneWidget);
      await tapButton(tester, "I've kept them");

      expect(find.text('App of ${anna.person}'), findsOneWidget);
      expect(anna.finished, isTrue);
    });

    testWidgets("without the phrase: a code by mail starts the account's "
        'reset, saying from when', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'forgotten',
        crypto: dependencies.crypto,
      );
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot your password?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset my account'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'anna@example.org');
      await tapButton(tester, 'Continue');
      await tester.enterText(field('Code from the email'), 'CODE-9');
      await tapButton(tester, 'Reset');
      expect(find.text("This code isn't right."), findsOneWidget);

      await tester.enterText(
        field('Code from the email'),
        dependencies.passwordGateway.codeFor('anna@example.org'),
      );
      await tapButton(tester, 'Reset');

      expect(
        find.textContaining('Your account can be reset from'),
        findsOneWidget,
      );
      expect(anna.accountReset, isNotNull);
      expect(anna.password, 'forgotten');
      await tapButton(tester, 'Done');
      expect(find.textContaining('App of'), findsNothing);
    });

    testWidgets('finishes a reset that took effect: new keys, a new phrase '
        'written down and checked, an authenticator, then signed in', (
      tester,
    ) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'forgotten',
        crypto: dependencies.crypto,
      )..accountReset = DateTime.utc(2026, 9, 30);
      final keysBefore = anna.passwordKeys;
      await start(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot your password?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish a reset'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'anna@example.org');
      expect(
        find.textContaining('your account gets new keys'),
        findsOneWidget,
      );
      await tapButton(tester, 'Continue');

      await tester.enterText(field('New password'), 'a new start again');
      await tester.enterText(field('New password again'), 'a new start again');
      await tapButton(tester, 'Continue');
      expect(find.text('Your recovery phrase'), findsOneWidget);
      await tapButton(tester, "I've written it down");
      await typeCheckedWords(tester, fakePhrase);
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from the email'),
        dependencies.passwordGateway.codeFor('anna@example.org'),
      );
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      await tapButton(tester, "I've kept them");

      expect(find.text('App of ${anna.person}'), findsOneWidget);
      expect(anna.password, 'a new start again');
      expect(anna.passwordKeys, isNot(same(keysBefore)));
      expect(anna.accountReset, isNull);
      expect(anna.finished, isTrue);
    });
  });

  group('the account section', () {
    Future<void> show(WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: ListView(children: const [AccountSecuritySection()]),
          ),
          dependencies: dependencies,
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Signs in the person of an account at gina@example.org without a
    /// password, as codes by mail left accounts; their id.
    String signInGina() {
      final person = dependencies.passwordGateway
          .addAddressOnly('gina@example.org')
          .person;
      gateway.signIn(person);
      return person;
    }

    testWidgets('offers a password to one signed in with an address and '
        'none yet', (tester) async {
      signInGina();
      await show(tester);

      expect(find.text('Set up a password'), findsOneWidget);
      expect(find.text('Change password'), findsNothing);

      // What it is, behind its question mark (decided 3 Nov 2026).
      const what =
          'Sign in with your email address, a password and an '
          'authenticator app.';
      expect(find.text(what), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ExplainedTitle, 'Set up a password'),
          matching: find.byType(HelpButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(what), findsOneWidget);
    });

    testWidgets('offers none to one without an address: a code mailed to '
        'their own is the only proof (ADR 0020, D36)', (tester) async {
      gateway.signIn('ada');
      await show(tester);

      expect(find.text('Set up a password'), findsNothing);
      expect(find.text('Change password'), findsNothing);
    });

    /// Sets up a password for the person signed in, up to the step after
    /// the phrase, typing the address the device doesn't know.
    Future<void> setUpPassword(WidgetTester tester) async {
      await show(tester);
      await tester.tap(find.text('Set up a password'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Email address'), 'gina@example.org');
      await tapButton(tester, 'Continue');
      await tester.enterText(field('New password'), 'a new password');
      await tester.enterText(field('New password again'), 'a new password');
      await tapButton(tester, 'Continue');
      await tapButton(tester, "I've written it down");
      await typeCheckedWords(tester, fakePhrase);
      await tapButton(tester, 'Continue');
    }

    testWidgets('asks one signed in without a handle for their first with '
        'the password (ADR 0020, D28)', (tester) async {
      final person = signInGina();
      await setUpPassword(tester);

      await tester.enterText(field('Handle'), 'gina');
      await tester.pump(HandleCheckCubit.pause);
      await tester.pumpAndSettle();
      expect(find.text('@gina is free'), findsOneWidget);
      await tapButton(tester, 'Continue');
      await tester.enterText(
        field('Code from the email'),
        dependencies.passwordGateway.codeFor('gina@example.org'),
      );
      await tapButton(tester, 'Continue');

      expect(field('Code from your authenticator app'), findsOneWidget);
      expect(dependencies.passwordGateway.handles[person], 'gina');
    });

    testWidgets('asks no handle of one who has one', (tester) async {
      final person = signInGina();
      dependencies.passwordGateway.handles[person] = 'gina';
      await setUpPassword(tester);

      expect(field('Handle'), findsNothing);
      expect(field('Code from the email'), findsOneWidget);
    });

    testWidgets('warns that a session was ended for its wrong proofs, until '
        'dismissed', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      final passwords = dependencies.passwords;
      await passwords.enter(
        await passwords.signIn(
          await passwords.unlock('anna@example.org', 'correct horse'),
          totpCode: fakeTotpCode,
          language: 'en',
        ),
      );
      anna.sessionEndedForProofsAt = DateTime.utc(2026, 10, 19, 8, 30);
      await show(tester);

      expect(find.text('Someone tried your password'), findsOneWidget);
      expect(find.textContaining('change your password'), findsOneWidget);
      // The change the warning suggests is right below it.
      expect(find.text('Change password'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('Someone tried your password'), findsNothing);
      expect(anna.sessionEndedForProofsAt, isNull);
    });

    testWidgets('once set up, changes the password and adds an authenticator '
        'only with the password and a code from one before', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      final passwords = dependencies.passwords;
      await passwords.enter(
        await passwords.signIn(
          await passwords.unlock('anna@example.org', 'correct horse'),
          totpCode: fakeTotpCode,
          language: 'en',
        ),
      );
      await show(tester);

      expect(find.text('Phone'), findsOneWidget);
      await tester.tap(find.text('Add an authenticator'));
      await tester.pumpAndSettle();
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from an authenticator you added before'),
        '000000',
      );
      await tapButton(tester, 'Continue');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      await tester.enterText(field('Current password'), 'wrong horse');
      await tester.enterText(
        field('Code from an authenticator you added before'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.authenticators.where((each) => each.confirmed), hasLength(1));
      await tester.enterText(field('Current password'), 'correct horse');
      await tapButton(tester, 'Continue');
      expect(anna.authenticators.where((each) => each.confirmed), hasLength(2));

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(field('New password'), 'better horses');
      await tester.enterText(field('New password again'), 'better horses');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Change password');

      expect(anna.password, 'better horses');
      expect(
        find.text('Password changed. Your other devices are signed out.'),
        findsOneWidget,
      );
    });

    testWidgets('makes a new recovery phrase only with the password and a '
        'code', (tester) async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      final passwords = dependencies.passwords;
      await passwords.enter(
        await passwords.signIn(
          await passwords.unlock('anna@example.org', 'correct horse'),
          totpCode: fakeTotpCode,
          language: 'en',
        ),
      );
      final before = anna.recoveryKeys;
      await show(tester);

      await tester.tap(find.text('New recovery phrase'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(wordsOf(otherFakePhrase).first),
        findsWidgets,
      );
      await tapButton(tester, "I've written it down");
      await typeCheckedWords(tester, otherFakePhrase);
      // A code alone, from a phone signed in with its authenticator.
      await tester.enterText(field('Current password'), 'wrong');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.recoveryKeys, same(before));

      await tester.enterText(field('Current password'), 'correct horse');
      await tapButton(tester, 'Continue');

      expect(anna.recoveryKeys, isNot(same(before)));
      expect(
        find.text('New recovery phrase set. The old one no longer works.'),
        findsOneWidget,
      );
    });

    /// Anna, signed in with her password and a code.
    Future<FakePasswordAccount> annaSignedIn() async {
      final anna = dependencies.passwordGateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: dependencies.crypto,
      );
      final passwords = dependencies.passwords;
      await passwords.enter(
        await passwords.signIn(
          await passwords.unlock('anna@example.org', 'correct horse'),
          totpCode: fakeTotpCode,
          language: 'en',
        ),
      );
      return anna;
    }

    testWidgets('shows the resets waiting, called off only with the '
        'password and a code', (tester) async {
      final anna = await annaSignedIn();
      anna
        ..authenticatorReset = DateTime.utc(2026, 10, 24, 12)
        ..accountReset = DateTime.utc(2026, 10, 25, 12);
      await show(tester);

      expect(find.text('A reset is waiting'), findsOneWidget);
      expect(
        find.textContaining('Your authenticators will be removed on'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Your account will get a new password'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(TextButton, 'Call it off'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        '000000',
      );
      await tapButton(tester, 'Call it off');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.accountReset, isNotNull);

      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Call it off');
      expect(find.text('A reset is waiting'), findsNothing);
      expect(anna.authenticatorReset, isNull);
      expect(anna.accountReset, isNull);
    });

    testWidgets('removes an authenticator only with the password and a code, '
        'and never the last', (tester) async {
      final anna = await annaSignedIn();
      final passwords = dependencies.passwords;
      final laptop = await passwords.enrol(name: 'Laptop', label: 'anna');
      await passwords.confirm(
        laptop.id,
        fakeTotpCode,
        password: 'correct horse',
        existingCode: fakeTotpCode,
      );
      await show(tester);

      await tester.tap(find.byTooltip('Remove').first);
      await tester.pumpAndSettle();
      expect(find.text('Remove Phone?'), findsOneWidget);
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        '000000',
      );
      await tapButton(tester, 'Remove');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.authenticators, hasLength(2));
      await tester.enterText(field('Current password'), 'wrong horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Remove');
      expect(anna.authenticators, hasLength(2));
      await tester.enterText(field('Current password'), 'correct horse');
      await tapButton(tester, 'Remove');
      expect(anna.authenticators.map((each) => each.name), ['Laptop']);

      await tester.tap(find.byTooltip('Remove'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Remove');

      expect(
        find.text("Your last authenticator can't go: every sign-in needs one."),
        findsOneWidget,
      );
      expect(anna.authenticators, hasLength(1));
    });

    testWidgets('adds a passkey only with the password and a code, keeping '
        'the one made while a code is mistyped, and removes it the same way '
        '(ADR 0084, D15)', (tester) async {
      dependencies.passkeys.isSupported = true;
      final anna = await annaSignedIn();
      await show(tester);

      await tester.tap(find.text('Add a passkey'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'Create passkey');
      expect(anna.passkeys, isEmpty);
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        '000000',
      );
      await tapButton(tester, 'Add a passkey');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.passkeys, isEmpty);
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Add a passkey');
      expect(anna.passkeys, hasLength(1));
      expect(
        dependencies.passkeys.asked.where((each) => each == 'create'),
        hasLength(1),
      );
      expect(find.text('Proton Pass'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove').last);
      await tester.pumpAndSettle();
      expect(find.text('Remove Proton Pass?'), findsOneWidget);
      await tester.enterText(field('Current password'), 'wrong horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Remove');
      expect(anna.passkeys, hasLength(1));
      await tester.enterText(field('Current password'), 'correct horse');
      await tapButton(tester, 'Remove');
      expect(anna.passkeys, isEmpty);
      expect(find.text('Proton Pass'), findsNothing);
    });

    testWidgets('offers to add no passkey where the device makes none', (
      tester,
    ) async {
      await annaSignedIn();
      await show(tester);
      expect(find.text('Add a passkey'), findsNothing);
    });

    testWidgets('makes new recovery codes only with the password and a code, '
        'the old ones gone', (tester) async {
      final anna = await annaSignedIn();
      await show(tester);

      await tester.tap(find.text('New recovery codes'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        '000000',
      );
      await tapButton(tester, 'Continue');
      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.recoveryCodes.first, 'AAAA-0001');
      await tester.enterText(field('Current password'), 'wrong horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');
      expect(anna.recoveryCodes.first, 'AAAA-0001');

      await tester.enterText(field('Current password'), 'correct horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Continue');

      expect(find.text('1. BBBB-0001'), findsOneWidget);
      expect(anna.recoveryCodes, isNot(contains('AAAA-0001')));
      await tapButton(tester, "I've kept them");
      expect(find.text('1. BBBB-0001'), findsNothing);
    });

    testWidgets('refuses a change of password with a wrong current one, '
        'nothing changing', (tester) async {
      final anna = await annaSignedIn();
      await show(tester);

      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Current password'), 'wrong horse');
      await tester.enterText(field('New password'), 'better horse');
      await tester.enterText(field('New password again'), 'better horse');
      await tester.enterText(
        field('Code from your authenticator app'),
        fakeTotpCode,
      );
      await tapButton(tester, 'Change password');

      expect(
        find.text("The address, the password or the code isn't right."),
        findsOneWidget,
      );
      expect(anna.password, 'correct horse');
    });
  });

  testWidgets("an account waiting for the instance's operator signs in to "
      "its wait, which takes the sheet's place (Halkyon's ADR 0021, "
      'D31)', (tester) async {
    final anna = dependencies.passwordGateway.addAccount(
      'anna@example.org',
      password: 'correct horse',
      crypto: dependencies.crypto,
    );
    dependencies.passwordGateway.accountWaits[anna.person] = fakeWaitOf(
      anna.person,
      handle: 'anna',
    ).standing(AccountWaitState.suspended);
    await start(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email address'), 'anna@example.org');
    await tester.enterText(field('Password'), 'correct horse');
    await tapButton(tester, 'Continue');
    await tester.enterText(
      field('Code from your authenticator app'),
      fakeTotpCode,
    );
    await tapButton(tester, 'Sign in');

    expect(
      find.text(
        'The operator of test.example.org has suspended your account. Only '
        'they can lift it.',
      ),
      findsOneWidget,
    );
    expect(find.text('Code from your authenticator app'), findsNothing);
    expect(
      find.text("The address, the password or the code isn't right."),
      findsNothing,
    );
    expect(gateway.usedSessions, isEmpty);
    expect(dependencies.keys.kept, isEmpty);
  });
}
