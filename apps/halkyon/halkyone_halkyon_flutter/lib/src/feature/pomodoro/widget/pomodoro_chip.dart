import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The Pomodoro timer, small, while studying: the time left of its phase
/// beside a timer (or a pause while paused), in the primary colour while
/// focusing and teal on a break. Only to watch: the timer is worked from its
/// card and its notification. Nothing while no timer is set, or where the
/// device's settings leave it out of studying.
class const PomodoroChip({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final run = context.watch<PomodoroBloc>().state.run;
    final shown = context.select<DeviceSettingsBloc, bool>(
      (bloc) => bloc.state.pomodoroWhileStudying,
    );
    if (run == null || !shown) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final color = run.phase.isBreak ? Colors.teal : theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            run.isRunning ? LucideIcons.timer : LucideIcons.pause,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 4),
          PomodoroCountdown(
            run: run,
            style: theme.textTheme.labelLarge?.copyWith(
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
