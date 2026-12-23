import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plans_list.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/record_sheet.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_plans_section.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_taygete_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_taygete_flutter/src/tabs/taygete_shell.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Record (ADR 0030, D60), where the device records (D21): a card for each
/// activity, its Start opening the Record sheet for it, and the interval
/// plans to record by below them (D42); strength's card and its plans
/// between (ADR 0035, D8). While a recording is under way or
/// waits to be saved, the cards wait too: the bar above the tabs leads back
/// to it.
class const RecordTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TabScreen(
    title: AppLocalizations.of(context).shellTabRecord,
    body: const PlansList(header: _Activities()),
  );
}

class const _Activities() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final free = context.select<RecordingBloc, bool>(
      (bloc) => switch (bloc.state.phase) {
        RecordingPhase.idle || RecordingPhase.cutOff => true,
        RecordingPhase.loading ||
        RecordingPhase.recording ||
        RecordingPhase.stopped => false,
      },
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final activity in recordedActivities)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ActivityCard(activity: activity, startable: free),
                ),
              // In the app alone, so beside a recording too (ADR 0035, D8).
              const StrengthCard(),
              const StrengthPlansSection(),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                child: Text(
                  l10n.recordPlansHeading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [activity]'s card on the Record tab: its icon, its name and its Start,
/// which waits while [startable] is false.
class const ActivityCard({
  required final Activity activity,
  required final bool startable,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(activityIcon(activity)),
        title: Text(activityName(l10n, activity)),
        trailing: FilledButton.tonal(
          onPressed: startable
              ? () => unawaited(recordActivity(context, activity))
              : null,
          child: Text(l10n.recordStart),
        ),
      ),
    );
  }
}

/// The Record sheet for [activity]; why it couldn't start, where it
/// couldn't. Started, Taygete's frame opens the recording's screen
/// ([TaygeteShell]), whatever became of this card meanwhile.
Future<void> recordActivity(BuildContext context, Activity activity) async {
  final bloc = context.read<RecordingBloc>();
  final started = startedOrRefused(bloc);
  if (!await showRecordSheet(context, bloc, activity) || !context.mounted) {
    return;
  }
  final state = await started;
  if (!context.mounted) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final refused = switch (state) {
    RecordingState(locationRefused: true) => l10n.recordLocationRefused,
    RecordingState(bluetoothRefused: true) => l10n.recordRowerRefused,
    RecordingState(activityRefused: true) => l10n.recordActivityRefused,
    RecordingState(rowerMissing: true) => l10n.recordNoRower,
    _ => null,
  };
  if (refused != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(refused)),
    );
  }
}
