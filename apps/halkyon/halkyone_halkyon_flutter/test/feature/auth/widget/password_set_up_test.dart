import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// The profile's way to set up a password and an authenticator (ADR 0017),
/// as halkyone_app's section shows it in Learn.
void main() {
  late FakeAuthGateway auth;
  late FakePasswordGateway passwords;
  late MemoryAccountKeyStore keys;

  setUp(() {
    auth = FakeAuthGateway();
    passwords = FakePasswordGateway(auth);
    keys = MemoryAccountKeyStore();
  });

  Future<void> openProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        authGateway: auth,
        passwordGateway: passwords,
        accountKeys: keys,
      ),
    );
    await openTab(tester, 'Profile');
    // The account waits behind its row (the developer's, 27 Nov 2026).
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> next(WidgetTester tester, String label) async {
    final button = find.descendant(
      of: find.byType(SheetScaffold),
      matching: find.widgetWithText(FilledButton, label),
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('an account with an address and no password sets one up: the '
      'address, the phrase checked, the handle it lacks, the code, the '
      'authenticator', (tester) async {
    passwords.addAddressOnly(
      'anna@example.org',
      person: FakeAuthGateway.person.authUserId,
    );
    await openProfile(tester);

    await tester.tap(find.text('Set up a password'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email address'), 'anna@example.org');
    await next(tester, 'Continue');
    await tester.enterText(field('New password'), 'correct horse');
    await tester.enterText(field('New password again'), 'correct horse');
    await next(tester, 'Continue');
    await next(tester, "I've written it down");
    final words = wordsOf(fakePhrase);
    final labels = [
      for (final element in find.byType(TextField).evaluate())
        if ((element.widget as TextField).decoration?.labelText
            case final label? when label.startsWith('Word '))
          label,
    ];
    for (final label in labels) {
      await tester.enterText(
        field(label),
        words[int.parse(label.substring('Word '.length)) - 1],
      );
    }
    await next(tester, 'Continue');
    await tester.enterText(field('Handle'), 'anna');
    await tester.pump(HandleCheckCubit.pause);
    await tester.pumpAndSettle();
    expect(find.text('@anna is free'), findsOneWidget);
    await next(tester, 'Continue');
    await tester.enterText(
      field('Code from the email'),
      passwords.codeFor('anna@example.org'),
    );
    await next(tester, 'Continue');
    await tester.enterText(
      field('Code from your authenticator app'),
      fakeTotpCode,
    );
    await next(tester, 'Continue');
    await next(tester, "I've kept them");

    expect(auth.status, FakeAuthGateway.person);
    expect(find.text('Your progress is kept with your account.'), findsOne);
    expect(keys.kept.keys, [FakeAuthGateway.person.authUserId]);
    expect(passwords.accounts['anna@example.org']!.finished, isTrue);
    expect(passwords.handles[FakeAuthGateway.person.authUserId], 'anna');
    await tester.dragUntilVisible(
      find.text('Change password'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    expect(find.text('Change password'), findsOneWidget);
  });

  testWidgets('no password where the instance offers none', (tester) async {
    passwords.offered = false;

    await openProfile(tester);

    expect(find.text('Set up a password'), findsNothing);
  });
}
