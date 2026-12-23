import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/listening_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A library recording playing, over the tabs (ADR 0038, D16): its title
/// and speaker, Play and Pause, a bar to seek by and the time passed and
/// left; Stop leaves. Played to its end it says so, kept as a sitting (and
/// as its course's lesson done); one that can't play says so.
class const ListeningScreen({required final ListeningPlan plan, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonScope.of<EnhydraPerson>(context);
    final messenger = ScaffoldMessenger.of(context);
    final keysMissing = AppLocalizations.of(context).keysMissing;
    return BlocProvider(
      create: (context) {
        final practice = context.read<PracticeCubit>();
        final library = context.read<LibraryCubit>();
        Future<void> sealed(Future<void> Function() write) async {
          try {
            await write();
          } on KeysMissing {
            messenger.showSnackBar(SnackBar(content: Text(keysMissing)));
          }
        }

        final cubit = ListeningCubit(
          plan,
          player: person.guide,
          source: () => person.library.sourceOf(plan.audio.file),
          keep: (sitting) => sealed(() => practice.keep(sitting)),
          lessonDone: (lesson) => sealed(() => library.markDone(lesson)),
        );
        unawaited(cubit.start());
        return cubit;
      },
      child: _Listening(plan: plan),
    );
  }
}

class const _Listening({required final ListeningPlan plan})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<ListeningCubit>().state;
    final length = plan.length;
    final position = state.position > length ? length : state.position;
    return TopGradient(
      background: theme.colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(plan.item.title),
          leading: IconButton(
            tooltip: l10n.libraryStop,
            icon: const Icon(LucideIcons.x),
            onPressed: () => Navigator.of(context).pop(),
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
                children: switch (state.phase) {
                  ListeningPhase.done => [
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
                    Text(l10n.sittingDoneMessage(length.inMinutes)),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.sittingDone),
                    ),
                  ],
                  ListeningPhase.failed => [
                    Text(l10n.libraryPlayFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.sittingDone),
                    ),
                  ],
                  _ => [
                    Text(
                      plan.item.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    if (plan.item.speaker case final speaker?)
                      Text(l10n.libraryWith(speaker)),
                    const SizedBox(height: 32),
                    Slider(
                      max: length.inMilliseconds.toDouble(),
                      value: position.inMilliseconds.toDouble(),
                      onChanged: state.phase == ListeningPhase.loading
                          ? null
                          : (value) => unawaited(
                              context.read<ListeningCubit>().seek(
                                Duration(milliseconds: value.round()),
                              ),
                            ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_clock(position)),
                        Text('-${_clock(length - position)}'),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (state.phase == ListeningPhase.loading)
                      const CircularProgressIndicator()
                    else if (state.phase == ListeningPhase.paused)
                      FilledButton.icon(
                        icon: const Icon(LucideIcons.play),
                        label: Text(l10n.libraryResume),
                        onPressed: () =>
                            unawaited(context.read<ListeningCubit>().resume()),
                      )
                    else
                      FilledButton.tonalIcon(
                        icon: const Icon(LucideIcons.pause),
                        label: Text(l10n.libraryPause),
                        onPressed: () =>
                            unawaited(context.read<ListeningCubit>().pause()),
                      ),
                  ],
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _clock(Duration duration) {
    final seconds = duration.inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}
