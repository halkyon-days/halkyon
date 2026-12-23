import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: testLocalizationsDelegates,
      supportedLocales: HalkyonAppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  testWidgets('keeps the screen out of screenshots and recent apps while a '
      'secret shows, and lets it go after', (tester) async {
    final guard = FakeScreenGuard();
    await pump(
      tester,
      SecretScreen(guard: guard, child: const Text('the phrase')),
    );
    expect(guard.held, 1);

    await pump(tester, const Text('something else'));
    expect(guard.held, 0);
  });

  testWidgets('covers the secret while the app is not in front, where asked '
      '(iOS, whose app switcher shows a picture of it)', (tester) async {
    await pump(
      tester,
      SecretScreen(
        guard: FakeScreenGuard(),
        coversWhenAway: true,
        child: const Text('the phrase'),
      ),
    );
    expect(find.byKey(SecretScreen.coverKey), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(SecretScreen.coverKey), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byKey(SecretScreen.coverKey), findsNothing);
  });

  testWidgets('a field under the cover keeps its text, focus and place as '
      'the app goes and comes back (the short reading, L4)', (tester) async {
    final typed = TextEditingController();
    addTearDown(typed.dispose);
    await pump(
      tester,
      SecretScreen(
        guard: FakeScreenGuard(),
        coversWhenAway: true,
        child: TextField(controller: typed),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'abandon abil');
    await tester.pump();
    final field = tester.state<EditableTextState>(find.byType(EditableText));
    expect(field.widget.focusNode.hasFocus, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(SecretScreen.coverKey), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.byKey(SecretScreen.coverKey), findsNothing);
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(field),
    );
    expect(field.widget.focusNode.hasFocus, isTrue);
    expect(typed.text, 'abandon abil');
  });

  testWidgets('the phrase, shown or typed back, the recovery codes and an '
      'authenticator are each shown as a secret (typed back: the reading of '
      'the fixes)', (tester) async {
    final code = TextEditingController();
    addTearDown(code.dispose);
    final typed = TextEditingController();
    addTearDown(typed.dispose);
    final words = [TextEditingController(), TextEditingController()];
    addTearDown(() {
      for (final word in words) {
        word.dispose();
      }
    });
    for (final view in [
      PhraseField(controller: typed),
      PhraseCheckFields(positions: const [2, 7], controllers: words),
      const RecoveryPhraseView(
        phrase:
            'abandon abandon abandon abandon abandon abandon abandon abandon '
            'abandon abandon abandon abandon abandon abandon abandon abandon '
            'abandon abandon abandon abandon abandon abandon abandon art',
      ),
      const RecoveryCodesView(codes: ['AAAA-BBBB']),
      AuthenticatorSetupView(
        setup: const AuthenticatorSetup(
          id: 'a',
          uri: 'otpauth://totp/x:anna?secret=JBSWY3DPEHPK3PXP',
        ),
        code: code,
      ),
    ]) {
      await tester.pumpWidget(
        testApp(
          Scaffold(body: SingleChildScrollView(child: view)),
          dependencies: TestAppDependencies(gateway: FakeAuthGateway()),
        ),
      );
      expect(find.byType(SecretScreen), findsOneWidget, reason: '$view');
    }
  });

  testWidgets("the platform's guard asks the app's window, counted: "
      "Android's activity, and macOS's and Windows' windows (the reading of "
      'the fixes)', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PlatformScreenGuard.channel,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        PlatformScreenGuard.channel,
        null,
      ),
    );
    const guard = PlatformScreenGuard(asks: true);
    await guard.hold();
    await guard.release();
    expect(calls, ['hold', 'release']);

    // Elsewhere (iOS, Linux), nothing to ask.
    calls.clear();
    await const PlatformScreenGuard(asks: false).hold();
    expect(calls, isEmpty);
    expect(
      PlatformScreenGuard.asksOn(TargetPlatform.macOS),
      isTrue,
    );
    expect(PlatformScreenGuard.asksOn(TargetPlatform.windows), isTrue);
    expect(PlatformScreenGuard.asksOn(TargetPlatform.android), isTrue);
    expect(PlatformScreenGuard.asksOn(TargetPlatform.iOS), isFalse);
    expect(PlatformScreenGuard.asksOn(TargetPlatform.linux), isFalse);
  });
}
