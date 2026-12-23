import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

const _languages = <AppLanguage>[
  (tag: 'en-GB', name: 'English (UK)'),
  (tag: 'en-US', name: 'English (US)'),
  (tag: 'de', name: 'Deutsch'),
];

void main() {
  /// The card in an app following the look it chooses, as every Halkyon
  /// app's does, on [store].
  Future<void> show(WidgetTester tester, MemoryLookStore store) async {
    final cubit = await LookCubit.open(store);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: BlocBuilder<LookCubit, Look>(
          builder: (context, look) => MaterialApp(
            theme: appTheme(Brightness.light),
            darkTheme: appTheme(Brightness.dark),
            themeMode: look.themeMode,
            locale: look.locale,
            localeListResolutionCallback: resolveAppLocale,
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: HalkyonAppLocalizations.supportedLocales,
            home: const Scaffold(body: DeviceLookCard(languages: _languages)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Brightness brightness(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(DeviceLookCard))).brightness;

  /// Opens the menu showing [current] and picks [choice].
  Future<void> choose(
    WidgetTester tester,
    String current,
    String choice,
  ) async {
    await tester.tap(find.text(current));
    await tester.pumpAndSettle();
    await tester.tap(find.text(choice).last);
    await tester.pumpAndSettle();
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
            .platformDispatcher
            .platformBrightnessTestValue =
        Brightness.light;
  });
  tearDown(
    () => TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearPlatformBrightnessTestValue(),
  );

  testWidgets("an app's own rows show below the card's own", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: HalkyonAppLocalizations.supportedLocales,
        home: Scaffold(
          body: LookSettingsCard(
            look: const Look(),
            languages: _languages,
            onAppearanceChosen: (_) {},
            onLanguageChosen: (_) {},
            onReadingTypefaceChosen: (_) {},
            onWiderSpacingChosen: (_) {},
            more: const [Text('Of the app')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Of the app')).dy,
      greaterThan(tester.getTopLeft(find.byType(SwitchListTile)).dy),
    );
  });

  testWidgets("the device's appearance and language first", (tester) async {
    await show(tester, MemoryLookStore());

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Device theme'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Device language'), findsOneWidget);
  });

  testWidgets('Dark makes the app dark, and is kept', (tester) async {
    final store = MemoryLookStore();
    await show(tester, store);
    expect(brightness(tester), Brightness.light);

    await choose(tester, 'Device theme', 'Dark');

    expect(brightness(tester), Brightness.dark);
    expect(store.writes.last, const Look(appearance: Appearance.dark));
  });

  testWidgets('the languages offered, each in its own name, after the '
      "device's", (tester) async {
    await show(tester, MemoryLookStore());

    await tester.tap(find.text('Device language'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<DropdownMenuItem<String?>>(
            find.byWidgetPredicate(
              (widget) => widget is DropdownMenuItem<String?>,
            ),
          )
          .map((item) => item.value)
          .toSet()
          .toList(),
      [null, 'en-GB', 'en-US', 'de'],
    );
  });

  testWidgets('Deutsch switches the texts to German, the device language '
      'back', (tester) async {
    final store = MemoryLookStore();
    await show(tester, store);

    await choose(tester, 'Device language', 'Deutsch');

    expect(find.text('Darstellung'), findsOneWidget);
    expect(find.text('Gerätedesign'), findsOneWidget);
    expect(store.writes.last, const Look(language: 'de'));

    await choose(tester, 'Deutsch', 'Gerätesprache');

    expect(find.text('Appearance'), findsOneWidget);
    expect(store.writes.last, const Look());
  });

  testWidgets('starts at the look kept; a language this version no longer '
      "speaks shows as the device's", (tester) async {
    await show(
      tester,
      MemoryLookStore(const Look(appearance: Appearance.dark, language: 'fr')),
    );

    expect(brightness(tester), Brightness.dark);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Device language'), findsOneWidget);
  });

  testWidgets('the reading typeface, each named in its own, and wider '
      "spacing are chosen and kept (Halkyon's ADR 0060)", (tester) async {
    final store = MemoryLookStore();
    await show(tester, store);
    expect(find.text('Reading typeface'), findsOneWidget);

    await choose(tester, 'Noto Sans (standard)', 'OpenDyslexic');
    expect(
      store.writes.last,
      const Look(readingTypeface: ReadingTypeface.openDyslexic),
    );
    expect(
      tester.widget<Text>(find.text('OpenDyslexic').last).style?.fontFamily,
      'packages/halkyone_ui/OpenDyslexic',
    );

    await tester.tap(find.text('Wider spacing'));
    await tester.pumpAndSettle();
    expect(
      store.writes.last,
      const Look(
        readingTypeface: ReadingTypeface.openDyslexic,
        widerSpacing: true,
      ),
    );
  });
}
