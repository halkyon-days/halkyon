import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:dbus/dbus.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/status_notifier_item.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

/// Runs a command, as [Process.run] does; given for tests.
typedef RunCommand = Future<ProcessResult> Function(
  String command,
  List<String> arguments,
);

/// The Pomodoro timer on a Linux desktop, over the session bus.
///
/// Where the desktop shows icons in its top bar (GNOME with the AppIndicator
/// extension, which Ubuntu has built in; KDE), the timer counts down there,
/// with its buttons in the icon's menu (`StatusNotifierItem`). Elsewhere the
/// timer shows in the app alone, and on GNOME the app suggests the extension
/// (decided 2026-10-07: a suggestion, no notification standing in; an app
/// can't install or switch on a Shell extension by itself).
///
/// When a phase ends, an alert with sound comes through the notification
/// server (`org.freedesktop.Notifications`, which the snap's `desktop` plug
/// allows), while the app runs: a desktop app's timer lives no longer than
/// the app. GNOME's banners stay off while focusing (`show-banners`, through
/// `gsettings`), the value before kept in [_folder], so that it comes back
/// also after a crash; so is the person's no to the suggestion.
class LinuxPomodoroPlatform(
  final DBusClient _bus,
  final Directory _folder, {
  RunCommand run = Process.run,
  Future<void> Function(Uri page) open = _openPage,
}) implements PomodoroPlatform {
  static const _notifications = 'org.freedesktop.Notifications';
  static const _watcher = 'org.kde.StatusNotifierWatcher';
  static const _extensions = 'org.gnome.Shell.Extensions';

  /// AppIndicator support: Ubuntu's own build, then the one on
  /// extensions.gnome.org.
  static const _indicatorExtensions = [
    'ubuntu-appindicators@ubuntu.com',
    'appindicatorsupport@rgcjonas.gmail.com',
  ];
  static final _extensionPage = Uri.parse(
    'https://extensions.gnome.org/extension/615/appindicator-support/',
  );

  final RunCommand _run = run;
  final Future<void> Function(Uri page) _open = open;

  late final File _quietBefore = File(
    p.join(_folder.path, 'pomodoro_quiet_before'),
  );
  late final File _topBarDismissed = File(
    p.join(_folder.path, 'pomodoro_top_bar_dismissed'),
  );

  /// The timer in the top bar, where the desktop shows such icons.
  late final _indicator = StatusNotifierItem(_bus, id: 'halkyon')
    ..chosen.listen((key) {
      if (PomodoroAction.values.asNameMap()[key] case final action?) {
        _actions.add(action);
      }
    });
  final _actions = StreamController<PomodoroAction>.broadcast();
  final _suggestionChanges = StreamController<void>.broadcast();
  Timer? _ticks;
  Timer? _alert;

  // One change at a time: each waits for the bus, and the next mustn't meet
  // it half done (an indicator registered twice, a ticking label left over).
  final _queue = SerialQueue();

  static Future<void> _openPage(Uri page) async {
    await launchUrl(page);
  }

  late final _server = DBusRemoteObject(
    _bus,
    name: _notifications,
    path: DBusObjectPath('/org/freedesktop/Notifications'),
  );

  @override
  Future<void> show(PomodoroNotice notice) => _queue.run(() => _show(notice));

  Future<void> _show(PomodoroNotice notice) async {
    final labels = notice.actions;
    final buttons = [
      if (notice.isRunning) PomodoroAction.pause else PomodoroAction.resume,
      PomodoroAction.skip,
      PomodoroAction.stop,
    ];
    String left() => formatPomodoroLeft(switch (notice.endsAt) {
      final endsAt? => endsAt.difference(clock.now()),
      null => notice.left,
    });
    _ticks?.cancel();
    var inTopBar = false;
    try {
      inTopBar = await _indicator.show(
        title: notice.title,
        label: left(),
        entries: [
          (key: '', label: '${notice.title} · ${notice.text}', enabled: false),
          for (final action in buttons)
            (
              key: action.name,
              label: labels[action] ?? action.name,
              enabled: true,
            ),
        ],
      );
    } on Exception catch (error) {
      log(
        "Couldn't show the timer in the top bar",
        name: 'Pomodoro',
        error: error,
      );
    }
    if (inTopBar && notice.isRunning) {
      _ticks = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_indicator.label(left())),
      );
    }
    _alert?.cancel();
    if (notice.endsAt case final endsAt?) {
      _alert = Timer(
        endsAt.difference(clock.now()),
        () => _queue.run(() => _alertEnd(notice)),
      );
    }
    await (notice.quiet ? _keepQuiet(_focusing) : _restoreQuiet(_focusing));
  }

  Future<void> _alertEnd(PomodoroNotice notice) async {
    // The alert is heard, the focus's quiet over first.
    await _restoreQuiet(_focusing);
    // A study session still keeping the banners off: critical, which GNOME
    // shows all the same, staying until dismissed (the developer's, 18 Dec
    // 2026: the timer's alert always comes through).
    final quiet = _keepingQuiet.isNotEmpty;
    try {
      await _server.callMethod(
        _notifications,
        'Notify',
        [
          const DBusString('Halkyon'),
          const DBusUint32(0),
          const DBusString(''),
          DBusString(notice.alertTitle),
          DBusString(notice.alertText),
          DBusArray.string(const []),
          DBusDict.stringVariant({
            'desktop-entry': DBusString(_desktopEntry),
            'sound-name': const DBusString('complete'),
            'urgency': DBusByte(quiet ? 2 : 1),
          }),
          const DBusInt32(-1),
        ],
        replySignature: DBusSignature('u'),
      );
    } on Exception catch (error) {
      // No notification server, or none on the bus.
      log("Couldn't alert", name: 'Pomodoro', error: error);
    }
  }

  /// The desktop file the alerts belong to, for their icon and name.
  static String get _desktopEntry =>
      switch (Platform.environment['SNAP_NAME']) {
        final snap? => '${snap}_halkyon',
        null => 'halkyon',
      };

  @override
  Future<void> clear() => _queue.run(_clear);

  Future<void> _clear() async {
    _alert?.cancel();
    _ticks?.cancel();
    try {
      await _indicator.hide();
    } on Exception catch (error) {
      log("Couldn't take the timer away", name: 'Pomodoro', error: error);
    }
    await _restoreQuiet(_focusing);
  }

  @override
  Stream<PomodoroAction> get actions => _actions.stream;

  // A desktop app's timer lives no longer than the app, and the bloc looks
  // again after a suspend.
  @override
  Stream<void> get phaseEnds => const Stream.empty();

  @override
  Future<bool> takeStoppedOutside() async => false;

  @override
  Stream<bool> get suggestsTopBar {
    late final StreamController<bool> suggestions;
    StreamSubscription<void>? watcherChanges;
    StreamSubscription<void>? dismissals;
    Future<void> check() async {
      final suggests = await _suggestsTopBar();
      if (!suggestions.isClosed) {
        suggestions.add(suggests);
      }
    }

    suggestions = StreamController<bool>(
      onListen: () {
        watcherChanges = _bus.nameOwnerChanged
            .where((change) => change.name == _watcher)
            .listen((_) => unawaited(check()));
        dismissals = _suggestionChanges.stream.listen(
          (_) => unawaited(check()),
        );
        unawaited(check());
      },
      onCancel: () async {
        await watcherChanges?.cancel();
        await dismissals?.cancel();
      },
    );
    return suggestions.stream;
  }

  Future<bool> _suggestsTopBar() async {
    if (_topBarDismissed.existsSync()) {
      return false;
    }
    try {
      // GNOME's Shell on the bus, rather than XDG_CURRENT_DESKTOP, which
      // what starts the app may have changed (VS Code's terminal says Unity).
      return await _bus.nameHasOwner('org.gnome.Shell') &&
          !await _bus.nameHasOwner(_watcher);
    } on Exception {
      // No session bus to ask: nothing to set up either.
      return false;
    }
  }

  @override
  Future<void> setUpTopBar() async {
    final shell = DBusRemoteObject(
      _bus,
      name: _extensions,
      path: DBusObjectPath('/org/gnome/Shell/Extensions'),
    );
    try {
      for (final uuid in _indicatorExtensions) {
        final info = await shell.callMethod(
          _extensions,
          'GetExtensionInfo',
          [DBusString(uuid)],
          replySignature: DBusSignature('a{sv}'),
        );
        if ((info.values.single as DBusDict).children.isNotEmpty) {
          // Installed, but switched off.
          await shell.callMethod(
            _extensions,
            'EnableExtension',
            [DBusString(uuid)],
            replySignature: DBusSignature('b'),
          );
          return;
        }
      }
      // GNOME asks the person, and fetches it from extensions.gnome.org.
      await shell.callMethod(
        _extensions,
        'InstallRemoteExtension',
        [DBusString(_indicatorExtensions.last)],
        replySignature: DBusSignature('s'),
      );
    } on Exception catch (error) {
      // Not GNOME's Shell on the bus, or a sandbox that won't let the app
      // ask it: the extension's page, where the person can.
      log(
        "Couldn't ask GNOME for the extension",
        name: 'Pomodoro',
        error: error,
      );
      await _open(_extensionPage);
    }
  }

  @override
  Future<void> dismissTopBarSuggestion() async {
    _topBarDismissed.createSync(recursive: true);
    _suggestionChanges.add(null);
  }

  static const _banners = ['org.gnome.desktop.notifications', 'show-banners'];

  @override
  Future<bool> mayKeepQuiet({bool ask = false}) async {
    try {
      return (await _run('gsettings', ['get', ..._banners])).exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  @override
  bool get canKeepQuiet => true;

  @override
  Future<void> keepQuietWhileStudying({required bool quiet}) => _queue.run(
    () => quiet ? _keepQuiet(_studying) : _restoreQuiet(_studying),
  );

  /// Who keeps the desktop quiet: the timer's focus, a study session.
  static const _focusing = 'focusing';
  static const _studying = 'studying';

  /// Those keeping it quiet now; the banners come back once none does.
  /// Empty as the app starts, so that the first to end its quiet gives
  /// back what a crash left kept.
  final _keepingQuiet = <String>{};

  Future<void> _keepQuiet(String who) async {
    _keepingQuiet.add(who);
    try {
      if (!_quietBefore.existsSync()) {
        final before = await _run('gsettings', ['get', ..._banners]);
        if (before.exitCode != 0) {
          return;
        }
        _quietBefore
          ..createSync(recursive: true)
          ..writeAsStringSync((before.stdout as String).trim());
      }
      await _run('gsettings', ['set', ..._banners, 'false']);
    } on ProcessException catch (error) {
      log("Couldn't keep quiet", name: 'Pomodoro', error: error);
    }
  }

  Future<void> _restoreQuiet(String who) async {
    _keepingQuiet.remove(who);
    if (_keepingQuiet.isNotEmpty || !_quietBefore.existsSync()) {
      return;
    }
    try {
      await _run('gsettings', [
        'set',
        ..._banners,
        _quietBefore.readAsStringSync(),
      ]);
      _quietBefore.deleteSync();
    } on ProcessException catch (error) {
      log("Couldn't end the quiet", name: 'Pomodoro', error: error);
    } on FileSystemException catch (error) {
      log("Couldn't end the quiet", name: 'Pomodoro', error: error);
    }
  }
}
