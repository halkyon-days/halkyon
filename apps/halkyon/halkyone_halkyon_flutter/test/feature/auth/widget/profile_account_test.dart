import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

// The Profile tab's account card: the ways the person signs in, an address
// and a password with its authenticator, and nothing else to add, as GitHub
// signs nobody in any more (ADR 0020, D36), nor SimpleLogin (ADR 0055, D1).
void main() {
  late FakeAuthGateway auth;

  setUp(() {
    auth = FakeAuthGateway();
  });

  Future<void> openProfile(WidgetTester tester) async {
    await pumpApp(tester, testDependencies(authGateway: auth));
    await openTab(tester, 'Profile');
    // The account waits behind its row (the developer's, 27 Nov 2026).
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
  }

  testWidgets('says the progress is kept with the account', (tester) async {
    await openProfile(tester);

    expect(
      find.text('Your progress is kept with your account.'),
      findsOneWidget,
    );
  });

  testWidgets('an account lists its address, and no GitHub to have or add '
      '(D36)', (tester) async {
    auth.addressOwners['ada@example.org'] = FakeAuthGateway.person.authUserId;

    await openProfile(tester);

    expect(find.text('GitHub'), findsNothing);
    expect(find.text('Add GitHub'), findsNothing);
    expect(find.text('Sign in with GitHub'), findsNothing);
    expect(find.text('Email address'), findsOneWidget);
  });

  testWidgets('SimpleLogin is mentioned nowhere: it signs nobody in any '
      'more (ADR 0055, D1)', (tester) async {
    auth.addressOwners['ada@example.org'] = FakeAuthGateway.person.authUserId;

    await openProfile(tester);

    expect(find.textContaining('SimpleLogin'), findsNothing);
  });
}
