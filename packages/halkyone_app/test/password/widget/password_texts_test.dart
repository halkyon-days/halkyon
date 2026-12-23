import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/password/widget/password_texts.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

/// Every problem of a password's flows says itself in each of the app's
/// languages, those with a moment too.
void main() {
  for (final locale in HalkyonAppLocalizations.supportedLocales) {
    testWidgets('every problem has its words in $locale', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: HalkyonAppLocalizations.supportedLocales,
          home: Builder(
            builder: (built) {
              context = built;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final problem in PasswordProblem.values) {
        for (final at in [null, DateTime.utc(2026, 10, 23, 12)]) {
          expect(
            passwordProblemText(
              context,
              PasswordFailed(problem, takesEffectAt: at),
            ),
            isNotEmpty,
            reason: '$problem',
          );
        }
      }
    });
  }

  testWidgets('a session ended by wrong codes says to sign in again', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: HalkyonAppLocalizations.supportedLocales,
        home: Builder(
          builder: (built) {
            context = built;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(
      passwordProblemText(
        context,
        const PasswordFailed(PasswordProblem.sessionEnded),
      ),
      contains('signed out'),
    );
  });
}
