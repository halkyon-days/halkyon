import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/widget/practice_texts.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A sitting under way, over the tabs (ADR 0038, D6): a ring of the time
/// passing with what is left inside, the practice's cue of the moment (the
/// silent timer's one line), Pause and Resume, and End. Ending early, or
/// leaving by back, asks whether to keep what was sat, from a minute on;
/// below one it simply ends. Sat to its end, it says so, kept.
class const SittingScreen({required final SittingPlan plan, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonScope.of<EnhydraPerson>(context);
    final messenger = ScaffoldMessenger.of(context);
    final keysMissing = AppLocalizations.of(context).keysMissing;
    return BlocProvider(
      create: (context) {
        final practice = context.read<PracticeCubit>();
        return SittingCubit(
          plan,
          settings: practice.state.settings,
          bells: person.bells,
          screen: person.screen,
          // A sound of the library looped under the silent timer (D16).
          sound: person.guide,
          soundSource: switch (plan.sound) {
            (:final file, item: _) => () => person.library.sourceOf(file),
            null => null,
          },
          keep: (sitting) async {
            try {
              await practice.keep(sitting);
            } on KeysMissing {
              messenger.showSnackBar(SnackBar(content: Text(keysMissing)));
            }
          },
        )..start();
      },
      child: _Sitting(plan: plan),
    );
  }
}

class const _Sitting({required final SittingPlan plan})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<SittingCubit>().state;
    final practice = switch (plan.practiceId) {
      final id? => practiceById(id),
      null => null,
    };
    final texts = practice == null ? null : practiceTexts(l10n, practice);
    final cue = switch ((practice, texts)) {
      (final practice?, final texts?) when texts.cues.isNotEmpty =>
        texts.cues[practice.cueAt(state.fraction)],
      _ => l10n.timerCue,
    };
    final done = state.phase == SittingPhase.done;
    return PopScope(
      canPop: done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_end(context));
        }
      },
      child: TopGradient(
        background: theme.colorScheme.surface,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            title: Text(sittingTitle(l10n, plan.practiceId)),
            automaticallyImplyLeading: false,
            leading: done
                ? null
                : IconButton(
                    tooltip: l10n.sittingEnd,
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => _end(context),
                  ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: done
                      ? [
                          Icon(
                            LucideIcons.sprout,
                            size: 64,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.sittingDoneTitle,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.sittingDoneMessage(state.elapsed.inMinutes),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(l10n.sittingDone),
                          ),
                        ]
                      : [
                          _Ring(state: state),
                          const SizedBox(height: 32),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 600),
                            child: Text(
                              cue,
                              key: ValueKey(cue),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (state.phase == SittingPhase.paused)
                                FilledButton.icon(
                                  icon: const Icon(LucideIcons.play),
                                  label: Text(l10n.sittingResume),
                                  onPressed: () =>
                                      context.read<SittingCubit>().resume(),
                                )
                              else
                                FilledButton.tonalIcon(
                                  icon: const Icon(LucideIcons.pause),
                                  label: Text(l10n.sittingPause),
                                  onPressed: () =>
                                      context.read<SittingCubit>().pause(),
                                ),
                              const SizedBox(width: 12),
                              TextButton(
                                onPressed: () => _end(context),
                                child: Text(l10n.sittingEnd),
                              ),
                            ],
                          ),
                        ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ends the sitting early: asks whether to keep it from a minute on, and
  /// leaves unless the person sits on.
  Future<void> _end(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SittingCubit>();
    final navigator = Navigator.of(context);
    if (cubit.state.phase == SittingPhase.done) {
      return;
    }
    final elapsed = cubit.state.elapsed;
    if (elapsed < shortestKept) {
      await cubit.end(keep: false);
      navigator.pop();
      return;
    }
    final running = cubit.state.phase == SittingPhase.sitting;
    cubit.pause();
    final keep = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.sittingEndTitle),
        content: Text(l10n.sittingEndMessage(elapsed.inMinutes)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.sittingSitOn),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.sittingDiscard),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.sittingKeep),
          ),
        ],
      ),
    );
    if (keep == null) {
      if (running) {
        cubit.resume();
      }
      return;
    }
    await cubit.end(keep: keep);
    navigator.pop();
  }
}

/// The time passing as a ring, what is left of it inside.
class const _Ring({required final SittingState state}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Counted down by the seconds begun, as clocks count down: 5:00 until a
    // whole second has passed.
    final left = (state.remaining.inMilliseconds + 999) ~/ 1000;
    final text = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
    return SizedBox.square(
      dimension: 240,
      child: CustomPaint(
        painter: _RingPainter(
          fraction: state.fraction,
          track: theme.colorScheme.surfaceContainerHighest,
          progress: theme.colorScheme.primary,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: theme.textTheme.displayMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (state.phase == SittingPhase.paused)
                Text(
                  AppLocalizations.of(context).sittingPaused,
                  style: theme.textTheme.labelLarge,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter({
  required final double fraction,
  required final Color track,
  required final Color progress,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const width = 10.0;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(rect, 0, 2 * pi, false, paint..color = track)
      ..drawArc(
        rect,
        -pi / 2,
        2 * pi * fraction,
        false,
        paint..color = progress,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction ||
      old.track != track ||
      old.progress != progress;
}
