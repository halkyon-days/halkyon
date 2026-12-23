import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_chip.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_pomodoro_platform.dart';
import '../../../support/fake_settings_gateway.dart';
import '../../../support/memory_pomodoro_run_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakePomodoroPlatform platform;

  setUp(() => platform = FakePomodoroPlatform());

  Future<void> showHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        pomodoro: platform,
        settingsGateway: FakeSettingsGateway(),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('Home starts the chosen profile, and the system shows the '
      'timer', (tester) async {
    await showHome(tester);
    expect(find.text('Pomodoro'), findsOneWidget);
    expect(find.text('Classic'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);

    await tap(tester, find.text('Start'));

    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(platform.showing?.title, 'Focus 1 of 4');
    expect(platform.showing?.text, 'Classic');
    expect(platform.showing?.isRunning, isTrue);
    expect(platform.showing?.alertTitle, 'Time for a break');
    expect(
      platform.showing?.alertText,
      'Short break is ready when you are.',
    );

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('24:57'), findsOneWidget, reason: 'counting down');
  });

  testWidgets("the system's buttons act on the timer", (tester) async {
    await showHome(tester);
    await tap(tester, find.text('Start'));

    platform.press(PomodoroAction.pause);
    await tester.pump();
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
    expect(platform.showing?.isRunning, isFalse);
    expect(platform.showing?.text, 'Paused · Classic');

    platform.press(PomodoroAction.skip);
    await tester.pump();
    await tester.pump();
    expect(platform.showing?.phase, PomodoroPhase.shortBreak);

    platform.press(PomodoroAction.stop);
    await tester.pump();
    await tester.pump();
    expect(find.text('Start'), findsOneWidget);
    expect(platform.showing, isNull);
  });

  testWidgets('another profile is chosen on Home', (tester) async {
    await showHome(tester);

    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('52/17').last);
    await tester.pumpAndSettle();

    expect(find.text('52:00'), findsOneWidget);
    expect(find.text('52 min focus, 17 min break'), findsOneWidget);
  });

  testWidgets('a profile is added, kept and chosen', (tester) async {
    await showHome(tester);

    await tester.tap(find.byTooltip('Pomodoro profiles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Exams');
    await tester.tap(find.byTooltip('Increase').first);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Exams'), findsOneWidget);
    expect(
      find.text('30 min focus, 5 min break, 15 min after 4'),
      findsOneWidget,
    );
    await tester.tap(find.text('Exams'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('30:00'), findsOneWidget);
  });

  testWidgets('keeping quiet while focusing asks for the permission first', (
    tester,
  ) async {
    await showHome(tester);
    await tester.tap(find.byTooltip('Pomodoro profiles'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profile').first);
    await tester.pumpAndSettle();

    final quiet = find.widgetWithText(
      SwitchListTile,
      'Do Not Disturb while focusing',
    );
    await tester.ensureVisible(quiet);
    await tester.pumpAndSettle();
    await tester.tap(quiet);
    await tester.pumpAndSettle();
    expect(platform.askedForQuiet, 1);
    expect(tester.widget<SwitchListTile>(quiet).value, isFalse);
    expect(
      find.textContaining('may not keep this device quiet'),
      findsOneWidget,
    );

    platform.allowsQuiet = true;
    await tester.tap(quiet);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(quiet).value, isTrue);
  });

  testWidgets("allowed in the system's settings, keeping quiet switches on "
      'by itself on coming back', (tester) async {
    await showHome(tester);
    await tester.tap(find.byTooltip('Pomodoro profiles'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profile').first);
    await tester.pumpAndSettle();
    final quiet = find.widgetWithText(
      SwitchListTile,
      'Do Not Disturb while focusing',
    );
    await tester.ensureVisible(quiet);
    await tester.pumpAndSettle();
    await tester.tap(quiet);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(quiet).value, isFalse);

    // The person allows it in the system's settings, and comes back.
    platform.allowsQuiet = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(quiet).value, isTrue);
    expect(find.textContaining('may not keep this device quiet'), findsNothing);
    expect(platform.askedForQuiet, 1, reason: 'asked once, not again');
  });

  testWidgets('coming back without allowing it leaves keeping quiet off', (
    tester,
  ) async {
    await showHome(tester);
    await tester.tap(find.byTooltip('Pomodoro profiles'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit profile').first);
    await tester.pumpAndSettle();
    final quiet = find.widgetWithText(
      SwitchListTile,
      'Do Not Disturb while focusing',
    );
    await tester.ensureVisible(quiet);
    await tester.pumpAndSettle();
    await tester.tap(quiet);
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(quiet).value, isFalse);
  });

  testWidgets('suggests setting up the top bar where it shows no icons, '
      'until dismissed', (tester) async {
    platform.suggestTopBar(suggest: true);
    await showHome(tester);

    expect(
      find.textContaining("GNOME's top bar"),
      findsOneWidget,
    );
    await tester.tap(find.text('Set up'));
    await tester.pump();
    expect(platform.topBarSetUps, 1);

    await tester.tap(find.text("Don't suggest again"));
    await tester.pumpAndSettle();
    expect(find.textContaining("GNOME's top bar"), findsNothing);
  });

  testWidgets('suggests nothing where the top bar shows the timer', (
    tester,
  ) async {
    await showHome(tester);

    expect(find.textContaining("GNOME's top bar"), findsNothing);
  });

  testWidgets('the timer shows while studying, only to watch', (
    tester,
  ) async {
    final now = clock.now().toUtc();
    await pumpApp(
      tester,
      testDependencies(
        pomodoro: platform,
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        pomodoroRuns: MemoryPomodoroRunStore(
          PomodoroRun.ready(PomodoroProfile.classic).started(now),
        ),
      ),
      location: RoutePaths.study('japanese'),
    );

    final chip = find.byType(PomodoroChip);
    expect(
      find.descendant(of: chip, matching: find.textContaining(':')),
      findsOneWidget,
    );
    // Only to watch: a tap leaves the timer running.
    await tester.tap(chip);
    await tester.pump();
    await tester.pump();
    expect(platform.showing?.isRunning, isTrue);
  });

  testWidgets('the timer stays out of studying where the device says so', (
    tester,
  ) async {
    final now = clock.now().toUtc();
    await pumpApp(
      tester,
      testDependencies(
        pomodoro: platform,
        deviceSettings: const DeviceSettings(pomodoroWhileStudying: false),
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        pomodoroRuns: MemoryPomodoroRunStore(
          PomodoroRun.ready(PomodoroProfile.classic).started(now),
        ),
      ),
      location: RoutePaths.study('japanese'),
    );

    expect(
      find.descendant(
        of: find.byType(PomodoroChip),
        matching: find.textContaining(':'),
      ),
      findsNothing,
    );
  });
}
