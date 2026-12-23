import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Whether [state] has a recording the person may want back to: one under
/// way, or stopped and neither saved nor discarded.
bool showsRecordingBar(RecordingState state) =>
    state.phase == RecordingPhase.recording ||
    state.phase == RecordingPhase.stopped;

/// The recording under way above the navigation bar on every tab (ADR 0030,
/// D60, as Strava's): its activity, its moving time and distance, paused or
/// stopped, leading back to it.
class const RecordingBar({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<RecordingBloc, RecordingState>(
      builder: (context, state) {
        final live = state.live;
        final activity =
            live?.activity ?? state.recording?.activity ?? state.lastActivity;
        final metres = live?.distanceMetres;
        final detail = switch (state.phase) {
          RecordingPhase.stopped => l10n.recordingBarStopped,
          _ when live == null => '',
          _ when live.paused => l10n.recordingPausedByHand,
          _ => [
            clockTime(live.movingTime),
            if (metres != null)
              l10n.recordingBarDistance(kilometres(locale, metres)),
          ].join(' · '),
        };
        return Material(
          color: scheme.primaryContainer,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openRecordingScreen(context),
            child: Semantics(
              button: true,
              label: l10n.recordBack,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.circleDot,
                      size: 20,
                      color: state.phase == RecordingPhase.recording
                          ? scheme.error
                          : scheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        activityName(l10n, activity),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: scheme.onPrimaryContainer),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      color: scheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
