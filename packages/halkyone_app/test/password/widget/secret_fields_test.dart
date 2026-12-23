import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// Pumps [field] alone.
  Future<void> pump(WidgetTester tester, Widget field) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: testLocalizationsDelegates,
      supportedLocales: HalkyonAppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: field)),
    ),
  );

  /// Whether every text field shown keeps what is typed from the keyboard:
  /// no suggestions, no corrections, nothing learnt.
  void expectNothingLearnt(WidgetTester tester, String what) {
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields, isNotEmpty, reason: what);
    for (final field in fields) {
      expect(field.enableIMEPersonalizedLearning, isFalse, reason: what);
      expect(field.autocorrect, isFalse, reason: what);
      expect(field.enableSuggestions, isFalse, reason: what);
    }
  }

  testWidgets('a keyboard learns nothing of a password, a code or the '
      'recovery phrase', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pump(tester, PasswordField(controller: controller, label: 'P'));
    expectNothingLearnt(tester, 'a password');

    await pump(
      tester,
      CodeField(controller: controller, kind: CodeKind.totp),
    );
    expectNothingLearnt(tester, 'a code');

    await pump(
      tester,
      CodeField(controller: controller, kind: CodeKind.recovery),
    );
    expectNothingLearnt(tester, 'a recovery code');

    await pump(tester, PhraseField(controller: controller));
    expectNothingLearnt(tester, 'the phrase');

    await pump(
      tester,
      PhraseCheckFields(
        positions: const [0, 5],
        controllers: [controller, controller],
      ),
    );
    expectNothingLearnt(tester, "the phrase's words");
  });

  test("only an otpauth URI is an authenticator's to open", () {
    expect(
      const AuthenticatorSetup(
        id: 'a',
        uri: 'otpauth://totp/x:anna?secret=JBSWY3DPEHPK3PXP',
      ).isAuthenticatorUri,
      isTrue,
    );
    for (final uri in [
      'https://evil.example/otpauth',
      'intent://scan#Intent;scheme=otpauth;end',
      'tel:+4930123',
      '',
    ]) {
      expect(
        AuthenticatorSetup(id: 'a', uri: uri).isAuthenticatorUri,
        isFalse,
        reason: uri,
      );
    }
  });

  testWidgets('what an instance sends that is no otpauth URI is never shown '
      'as a QR code', (tester) async {
    final code = TextEditingController();
    addTearDown(code.dispose);
    await pump(
      tester,
      AuthenticatorSetupView(
        setup: const AuthenticatorSetup(
          id: 'a',
          uri: 'https://evil.example/?secret=JBSWY3DPEHPK3PXP',
        ),
        code: code,
      ),
    );
    expect(find.byType(QrCodeView), findsNothing);

    await pump(
      tester,
      AuthenticatorSetupView(
        setup: const AuthenticatorSetup(
          id: 'a',
          uri: 'otpauth://totp/x:anna?secret=JBSWY3DPEHPK3PXP',
        ),
        code: code,
      ),
    );
    expect(find.byType(QrCodeView), findsOneWidget);
  });

  testWidgets("an authenticator's code is six digits: a space pasted between "
      'them dropped, nothing counted', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pump(tester, CodeField(controller: controller, kind: CodeKind.totp));

    await tester.enterText(find.byType(TextField), '123 456');
    expect(controller.text, '123456');
    expect(find.textContaining('/'), findsNothing);

    await tester.enterText(find.byType(TextField), '1234567');
    expect(controller.text, '123456');
  });

  for (final kind in [CodeKind.mail, CodeKind.recovery]) {
    testWidgets('a $kind code is eight letters and digits, the dash after the '
        'fourth set by the field and never counted, the counter never in '
        "the error's colour (22 Nov 2026)", (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pump(tester, CodeField(controller: controller, kind: kind));
      final field = find.byType(TextField);

      await tester.enterText(field, 'k7qx');
      expect(controller.text, 'K7QX');
      await tester.enterText(field, 'k7qxm');
      expect(controller.text, 'K7QX-M');
      await tester.enterText(field, 'K7QX-M2PD');
      await tester.pump();
      expect(controller.text, 'K7QX-M2PD');
      expect(find.text('8 / 8'), findsOneWidget);
      final counter = tester.widget<Text>(find.text('8 / 8'));
      final theme = Theme.of(tester.element(field));
      expect(counter.style?.color, isNot(theme.colorScheme.error));

      // Pasted with a space, or a ninth character typed: the same code.
      await tester.enterText(field, 'k7qx m2pd');
      expect(controller.text, 'K7QX-M2PD');
      await tester.enterText(field, 'K7QX-M2PDZ');
      expect(controller.text, 'K7QX-M2PD');
      // The dash typed by hand isn't doubled.
      await tester.enterText(field, 'K7QX-');
      await tester.pump();
      expect(controller.text, 'K7QX');
      expect(find.text('4 / 8'), findsOneWidget);
    });
  }
}
