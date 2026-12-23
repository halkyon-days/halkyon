import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeAuthGateway gateway;

  setUp(() => gateway = FakeAuthGateway());

  /// The home tab.
  final home = find.byType(HomeScreen);

  /// Shows the app, on an instance offering passwords unless [passwords] is
  /// false.
  Future<void> showApp(WidgetTester tester, {bool passwords = true}) => pumpApp(
    tester,
    testDependencies(
      authGateway: gateway,
      passwordGateway: FakePasswordGateway(gateway)..offered = passwords,
    ),
  );

  /// Shows the app and opens settings, from the profile tab, down to the
  /// account.
  Future<void> openSettings(
    WidgetTester tester, {
    bool passwords = true,
  }) async {
    await showApp(tester, passwords: passwords);
    await openTab(tester, 'Profile');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Delete account'),
      200,
      // The citation preview is selectable, a scroll view of its own.
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  /// Signs out from Settings, which asks how to start.
  Future<void> signOut(WidgetTester tester, {bool passwords = true}) async {
    await openSettings(tester, passwords: passwords);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the app of whoever is signed in', (tester) async {
    await showApp(tester);

    expect(home, findsOneWidget);
  });

  testWidgets('an anonymous session left from before is deleted, and the '
      'app asks how to start (ADR 0020, D25)', (tester) async {
    gateway = FakeAuthGateway(
      status: const SignedIn(authUserId: 'anonymous-1', isIdentified: false),
    );

    await showApp(tester);

    expect(gateway.accountDeletions, 1);
    expect(gateway.status, const SignedOut());
    expect(find.text('Start on learn.example.org:'), findsOneWidget);
    expect(home, findsNothing);
  });

  testWidgets('Settings says on which instance the account is signed in', (
    tester,
  ) async {
    await openSettings(tester);

    expect(find.text('Signed in on learn.example.org'), findsOneWidget);
  });

  testWidgets('signing out deletes nothing and asks how to start, offering '
      'no start without an account', (tester) async {
    await signOut(tester);

    expect(gateway.signOuts, 1);
    expect(gateway.accountDeletions, 0);
    expect(gateway.status, const SignedOut());
    expect(find.text('Halkyon'), findsOneWidget);
    expect(find.text('Start on learn.example.org:'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(
      find.textContaining('GitHub'),
      findsNothing,
      reason: 'GitHub signs nobody in any more (ADR 0020, D36)',
    );
    expect(find.text('Start without an account'), findsNothing);
  });

  testWidgets('where an instance offers no way to make an account, it says '
      'so', (tester) async {
    await signOut(tester, passwords: false);

    expect(
      find.text('learn.example.org offers no way to create an account.'),
      findsOneWidget,
    );
    expect(find.text('Create an account'), findsNothing);
  });

  testWidgets('deleting the account asks first; Cancel keeps it', (
    tester,
  ) async {
    await openSettings(tester);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(gateway.accountDeletions, 0);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('a confirmed deletion asks how to start', (tester) async {
    await openSettings(tester);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete account').last);
    await tester.pumpAndSettle();

    expect(gateway.accountDeletions, 1);
    expect(gateway.status, const SignedOut());
    expect(find.text('Start on learn.example.org:'), findsOneWidget);
  });
}
