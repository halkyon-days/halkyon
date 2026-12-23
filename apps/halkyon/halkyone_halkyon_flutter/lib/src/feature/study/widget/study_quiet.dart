import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the device quiet while [child], a study session, is open, where
/// the device's settings ask it and the person allowed it (the developer's
/// list of 17 Dec 2026): Do Not Disturb on Android, no banners on GNOME,
/// what was before back once the session is left or the setting is off.
class const QuietWhileStudying({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<QuietWhileStudying> createState() => _QuietWhileStudyingState();
}

class _QuietWhileStudyingState() extends State<QuietWhileStudying> {
  late final PomodoroPlatform _platform = Dependencies.of(context).pomodoro;
  var _quiet = false;

  Future<void> _keep(bool asked) async {
    if (asked == _quiet) {
      return;
    }
    _quiet = asked;
    if (!asked) {
      await _platform.keepQuietWhileStudying(quiet: false);
    } else if (await _platform.mayKeepQuiet() && _quiet && mounted) {
      await _platform.keepQuietWhileStudying(quiet: true);
    }
  }

  @override
  void dispose() {
    if (_quiet) {
      unawaited(_platform.keepQuietWhileStudying(quiet: false));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asked = context.select<DeviceSettingsBloc, bool>(
      (bloc) => bloc.state.quietWhileStudying,
    );
    if (asked != _quiet) {
      unawaited(_keep(asked));
    }
    return widget.child;
  }
}

/// Whether a study session keeps the device quiet, a setting of this
/// device: a switch that asks for leave first (the system's settings may
/// open, and the switch goes on by itself once allowed there), or, where
/// no app may turn Do Not Disturb or Focus on, what to do instead.
class const QuietWhileStudyingTile({super.key}) extends StatefulWidget {
  @override
  State<QuietWhileStudyingTile> createState() => _QuietWhileStudyingTileState();
}

class _QuietWhileStudyingTileState() extends State<QuietWhileStudyingTile> {
  var _denied = false;

  // Asking may open the system's settings, where the person allows it and
  // comes back: then the switch goes on by itself, as the Pomodoro
  // timer's does.
  late final AppLifecycleListener _comingBack;

  @override
  void initState() {
    super.initState();
    _comingBack = AppLifecycleListener(
      onResume: () {
        if (_denied) {
          unawaited(_turnOn(ask: false));
        }
      },
    );
  }

  @override
  void dispose() {
    _comingBack.dispose();
    super.dispose();
  }

  Future<void> _turnOn({required bool ask}) async {
    final bloc = context.read<DeviceSettingsBloc>();
    final allowed = await Dependencies.of(
      context,
    ).pomodoro.mayKeepQuiet(ask: ask);
    if (!mounted) {
      return;
    }
    setState(() => _denied = !allowed);
    if (allowed) {
      bloc.add(const DeviceSettingsEventQuietWhileStudyingChosen(true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!Dependencies.of(context).pomodoro.canKeepQuiet) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.studyQuiet),
        subtitle: Text(l10n.studyQuietElsewhere),
      );
    }
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.studyQuiet),
      subtitle: Text(
        _denied ? l10n.pomodoroDoNotDisturbDenied : l10n.studyQuietHint,
        style: _denied ? TextStyle(color: theme.colorScheme.error) : null,
      ),
      value: context.select<DeviceSettingsBloc, bool>(
        (bloc) => bloc.state.quietWhileStudying,
      ),
      onChanged: (on) => on
          ? unawaited(_turnOn(ask: true))
          : context.read<DeviceSettingsBloc>().add(
              const DeviceSettingsEventQuietWhileStudyingChosen(false),
            ),
    );
  }
}
