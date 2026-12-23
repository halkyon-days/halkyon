import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Over a locked study session: a light scrim that takes every touch, so a
/// stray one rates nothing and closes nothing. A tap shows the way out for
/// three seconds, darkening the scrim; [onUnlock] is called from there.
///
/// While it is up, a running Pomodoro timer pauses, and it goes on once
/// the lock is gone, as long as nobody touched it meanwhile.
class const StudyLock({required final VoidCallback onUnlock, super.key})
    extends StatefulWidget {
  @override
  State<StudyLock> createState() => _StudyLockState();
}

class _StudyLockState() extends State<StudyLock> {
  /// How long the way out shows after a tap.
  static const _showFor = Duration(seconds: 3);

  late final PomodoroBloc _pomodoro = context.read<PomodoroBloc>();

  /// Whether the lock paused the Pomodoro timer, to go on with it after.
  var _paused = false;

  var _shown = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    // A field being typed in (a reading) lets go, and its keyboard with
    // it: nothing behind the lock answers a key.
    FocusManager.instance.primaryFocus?.unfocus();
    if (_pomodoro.state.run?.isRunning ?? false) {
      _paused = true;
      _pomodoro.add(const PomodoroEventPauseRequested());
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    // Gone, also when the session is left locked: the timer goes on if it
    // is still paused as the lock left it.
    if (_pomodoro.state.run case final run? when _paused && !run.isRunning) {
      _pomodoro.add(const PomodoroEventResumeRequested());
    }
    super.dispose();
  }

  void _show() {
    _hide?.cancel();
    setState(() => _shown = true);
    _hide = Timer(_showFor, () {
      if (mounted) {
        setState(() => _shown = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _show,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          color: colors.scrim.withValues(alpha: _shown ? 0.45 : 0.12),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: _shown
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        tooltip: l10n.studyUnlock,
                        iconSize: 32,
                        icon: const Icon(LucideIcons.lockOpen),
                        onPressed: widget.onUnlock,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.studyTapToUnlock,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
