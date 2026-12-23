import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the person's Pomodoro profiles, to choose, change, add and delete
/// them; every change is kept as it happens.
Future<void> showPomodoroProfilesSheet(BuildContext context) =>
    showAdaptiveSheet<void>(
      context,
      builder: (context) => const _ProfilesSheet(),
    );

class const _ProfilesSheet() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<PomodoroBloc>().state.settings;
    return SheetScaffold(
      title: l10n.pomodoroProfiles,
      footer: Align(
        alignment: Alignment.centerRight,
        child: FilledButton.tonalIcon(
          onPressed: () => _edit(
            context,
            PomodoroProfile(id: _newId()),
            deletable: false,
          ),
          icon: const Icon(LucideIcons.plus),
          label: Text(l10n.pomodoroAddProfile),
        ),
      ),
      body: RadioGroup<String>(
        groupValue: settings.selected.id,
        onChanged: (id) {
          if (id != null) {
            context.read<PomodoroBloc>().add(PomodoroEventProfileChosen(id));
          }
        },
        child: Column(
          children: [
            for (final profile in settings.profiles)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Radio<String>(value: profile.id),
                onTap: () => context.read<PomodoroBloc>().add(
                  PomodoroEventProfileChosen(profile.id),
                ),
                title: CutText(
                  l10n.pomodoroProfileName(profile),
                  maxLines: 2,
                ),
                subtitle: Text(l10n.pomodoroSummaryOf(profile)),
                trailing: IconButton(
                  tooltip: l10n.pomodoroEditProfile,
                  icon: const Icon(LucideIcons.pencil),
                  onPressed: () => _edit(
                    context,
                    profile,
                    deletable: settings.profiles.length > 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    PomodoroProfile profile, {
    required bool deletable,
  }) => showAdaptiveSheet<void>(
    context,
    builder: (context) => _ProfileSheet(initial: profile, deletable: deletable),
  );
}

/// An id no other profile of the person has.
String _newId() =>
    'p${clock.now().microsecondsSinceEpoch.toRadixString(36)}'
    '${math.Random().nextInt(1 << 30).toRadixString(36)}';

/// One profile to change, kept with Save.
class const _ProfileSheet({
  required final PomodoroProfile initial,
  required final bool deletable,
}) extends StatefulWidget {
  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState() extends State<_ProfileSheet> {
  late var _profile = widget.initial;
  late final _name = TextEditingController(text: widget.initial.name);
  var _quietDenied = false;

  // Asking may open the system's settings, where the person allows it and
  // comes back: then the switch goes on by itself.
  late final AppLifecycleListener _comingBack;

  @override
  void initState() {
    super.initState();
    _comingBack = AppLifecycleListener(onResume: _lookAgainAtQuiet);
  }

  @override
  void dispose() {
    _comingBack.dispose();
    _name.dispose();
    super.dispose();
  }

  void _change(PomodoroProfile profile) => setState(() => _profile = profile);

  Future<void> _toggleQuiet(bool on) async {
    if (!on) {
      _change(_profile.copyWith(doNotDisturb: false));
      return;
    }
    await _quiet(ask: true);
  }

  Future<void> _lookAgainAtQuiet() async {
    if (_quietDenied) {
      await _quiet(ask: false);
    }
  }

  /// Keeps quiet in this profile if the person allows it, asking them when
  /// [ask]; says so otherwise.
  Future<void> _quiet({required bool ask}) async {
    final allowed = await Dependencies.of(
      context,
    ).pomodoro.mayKeepQuiet(ask: ask);
    if (mounted) {
      setState(() {
        _quietDenied = !allowed;
        if (allowed) {
          _profile = _profile.copyWith(doNotDisturb: true);
        }
      });
    }
  }

  void _save() {
    final name = _name.text.trim();
    final profile = PomodoroProfile(
      id: _profile.id,
      name: name.isEmpty ? null : name,
      focusMinutes: _profile.focusMinutes,
      shortBreakMinutes: _profile.shortBreakMinutes,
      longBreakMinutes: _profile.longBreakMinutes,
      longBreakAfter: _profile.longBreakAfter,
      autoStartFocus: _profile.autoStartFocus,
      autoStartBreaks: _profile.autoStartBreaks,
      doNotDisturb: _profile.doNotDisturb,
    );
    context.read<PomodoroBloc>().add(PomodoroEventProfileSaved(profile));
    Navigator.of(context).pop();
  }

  void _delete() {
    context.read<PomodoroBloc>().add(PomodoroEventProfileDeleted(_profile.id));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleSmall;
    final error = theme.colorScheme.error;
    Widget minutes(
      String label,
      int value, {
      required int step,
      required int min,
      required ValueChanged<int> onChanged,
      String? zero,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(label, style: heading),
        const SizedBox(height: 8),
        CountStepper(
          value: value == 0 && zero != null
              ? zero
              : l10n.pomodoroMinutes(value),
          onFewer: value > min
              ? () => onChanged(math.max(min, value - step))
              : null,
          onMore: value < PomodoroProfile.maxMinutes
              ? () => onChanged(value + step)
              : null,
        ),
      ],
    );
    return SheetScaffold(
      title: l10n.pomodoroEditProfile,
      footer: Row(
        children: [
          if (widget.deletable)
            TextButton.icon(
              onPressed: _delete,
              icon: Icon(LucideIcons.trash2, color: error),
              label: Text(
                l10n.pomodoroDeleteProfile,
                style: TextStyle(color: error),
              ),
            ),
          const Spacer(),
          FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          TextField(
            maxLength: TextLimits.name,
            buildCounter: nearLimitCounter,
            controller: _name,
            decoration: InputDecoration(
              labelText: l10n.pomodoroName,
              hintText: l10n.pomodoroProfileName(
                PomodoroProfile(id: _profile.id),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          minutes(
            l10n.pomodoroFocusLength,
            _profile.focusMinutes,
            step: 5,
            min: 5,
            onChanged: (value) =>
                _change(_profile.copyWith(focusMinutes: value)),
          ),
          minutes(
            l10n.pomodoroShortBreakLength,
            _profile.shortBreakMinutes,
            step: 1,
            min: 1,
            onChanged: (value) =>
                _change(_profile.copyWith(shortBreakMinutes: value)),
          ),
          minutes(
            l10n.pomodoroLongBreakLength,
            _profile.longBreakMinutes,
            step: 5,
            min: PomodoroProfile.noLongBreak,
            zero: l10n.pomodoroNoLongBreak,
            onChanged: (value) =>
                _change(_profile.copyWith(longBreakMinutes: value)),
          ),
          if (_profile.hasLongBreak) ...[
            const SizedBox(height: 16),
            Text(l10n.pomodoroLongBreakAfter, style: heading),
            const SizedBox(height: 8),
            CountStepper(
              value: '${_profile.longBreakAfter}',
              onFewer: _profile.longBreakAfter > 2
                  ? () => _change(
                      _profile.copyWith(
                        longBreakAfter: _profile.longBreakAfter - 1,
                      ),
                    )
                  : null,
              onMore:
                  _profile.longBreakAfter < PomodoroProfile.maxLongBreakAfter
                  ? () => _change(
                      _profile.copyWith(
                        longBreakAfter: _profile.longBreakAfter + 1,
                      ),
                    )
                  : null,
            ),
          ],
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.pomodoroAutoStartBreaks),
            value: _profile.autoStartBreaks,
            onChanged: (value) =>
                _change(_profile.copyWith(autoStartBreaks: value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.pomodoroAutoStartFocus),
            value: _profile.autoStartFocus,
            onChanged: (value) =>
                _change(_profile.copyWith(autoStartFocus: value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.pomodoroDoNotDisturb),
            subtitle: Text(
              _quietDenied
                  ? l10n.pomodoroDoNotDisturbDenied
                  : l10n.pomodoroDoNotDisturbHint,
              style: _quietDenied ? TextStyle(color: error) : null,
            ),
            value: _profile.doNotDisturb,
            onChanged: _toggleQuiet,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
