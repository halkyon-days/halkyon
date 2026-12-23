import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart' show Diagnostics;
import 'package:material_ui/material_ui.dart';

void main() {
  late TestAppDependencies dependencies;
  late Diagnostics diagnostics;

  setUp(() {
    dependencies = TestAppDependencies();
    diagnostics = Diagnostics(now: () => DateTime.utc(2026, 12, 7, 18));
  });

  /// Opens About from a button, with [version], [legalese] and [children]
  /// as the app gives them.
  Future<void> open(
    WidgetTester tester, {
    String? version,
    String? legalese,
    List<Widget> children = const [],
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppAbout(
              context,
              version: version,
              legalese: legalese,
              children: children,
              diagnostics: diagnostics,
            ),
            child: const Text('About'),
          ),
        ),
        dependencies: dependencies,
        locale: locale,
      ),
    );
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
  }

  testWidgets('names the app and where the source of what the instance runs '
      'is, which both licences require offering', (tester) async {
    await open(tester);

    expect(find.text('Halkyon Test'), findsWidgets);
    // The project every app is part of (Halkyon Days' ADR 0045, D1).
    expect(find.text('Part of Halkyon Days'), findsOneWidget);
    expect(find.text('The source of what this instance runs:'), findsOneWidget);
    expect(find.text('https://code.example.org/halkyon'), findsOneWidget);
    // Flutter's own button to every package's notice.
    expect(find.text('View licenses'), findsOneWidget);
  });

  testWidgets("says so when the instance can't be asked", (tester) async {
    dependencies.sourceCodeError = Exception('No connection');
    await open(tester);

    expect(
      find.text("Couldn't reach this instance to ask where its source is."),
      findsOneWidget,
    );
  });

  testWidgets("shows the app's version, legalese and own parts where it "
      'gives them', (tester) async {
    await open(
      tester,
      version: '0.18.0',
      legalese: 'Free software.',
      children: const [Text('Data in the app')],
    );

    expect(find.text('0.18.0'), findsOneWidget);
    expect(find.text('Free software.'), findsOneWidget);
    expect(find.text('Data in the app'), findsOneWidget);
  });

  testWidgets('speaks German', (tester) async {
    await open(tester, locale: const Locale('de'));

    expect(find.text('Teil von Halkyon Days'), findsOneWidget);
    expect(
      find.text('Der Quellcode dessen, was diese Instanz ausführt:'),
      findsOneWidget,
    );
  });

  testWidgets('copies what went wrong lately, with the app, its version and '
      'platform first, to send when asked; says it did (decided 7 Dec 2026)', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    diagnostics.add('Settling a space failed', source: 'Sharing');
    await open(tester, version: '0.40.0');

    await tester.tap(find.text('Copy diagnostics'));
    await tester.pumpAndSettle();
    expect(copied, startsWith('Halkyon Test 0.40.0, '));
    expect(
      copied,
      endsWith('2026-12-07T18:00:00.000Z [Sharing] Settling a space failed\n'),
    );
    expect(find.text('Copied'), findsOneWidget);
  });

  testWidgets('copying speaks German too', (tester) async {
    await open(tester, locale: const Locale('de'));
    expect(find.text('Diagnose kopieren'), findsOneWidget);
  });
}
