// The platform is Linux's alone, and its bus is a Unix socket's, which Windows
// doesn't offer: on Windows each test waited 30 seconds and failed.
@TestOn('linux')
library;

import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/linux_pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/status_notifier_item.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_texts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/eventually.dart';

/// A notification server, as GNOME's, noting what it was asked.
class _Notifications() extends DBusObject {
  this : super(DBusObjectPath('/org/freedesktop/Notifications'));

  final notified = <List<DBusValue>>[];

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.name == 'Notify') {
      notified.add(call.values);
      return DBusMethodSuccessResponse([DBusUint32(notified.length)]);
    }
    return DBusMethodErrorResponse.unknownMethod();
  }
}

/// The top bar's watcher, as GNOME's AppIndicator extension runs it.
class _Watcher() extends DBusObject {
  this : super(DBusObjectPath('/StatusNotifierWatcher'));

  final registered = <String>[];

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    if (call.name == 'RegisterStatusNotifierItem') {
      registered.add((call.values.single as DBusString).value);
      return DBusMethodSuccessResponse();
    }
    return DBusMethodErrorResponse.unknownMethod();
  }
}

/// GNOME Shell's extensions, with those [installed] (off) noted by id.
class _Extensions(final Set<String> installed) extends DBusObject {
  this : super(DBusObjectPath('/org/gnome/Shell/Extensions'));

  final calls = <String>[];

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall call) async {
    final uuid = (call.values.first as DBusString).value;
    calls.add('${call.name} $uuid');
    return switch (call.name) {
      'GetExtensionInfo' => DBusMethodSuccessResponse([
        DBusDict.stringVariant({
          if (installed.contains(uuid)) 'uuid': DBusString(uuid),
        }),
      ]),
      'EnableExtension' => DBusMethodSuccessResponse([
        const DBusBoolean(true),
      ]),
      'InstallRemoteExtension' => DBusMethodSuccessResponse([
        const DBusString('successful'),
      ]),
      _ => DBusMethodErrorResponse.unknownMethod(),
    };
  }
}

void main() {
  // The app has them through Material's localizations.
  setUpAll(initializeDateFormatting);
  final english = lookupAppLocalizations(const Locale('en', 'GB'));
  late DBusServer server;
  late DBusAddress address;
  late DBusClient serverSide;
  late DBusClient app;
  late _Notifications notifications;
  late Directory folder;
  late String banners;
  late List<Uri> opened;
  late LinuxPomodoroPlatform platform;

  LinuxPomodoroPlatform newPlatform() => LinuxPomodoroPlatform(
    app,
    folder,
    run: (command, arguments) async {
      if (arguments.first == 'set') {
        banners = arguments.last;
      }
      return ProcessResult(0, 0, '$banners\n', '');
    },
    open: (page) async => opened.add(page),
  );

  setUp(() async {
    server = DBusServer();
    address = await server.listenAddress(
      DBusAddress.unix(dir: Directory.systemTemp),
    );
    serverSide = DBusClient(address);
    notifications = _Notifications();
    await serverSide.requestName('org.freedesktop.Notifications');
    await serverSide.registerObject(notifications);
    app = DBusClient(address);
    folder = await Directory.systemTemp.createTemp('pomodoro_linux_test');
    banners = 'true';
    opened = [];
    platform = newPlatform();
  });
  tearDown(() async {
    await app.close();
    await serverSide.close();
    await server.close();
    await folder.delete(recursive: true);
  });

  PomodoroNotice notice(PomodoroRun run) =>
      english.pomodoroNotice(run, DateTime.now().toUtc());

  /// GNOME's AppIndicator extension, on the bus until its client closes.
  Future<(_Watcher, DBusClient)> startWatcher() async {
    final watcher = _Watcher();
    final shell = DBusClient(address);
    await shell.requestName('org.kde.StatusNotifierWatcher');
    await shell.registerObject(watcher);
    return (watcher, shell);
  }

  test('without a top bar for it, shows no notification of its own', () async {
    final run = PomodoroRun.ready(PomodoroProfile.classic);

    await platform.show(notice(run.started(DateTime.now().toUtc())));
    await platform.show(notice(run));

    expect(notifications.notified, isEmpty);
  });

  test('keeps GNOME quiet while focusing, and gives the banners back '
      'after', () async {
    const quiet = PomodoroProfile(id: 'classic', doNotDisturb: true);
    final run = PomodoroRun.ready(quiet).started(DateTime.now().toUtc());

    expect(await platform.mayKeepQuiet(), isTrue);
    await platform.show(notice(run));
    expect(banners, 'false');

    await platform.clear();
    expect(banners, 'true');
  });

  test('keeps GNOME quiet while studying, a focus ending meanwhile '
      "leaving it quiet, until both are over (the developer's list of 17 "
      'Dec 2026)', () async {
    const quiet = PomodoroProfile(id: 'classic', doNotDisturb: true);
    final run = PomodoroRun.ready(quiet).started(DateTime.now().toUtc());
    expect(platform.canKeepQuiet, isTrue);

    await platform.keepQuietWhileStudying(quiet: true);
    expect(banners, 'false');
    await platform.show(notice(run));
    await platform.clear();
    expect(banners, 'false', reason: 'still studying');

    await platform.keepQuietWhileStudying(quiet: false);
    expect(banners, 'true');
  });

  test('alerts when the phase ends', () async {
    const short = PomodoroProfile(id: 'short', focusMinutes: 1);
    final run = PomodoroRun(
      profile: short,
      phase: PomodoroPhase.focus,
      endsAt: DateTime.now().toUtc().add(const Duration(milliseconds: 200)),
    );

    await platform.show(notice(run));
    await eventually(() => notifications.notified.isNotEmpty);

    final alert = notifications.notified.single;
    expect((alert[3] as DBusString).value, 'Time for a break');
    expect(
      (alert[6] as DBusDict).children[const DBusString('sound-name')],
      const DBusVariant(DBusString('complete')),
    );
  });

  test(
    'alerts as critical while a study session keeps the banners off, '
    "which GNOME shows all the same (the developer's, 18 Dec 2026)",
    () async {
      const short = PomodoroProfile(id: 'short', focusMinutes: 1);
      PomodoroRun ending() => PomodoroRun(
        profile: short,
        phase: PomodoroPhase.focus,
        endsAt: DateTime.now().toUtc().add(const Duration(milliseconds: 200)),
      );
      DBusVariant? urgency(List<DBusValue> alert) =>
          (alert[6] as DBusDict).children[const DBusString('urgency')]
              as DBusVariant?;

      await platform.show(notice(ending()));
      await eventually(() => notifications.notified.length == 1);
      expect(
        urgency(notifications.notified.last),
        const DBusVariant(DBusByte(1)),
      );

      await platform.keepQuietWhileStudying(quiet: true);
      await platform.show(notice(ending()));
      await eventually(() => notifications.notified.length == 2);
      expect(
        urgency(notifications.notified.last),
        const DBusVariant(DBusByte(2)),
      );
      expect(banners, 'false', reason: 'the session keeps quiet');
    },
  );

  group('where the top bar shows icons', () {
    late _Watcher watcher;
    late DBusClient shell;

    setUp(() async => (watcher, shell) = await startWatcher());
    tearDown(() => shell.close());

    test('the timer counts down there, its buttons in its menu', () async {
      final run = PomodoroRun.ready(
        PomodoroProfile.classic,
      ).started(DateTime.now().toUtc());
      final pressed = platform.actions.first;

      await platform.show(notice(run));

      // Registered by its path, as libayatana-appindicator does: the snap's
      // rules let the item bind no name, and send the label's signal only
      // from there.
      final [registered] = watcher.registered;
      expect(registered, '/org/ayatana/NotificationItem/halkyon');
      final name = app.uniqueName;
      expect(notifications.notified, isEmpty);
      final item = DBusRemoteObject(
        shell,
        name: name,
        path: DBusObjectPath(registered),
      );
      expect(
        await item.getProperty('org.kde.StatusNotifierItem', 'XAyatanaLabel'),
        isA<DBusString>().having((label) => label.value, 'value', '25:00'),
      );
      final menu = DBusRemoteObject(
        shell,
        name: name,
        path: DBusObjectPath('/MenuBar'),
      );
      final layout = await menu.callMethod(
        'com.canonical.dbusmenu',
        'GetLayout',
        [const DBusInt32(0), const DBusInt32(-1), DBusArray.string(const [])],
        replySignature: DBusSignature('u(ia{sv}av)'),
      );
      final children =
          ((layout.values[1] as DBusStruct).children[2] as DBusArray).children;
      String labelOf(DBusValue child) =>
          (((child as DBusVariant).value as DBusStruct).children[1] as DBusDict)
              .children[const DBusString('label')]!
              .asVariant()
              .asString();
      expect(children.map(labelOf), [
        'Focus 1 of 4 · Classic',
        'Pause',
        'Skip',
        'Stop',
      ]);

      await menu.callMethod('com.canonical.dbusmenu', 'Event', [
        const DBusInt32(3),
        const DBusString('clicked'),
        const DBusVariant(DBusString('')),
        const DBusUint32(0),
      ], replySignature: DBusSignature(''));
      expect(
        await pressed.timeout(const Duration(seconds: 5)),
        PomodoroAction.skip,
      );

      await platform.clear();
      expect(
        await item.getProperty('org.kde.StatusNotifierItem', 'Status'),
        const DBusString('Passive'),
      );
    });

    test('changes that come at once register the item once', () async {
      final run = PomodoroRun.ready(PomodoroProfile.classic);

      await Future.wait([
        platform.show(notice(run.started(DateTime.now().toUtc()))),
        platform.show(notice(run)),
      ]);

      expect(watcher.registered, hasLength(1));
    });

    test('the item registers again with a watcher that restarts', () async {
      final run = PomodoroRun.ready(PomodoroProfile.classic);
      await platform.show(notice(run));
      expect(watcher.registered, hasLength(1));

      await shell.close();
      (watcher, shell) = await startWatcher();
      await eventually(() => watcher.registered.isNotEmpty);

      expect(watcher.registered, hasLength(1));
    });

    test('suggests nothing', () async {
      expect(await platform.suggestsTopBar.first, isFalse);
    });
  });

  group('without a top bar for it', () {
    late DBusClient gnomeShell;

    setUp(() async {
      gnomeShell = DBusClient(address);
      await gnomeShell.requestName('org.gnome.Shell');
    });
    tearDown(() => gnomeShell.close());

    test('suggests setting one up on GNOME, until dismissed', () async {
      final suggestions = <bool>[];
      final subscription = platform.suggestsTopBar.listen(suggestions.add);
      addTearDown(subscription.cancel);
      await eventually(() => suggestions.isNotEmpty);
      expect(suggestions, [true]);

      await platform.dismissTopBarSuggestion();
      await eventually(() => suggestions.length > 1);
      expect(suggestions, [true, false]);
      expect(await newPlatform().suggestsTopBar.first, isFalse);
    });

    test('suggests nothing elsewhere than on GNOME', () async {
      await gnomeShell.close();
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(await newPlatform().suggestsTopBar.first, isFalse);
    });

    test('stops suggesting once a watcher turns up', () async {
      final suggestions = <bool>[];
      final subscription = platform.suggestsTopBar.listen(suggestions.add);
      addTearDown(subscription.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      final (_, shell) = await startWatcher();
      addTearDown(shell.close);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(suggestions.last, isFalse);
    });

    test(
      'setting up switches on the extension where it is installed',
      () async {
        final extensions = _Extensions({'ubuntu-appindicators@ubuntu.com'});
        await serverSide.requestName('org.gnome.Shell.Extensions');
        await serverSide.registerObject(extensions);

        await platform.setUpTopBar();

        expect(extensions.calls, [
          'GetExtensionInfo ubuntu-appindicators@ubuntu.com',
          'EnableExtension ubuntu-appindicators@ubuntu.com',
        ]);
        expect(opened, isEmpty);
      },
    );

    test('setting up has GNOME install it where it is not', () async {
      final extensions = _Extensions({});
      await serverSide.requestName('org.gnome.Shell.Extensions');
      await serverSide.registerObject(extensions);

      await platform.setUpTopBar();

      expect(
        extensions.calls.last,
        'InstallRemoteExtension appindicatorsupport@rgcjonas.gmail.com',
      );
      expect(opened, isEmpty);
    });

    test("setting up opens the extension's page where GNOME can't be "
        'asked', () async {
      await platform.setUpTopBar();

      expect(opened.single.host, 'extensions.gnome.org');
    });
  });

  test('an icon of the timer is drawn for the top bar', () {
    final icon = timerIcon(24);

    expect(icon, hasLength(24 * 24 * 4));
    // The ring's top and the centre: ink and none.
    expect(icon[(6 * 24 + 12) * 4], greaterThan(200));
    expect(icon[(16 * 24 + 9) * 4], 0);
  });
}
