import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/version/app_version.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_device_dictionaries.dart';
import '../../../support/fake_settings_gateway.dart';
import '../../../support/memory_device_settings_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  /// How bright the app is where [finder] shows.
  Brightness brightnessAt(WidgetTester tester, Finder finder) =>
      Theme.of(tester.element(finder)).brightness;

  Future<void> choose(WidgetTester tester, String from, String to) async {
    await tester.tap(find.text(from));
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  testWidgets('Home opens the settings', (tester) async {
    await pumpApp(tester, testDependencies());

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('shows the version and build at the bottom', (tester) async {
    await pumpApp(
      tester,
      testDependencies(
        appVersion: const AppVersion(version: '1.2.3', build: '45'),
      ),
      location: RoutePaths.settings,
    );

    await tester.scrollUntilVisible(
      find.text('Version 1.2.3 (build 45)'),
      200,
      // The preview's citation is selectable, a scroll view of its own.
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Version 1.2.3 (build 45)'), findsOneWidget);
  });

  testWidgets('scrolled up slowly from the bottom, the cards move only as '
      'far as the screen scrolls, though some grow once the instance '
      'answers', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        // Shown only once the instance said what it offers devices.
        deviceDictionaries: deviceDictionariesIn(
          FakeDeviceDictionaryGateway(offered: offeredJapanese()),
        ),
      ),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();

    // Where each card built stands in the list: its place on the screen
    // plus how far the list is scrolled, which stays as long as nothing
    // above it changes its height.
    Map<Element, double> places() => {
      for (final card in find.byType(SectionCard).evaluate())
        card:
            tester.getTopLeft(find.byElementPredicate((e) => e == card)).dy +
            position.pixels,
    };
    while (position.pixels > 0) {
      final before = places();
      position.jumpTo(math.max(0, position.pixels - 20));
      await tester.pumpAndSettle();
      final after = places();
      for (final MapEntry(key: card, value: place) in before.entries) {
        if (after[card] case final now?) {
          expect(
            now,
            moreOrLessEquals(place),
            reason: 'a card moved at ${position.pixels}',
          );
        }
      }
    }
  });

  group('Dictionaries on this device', () {
    /// Opens Settings, tall enough to show every card at once.
    Future<void> openSettings(
      WidgetTester tester,
      FakeDeviceDictionaryGateway gateway, {
      DeviceDictionaryStatus initial = const DeviceDictionaryStatus(),
    }) async {
      tester.view.physicalSize = const Size(800, 5000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          deviceDictionaries: deviceDictionariesIn(gateway, initial: initial),
        ),
        location: RoutePaths.settings,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('downloads the dictionaries the instance offers devices, and '
        'says when that failed', (tester) async {
      final gateway = FakeDeviceDictionaryGateway(offered: offeredJapanese());
      await openSettings(tester, gateway);

      expect(find.text('Dictionaries on this device'), findsOneWidget);
      // One row a language, its name at the start and its action at the
      // end, so the languages to come line up beneath (4 Nov 2026).
      final language = tester.getRect(find.text('Japanese'));
      final action = tester.getRect(find.text('Download'));
      expect(language.right, lessThan(action.left));
      expect(language.center.dy, closeTo(action.center.dy, 2));
      gateway.fail = const SocketException('offline');
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();

      expect(gateway.asked, 2);
      expect(find.text('The download failed.'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
    });

    testWidgets('says how much room they take, and removes them once asked '
        "(the developer's, 27 Nov 2026)", (tester) async {
      await openSettings(
        tester,
        FakeDeviceDictionaryGateway(offered: offeredJapanese()),
        initial: DeviceDictionaryStatus(
          installed: installedJapanese(),
          asked: true,
        ),
      );

      expect(find.text('On this device: 150.0 MB'), findsOneWidget);
      expect(
        tester.getRect(find.text('Japanese')).right,
        lessThan(tester.getRect(find.text('Remove')).left),
      );
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Remove the Japanese dictionaries?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('On this device: 150.0 MB'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('On this device: 150.0 MB'), findsNothing);
      expect(find.text('Download'), findsOneWidget);
    });

    testWidgets('shows nothing of them where the instance offers none and '
        'the device holds none', (tester) async {
      await openSettings(tester, FakeDeviceDictionaryGateway());

      expect(find.text('Dictionaries on this device'), findsNothing);
    });
  });

  testWidgets('a device that never chose follows its own theme', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, testDependencies(), location: RoutePaths.settings);

    expect(find.text('Device theme'), findsOneWidget);
    expect(find.text('Device language'), findsOneWidget);
    expect(brightnessAt(tester, find.text('Appearance')), Brightness.dark);
  });

  testWidgets('a forced appearance applies at once and is kept', (
    tester,
  ) async {
    final store = MemoryDeviceSettingsStore();
    await pumpApp(
      tester,
      testDependencies(deviceSettingsStore: store),
      location: RoutePaths.settings,
    );

    await choose(tester, 'Device theme', 'Dark');

    expect(brightnessAt(tester, find.text('Appearance')), Brightness.dark);
    expect(
      store.writes.last,
      const DeviceSettings(appearance: Appearance.dark),
    );

    await choose(tester, 'Dark', 'Light');

    expect(brightnessAt(tester, find.text('Appearance')), Brightness.light);
  });

  testWidgets("each section's explanations wait behind one question mark "
      "at its heading's end, each setting's under its name; the settings' "
      "rows have none (the developer's, 27 Nov 2026)", (tester) async {
    await pumpApp(tester, testDependencies(), location: RoutePaths.settings);
    for (final (section, settings, explanation) in [
      ('Citations', <String>[], 'How sources and studysets'),
      (
        'Study',
        ['Show the Pomodoro timer while studying', 'Learning paths'],
        'Show the focus / break',
      ),
      (
        'Writing',
        ['Check grammar while writing'],
        'Underline possible spelling',
      ),
      (
        'Web search',
        ['Search the web from the app'],
        'Off unless you turn it on.',
      ),
      ('Jellyfin', <String>[], 'Watch shows and films'),
      (
        'Privacy',
        ['Count my learning in Explore'],
        'Explore shows how many people',
      ),
    ]) {
      final heading = find.widgetWithText(SectionTitle, section);
      await tester.scrollUntilVisible(
        heading,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(explanation), findsNothing, reason: section);
      final mark = find.descendant(
        of: heading,
        matching: find.byType(HelpButton),
      );
      expect(
        tester.getTopRight(mark).dx,
        closeTo(tester.getTopRight(heading).dx, 1),
        reason: "at the heading's end",
      );

      await tester.tap(mark);
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(of: dialog, matching: find.textContaining(explanation)),
        findsOneWidget,
        reason: section,
      );
      for (final setting in settings) {
        expect(
          find.descendant(of: dialog, matching: find.text(setting)),
          findsOneWidget,
          reason: '$section: $setting',
        );
      }
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
    expect(find.byType(ExplainedTitle), findsNothing);
    expect(find.text('APA (7th edition)'), findsOneWidget, reason: 'a value');
  });

  testWidgets('the citation style chosen shows on a sample at once and is '
      'kept', (tester) async {
    final store = MemoryDeviceSettingsStore();
    await pumpApp(
      tester,
      testDependencies(deviceSettingsStore: store),
      location: RoutePaths.settings,
    );
    await tester.scrollUntilVisible(
      find.text('APA (7th edition)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.textContaining('Brown, P. C., Roediger'), findsOneWidget);

    await choose(tester, 'APA (7th edition)', 'MLA (9th edition)');

    expect(find.textContaining('Brown, Peter C., et al.'), findsOneWidget);
    expect(
      store.writes.last,
      const DeviceSettings(citationStyle: CitationStyle.mla),
    );
  });

  testWidgets('the Study card hides the Pomodoro timer while studying, and '
      'opens the Pomodoro profiles', (tester) async {
    final store = MemoryDeviceSettingsStore();
    await pumpApp(
      tester,
      testDependencies(deviceSettingsStore: store),
      location: RoutePaths.settings,
    );
    final timer = find.text('Show the Pomodoro timer while studying');
    await tester.scrollUntilVisible(
      timer,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pomodoro profiles'), findsOneWidget);

    final toggle = find.widgetWithText(
      SwitchListTile,
      'Show the Pomodoro timer while studying',
    );
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: toggle, matching: find.byType(Switch)),
    );
    await tester.pumpAndSettle();

    expect(store.writes.last.pomodoroWhileStudying, isFalse);
  });

  testWidgets('the Writing card turns off checking what is written (ADR '
      '0024), and says where the instance checks nothing yet', (tester) async {
    Future<void> show(
      List<String>? languages,
      MemoryDeviceSettingsStore store,
    ) => pumpApp(
      tester,
      testDependencies(
        deviceSettingsStore: store,
        grammarLanguages: languages,
      ),
      location: RoutePaths.settings,
    );
    const title = 'Check grammar while writing';
    const none =
        'This instance has no spelling and grammar check set up yet, so '
        'nothing is underlined. Left on, checking starts once it has one.';

    final store = MemoryDeviceSettingsStore();
    await show(['en', 'de'], store);
    final toggle = find.widgetWithText(SwitchListTile, title);
    await tester.scrollUntilVisible(
      toggle,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Writing'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(find.text(none), findsNothing);

    await tester.tap(
      find.descendant(of: toggle, matching: find.byType(Switch)),
    );
    await tester.pumpAndSettle();
    expect(store.writes.last.checkGrammar, isFalse);

    await tester.pumpWidget(const SizedBox());
    await show(null, MemoryDeviceSettingsStore());
    await tester.scrollUntilVisible(
      find.text(none),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(none), findsOneWidget);
  });

  testWidgets('starts with the appearance the device kept', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(
      tester,
      testDependencies(
        deviceSettings: const DeviceSettings(appearance: Appearance.light),
      ),
      location: RoutePaths.settings,
    );

    expect(find.text('Light'), findsOneWidget);
    expect(brightnessAt(tester, find.text('Appearance')), Brightness.light);
  });

  testWidgets('the device language comes first, then each language in its '
      'own name', (tester) async {
    await pumpApp(tester, testDependencies(), location: RoutePaths.settings);

    await tester.tap(find.text('Device language'));
    await tester.pumpAndSettle();
    final menu = find.byWidgetPredicate(
      (widget) => widget is DropdownMenuItem<String?>,
    );
    expect(
      tester
          .widgetList<DropdownMenuItem<String?>>(menu)
          .map((item) => item.value)
          .toSet()
          .toList(),
      [null, 'en-GB', 'en-US', 'de'],
    );
    for (final name in ['English (UK)', 'English (US)', 'Deutsch']) {
      expect(find.text(name), findsWidgets);
    }
  });

  testWidgets('a language chosen applies at once and is kept, until the '
      'device language is chosen again', (tester) async {
    final store = MemoryDeviceSettingsStore();
    await pumpApp(
      tester,
      testDependencies(deviceSettingsStore: store),
      location: RoutePaths.settings,
    );

    await choose(tester, 'Device language', 'Deutsch');

    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('Darstellung'), findsOneWidget);
    expect(store.writes.last, const DeviceSettings(language: 'de'));

    await choose(tester, 'Deutsch', 'Gerätesprache');

    expect(find.text('Settings'), findsOneWidget);
    expect(store.writes.last, const DeviceSettings());
  });

  testWidgets('starts in the language the device kept', (tester) async {
    await pumpApp(
      tester,
      testDependencies(deviceSettings: const DeviceSettings(language: 'de')),
      location: RoutePaths.settings,
    );

    expect(find.text('Einstellungen'), findsOneWidget);
  });

  group('appearance and language', () {
    Future<void> pumpAt(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, testDependencies(), location: RoutePaths.settings);
    }

    testWidgets('sit side by side where there is room', (tester) async {
      await pumpAt(tester, 1000);

      expect(
        tester.getTopLeft(find.text('Language')).dy,
        tester.getTopLeft(find.text('Appearance')).dy,
      );
    });

    testWidgets('sit one below the other on a phone', (tester) async {
      await pumpAt(tester, 400);

      expect(
        tester.getTopLeft(find.text('Language')).dy,
        greaterThan(tester.getBottomLeft(find.text('Device theme')).dy),
      );
    });
  });

  testWidgets("a person's learning counts in Explore only once they choose "
      'so, on every device of theirs', (tester) async {
    final settings = FakeSettingsGateway();
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(settingsGateway: settings),
      location: RoutePaths.settings,
    );
    final counting = find.widgetWithText(
      SwitchListTile,
      'Count my learning in Explore',
    );
    expect(tester.widget<SwitchListTile>(counting).value, isFalse);

    await tester.tap(counting);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(counting).value, isTrue);
    expect(
      (await SettingsRepository(settings).read()).countLearning,
      isTrue,
    );
  });

  testWidgets('the Study card chooses how learning paths show, Steps or '
      'Scroll, on every device of theirs (decided 10 Nov 2026)', (
    tester,
  ) async {
    final settings = FakeSettingsGateway();
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(settingsGateway: settings),
      location: RoutePaths.settings,
    );
    expect(find.text('Learning paths'), findsOneWidget);
    SegmentedButton<PathView> views() => tester.widget(
      find.byType(SegmentedButton<PathView>),
    );
    expect(views().selected, {PathView.steps});

    await tester.tap(find.text('Scroll'));
    await tester.pumpAndSettle();

    expect(views().selected, {PathView.scroll});
    expect(
      (await SettingsRepository(settings).read()).study.pathView,
      PathView.scroll,
    );
  });

  group('This instance (ADR 0021, D34)', () {
    FakeInstanceOperatorGateway operatorGateway({required bool operates}) =>
        FakeInstanceOperatorGateway()
          ..operates = operates
          ..add(
            OperatedAccount(
              id: 'ben',
              handle: 'ben',
              since: DateTime.utc(2026, 10, 24),
              waitingSince: DateTime.utc(2026, 10, 24, 9),
              words: const ['abandon', 'ability', 'able', 'about'],
            ),
          );

    testWidgets("an operator's cog counts the accounts that wait, and leads "
        'to their card, first after the Sync card', (tester) async {
      await pumpApp(
        tester,
        testDependencies(operatorGateway: operatorGateway(operates: true)),
      );

      expect(
        find.bySemanticsLabel(RegExp('1 account waits for approval')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('This instance'), findsOneWidget);
      expect(find.text('1 account waits for approval'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('This instance')).dy,
        lessThan(tester.getTopLeft(find.text('Appearance')).dy),
      );

      await tester.tap(find.text('Accounts and operators'));
      await tester.pumpAndSettle();
      // The operator's overview (D62), whose Waiting lists them.
      await tester.tap(find.text('Waiting'));
      await tester.pumpAndSettle();
      expect(find.text('@ben'), findsOneWidget);
    });

    testWidgets('anyone else sees neither the card nor a count', (
      tester,
    ) async {
      await pumpApp(
        tester,
        testDependencies(operatorGateway: operatorGateway(operates: false)),
        location: RoutePaths.settings,
      );

      expect(find.text('This instance'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('waits? for approval')),
        findsNothing,
      );
    });
  });

  group('Assistants (ADR 0021, step 2)', () {
    FakeAssistantGateway offering({required bool ownKeys}) =>
        FakeAssistantGateway()
          ..offer = AssistantsOffer(
            assistants: const [
              OfferedAssistant(
                id: 'claude',
                name: 'Claude',
                protocol: 'anthropic',
                host: 'api.anthropic.com',
                model: 'claude-sonnet-5-5',
              ),
            ],
            ownKeys: ownKeys,
          );

    Future<void> show(WidgetTester tester, Dependencies dependencies) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, dependencies, location: RoutePaths.settings);
    }

    testWidgets('what is granted shows after the web search', (tester) async {
      await show(
        tester,
        testDependencies(assistantGateway: offering(ownKeys: false)),
      );

      expect(find.text('Assistants'), findsOneWidget);
      expect(find.text('Claude'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Assistants')).dy,
        greaterThan(tester.getTopLeft(find.text('Web search')).dy),
      );
      expect(find.text('With your own key'), findsNothing);
    });

    testWidgets('nothing shows where nothing is offered or allowed', (
      tester,
    ) async {
      await show(tester, testDependencies());

      expect(find.text('Assistants'), findsNothing);
    });

    testWidgets("an own key is kept in the person's settings, which follow "
        'them to every device', (tester) async {
      final settings = FakeSettingsGateway();
      await show(
        tester,
        testDependencies(
          assistantGateway: offering(ownKeys: true),
          settingsGateway: settings,
        ),
      );

      await tester.tap(find.text('Add an assistant with your own key'));
      await tester.pumpAndSettle();
      final sheet = find.byType(SheetScaffold);
      await tester.enterText(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(TextField, 'Name'),
        ),
        'Mine',
      );
      await tester.enterText(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(TextField, 'Model'),
        ),
        'claude-opus-5-5',
      );
      await tester.enterText(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(TextField, 'Key'),
        ),
        'sk-ant-mine',
      );
      await tester.tap(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(FilledButton, 'Save'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mine'), findsOneWidget);
      final kept = (await SettingsRepository(settings).read()).ownAssistants;
      expect(kept.single.apiKey, 'sk-ant-mine');
    });

    testWidgets("an own key is refused where this device can't seal the "
        'settings', (tester) async {
      final settings = FakeSettingsGateway()..sealing = false;
      await show(
        tester,
        testDependencies(
          assistantGateway: offering(ownKeys: true),
          settingsGateway: settings,
        ),
      );

      await tester.tap(find.text('Add an assistant with your own key'));
      await tester.pumpAndSettle();
      final sheet = find.byType(SheetScaffold);
      await tester.enterText(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(TextField, 'Name'),
        ),
        'Mine',
      );
      await tester.enterText(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(TextField, 'Model'),
        ),
        'claude-opus-5-5',
      );
      await tester.tap(
        find.descendant(
          of: sheet,
          matching: find.widgetWithText(FilledButton, 'Save'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining("this device can't encrypt your settings"),
        findsOneWidget,
      );
      expect(settings.writes, isEmpty);
    });
  });
}
