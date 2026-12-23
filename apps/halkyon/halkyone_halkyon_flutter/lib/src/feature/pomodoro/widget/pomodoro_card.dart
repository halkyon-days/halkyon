import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_profiles_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The Pomodoro timer on Home: the profile it runs (chosen here while no
/// timer is set), the time left of the phase and which phase it is, and
/// starting, pausing, skipping and stopping it; where the desktop's top bar
/// could show the timer but doesn't, how to set that up.
class const PomodoroCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<PomodoroBloc>().state;
    final run = state.run;
    final profile = run?.profile ?? state.settings.selected;
    void send(PomodoroEvent event) => context.read<PomodoroBloc>().add(event);
    return HomeCard(
      title: l10n.pomodoroTitle,
      // The profile's name takes the room left, cut short there.
      trailingFills: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: run == null
                ? PopupMenuButton<String>(
                    tooltip: l10n.pomodoroChooseProfile,
                    initialValue: profile.id,
                    onSelected: (id) => send(PomodoroEventProfileChosen(id)),
                    itemBuilder: (context) => [
                      for (final each in state.settings.profiles)
                        PopupMenuItem(
                          value: each.id,
                          child: CutText(
                            l10n.pomodoroProfileName(each),
                            maxLines: 1,
                          ),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: CutText(
                              l10n.pomodoroProfileName(profile),
                              maxLines: 1,
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(LucideIcons.chevronDown, size: 18),
                        ],
                      ),
                    ),
                  )
                : CutText(
                    l10n.pomodoroProfileName(profile),
                    maxLines: 1,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
          ),
          IconButton(
            tooltip: l10n.pomodoroProfiles,
            icon: const Icon(LucideIcons.settings2),
            onPressed: () => showPomodoroProfilesSheet(context),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: PomodoroCountdown(
              run: run ?? PomodoroRun.ready(profile),
              style: theme.textTheme.displayMedium,
            ),
          ),
          Center(
            child: Text(
              switch (run) {
                null => l10n.pomodoroSummaryOf(profile),
                final run when !run.isRunning =>
                  '${l10n.pomodoroPhaseTitle(run)} · ${l10n.pomodoroPaused}',
                final run => l10n.pomodoroPhaseTitle(run),
              },
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (run == null)
                FilledButton.icon(
                  onPressed: () => send(const PomodoroEventStartRequested()),
                  icon: const Icon(LucideIcons.play),
                  label: Text(l10n.pomodoroStart),
                )
              else ...[
                if (run.isRunning)
                  FilledButton.tonalIcon(
                    onPressed: () => send(const PomodoroEventPauseRequested()),
                    icon: const Icon(LucideIcons.pause),
                    label: Text(l10n.pomodoroPause),
                  )
                else
                  FilledButton.icon(
                    onPressed: () => send(const PomodoroEventResumeRequested()),
                    icon: const Icon(LucideIcons.play),
                    label: Text(l10n.pomodoroResume),
                  ),
                OutlinedButton.icon(
                  onPressed: () => send(const PomodoroEventSkipRequested()),
                  icon: const Icon(LucideIcons.skipForward),
                  label: Text(l10n.pomodoroSkip),
                ),
                OutlinedButton.icon(
                  onPressed: () => send(const PomodoroEventStopRequested()),
                  icon: const Icon(LucideIcons.square),
                  label: Text(l10n.pomodoroStop),
                ),
              ],
            ],
          ),
          const _TopBarSuggestion(),
        ],
      ),
    );
  }
}

/// On a desktop whose top bar shows no icons (GNOME without the AppIndicator
/// extension), a suggestion to set it up, until the person dismisses it.
class const _TopBarSuggestion() extends StatefulWidget {
  @override
  State<_TopBarSuggestion> createState() => _TopBarSuggestionState();
}

class _TopBarSuggestionState() extends State<_TopBarSuggestion> {
  late final PomodoroPlatform _platform = Dependencies.of(
    context,
  ).pomodoro;
  StreamSubscription<bool>? _suggestions;
  var _suggests = false;

  @override
  void initState() {
    super.initState();
    _suggestions = _platform.suggestsTopBar.listen(
      (suggests) => setState(() => _suggests = suggests),
    );
  }

  @override
  void dispose() {
    unawaited(_suggestions?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_suggests) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(LucideIcons.panelTop, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.pomodoroTopBarHint,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _platform.dismissTopBarSuggestion,
                    child: Text(l10n.pomodoroTopBarDismiss),
                  ),
                  FilledButton.tonal(
                    onPressed: _platform.setUpTopBar,
                    child: Text(l10n.pomodoroTopBarSetUp),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What is left of [run]'s phase, counting down each second while it runs.
class const PomodoroCountdown({
  required final PomodoroRun run,
  final TextStyle? style,
  super.key,
}) extends StatefulWidget {
  @override
  State<PomodoroCountdown> createState() => _PomodoroCountdownState();
}

class _PomodoroCountdownState() extends State<PomodoroCountdown> {
  Timer? _ticks;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  @override
  void didUpdateWidget(PomodoroCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tick();
  }

  void _tick() {
    _ticks?.cancel();
    if (widget.run.isRunning) {
      _ticks = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void dispose() {
    _ticks?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    formatPomodoroLeft(widget.run.leftAt(clock.now().toUtc())),
    style: widget.style?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}
