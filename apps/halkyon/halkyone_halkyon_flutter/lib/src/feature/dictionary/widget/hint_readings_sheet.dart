import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/bloc/hint_readings_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/hint_readings_adder.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Add readings to hints (the developer's, 17 Nov 2026): a sheet saying
/// what it does to [studyset]'s hints and its topics', or only to the cards
/// [only] names (the card browser's, those it shows: the developer's, 27
/// Nov 2026), then how far it has come, then what it came to. Busy while
/// it runs, so it isn't cut off. [offered]: the studyset opening offers it,
/// once, saying why first, with Not now beside.
Future<void> showHintReadingsSheet(
  BuildContext context,
  Studyset studyset, {
  Set<String>? only,
  bool offered = false,
}) => showAdaptiveSheet<void>(
  context,
  swipeable: false,
  builder: (context) => BlocProvider(
    create: (context) => HintReadingsCubit(
      HintReadingsAdder(
        Dependencies.of(context).dictionaries,
        PersonDependencies.of(context).cards,
        PersonDependencies.of(context).studysets,
      ),
      studyset.id,
      only: only,
    ),
    child: _HintReadings(only: only?.length, offered: offered),
  ),
);

class const _HintReadings({
  required final int? only,
  required final bool offered,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocBuilder<HintReadingsCubit, HintReadingsState>(
      builder: (context, state) {
        return SheetScaffold(
          title: l10n.hintReadingsTitle,
          busy: state is HintReadingsStateRunning,
          body: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: switch (state) {
              HintReadingsStateReady() => Text(
                [
                  if (offered) l10n.hintReadingsOffer,
                  '${l10n.hintReadingsExplanation} ${switch (only) {
                    final count? => l10n.hintReadingsOnlyShown(count),
                    null => l10n.hintReadingsTopicsToo,
                  }}',
                ].join('\n\n'),
              ),
              HintReadingsStateRunning(:final done, :final total) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(
                    value: total == 0 ? null : done / total,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.hintReadingsProgress(done, total)),
                ],
              ),
              HintReadingsStateDone(:final added) => Text(
                added.tatoeba + added.automatic == 0
                    ? l10n.hintReadingsNothing
                    : [
                        l10n.hintReadingsAdded(
                          added.tatoeba + added.automatic,
                          added.tatoeba,
                          added.automatic,
                        ),
                        if (added.none > 0) l10n.hintReadingsNone(added.none),
                      ].join(' '),
              ),
              HintReadingsStateFailed() => Text(
                l10n.hintReadingsFailed,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            },
          ),
          footer: Align(
            alignment: Alignment.centerRight,
            child: switch (state) {
              HintReadingsStateReady() => Wrap(
                spacing: 8,
                children: [
                  if (offered)
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.hintReadingsLater),
                    ),
                  FilledButton(
                    onPressed: () =>
                        unawaited(context.read<HintReadingsCubit>().run()),
                    child: Text(l10n.hintReadingsStart),
                  ),
                ],
              ),
              HintReadingsStateRunning() => const FilledButton(
                onPressed: null,
                child: ButtonLoadingIndicator(),
              ),
              HintReadingsStateFailed() => FilledButton(
                onPressed: () =>
                    unawaited(context.read<HintReadingsCubit>().run()),
                child: Text(l10n.commonTryAgain),
              ),
              HintReadingsStateDone() => FilledButton.tonal(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.commonClose),
              ),
            },
          ),
        );
      },
    );
  }
}
