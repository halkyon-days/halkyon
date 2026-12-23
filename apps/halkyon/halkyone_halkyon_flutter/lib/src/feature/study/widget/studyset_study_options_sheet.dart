import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/daily_limit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What the study options sheet ended with: the options to keep, or null to
/// go back to the defaults.
typedef StudyOptionsChoice = ({StudysetStudyOptions? options});

/// Shows a studyset's study options to change them: its [current] ones, or
/// the defaults (starting [defaultNewPerDay] new cards a day, as the person's
/// study settings say) when it has none, with its new practice scenarios a
/// day where it or a topic in it has [practice] (ADR 0082, D6). Completes
/// with what the person saved or reset, or with null when they close the
/// sheet.
Future<StudyOptionsChoice?> showStudysetStudyOptionsSheet(
  BuildContext context, {
  required StudysetStudyOptions? current,
  required int defaultNewPerDay,
  bool practice = false,
}) => showAdaptiveSheet<StudyOptionsChoice>(
  context,
  builder: (context) => _StudyOptionsSheet(
    current: current,
    defaults: StudysetStudyOptions(newPerDay: defaultNewPerDay),
    practice: practice,
  ),
);

/// How far the daily limit of new cards moves at a step.
const _newStep = 5;

/// How far the daily limit of reviews moves at a step.
const _reviewsStep = 25;

/// The daily limit of reviews the first time it is switched on, as Anki
/// starts it.
const _initialReviews = 200;

class const _StudyOptionsSheet({
  required final StudysetStudyOptions? current,
  required final StudysetStudyOptions defaults,
  required final bool practice,
}) extends StatefulWidget {
  @override
  State<_StudyOptionsSheet> createState() => _StudyOptionsSheetState();
}

class _StudyOptionsSheetState() extends State<_StudyOptionsSheet> {
  late var _options = widget.current ?? widget.defaults;

  void _change(StudysetStudyOptions options) =>
      setState(() => _options = options);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleSmall;
    final StudysetStudyOptions(
      :newPerDay,
      :reviewsPerDay,
      :order,
      :newScenariosPerDay,
    ) = _options;
    return SheetScaffold(
      title: l10n.studyOptionsTitle,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 48,
            child: FilledButton(
              // Saved as they came, the defaults stay the defaults: the
              // studyset keeps following the person's study settings.
              onPressed: () => Navigator.of(context).pop((
                options: widget.current == null && _options == widget.defaults
                    ? null
                    : _options,
              )),
              child: Text(l10n.commonSave),
            ),
          ),
          if (widget.current != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop((options: null)),
              child: Text(l10n.studyOptionsReset),
            ),
          ],
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            l10n.studyOptionsDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          DailyLimit(
            title: l10n.studyLimitNewPerDay,
            value: newPerDay,
            unlimited: StudysetStudyOptions.unlimited,
            step: _newStep,
            max: StudysetStudyOptions.maxNewPerDay,
            initial: widget.defaults.newPerDay,
            onChanged: (value) => _change(_options.copyWith(newPerDay: value)),
          ),
          const SizedBox(height: 12),
          DailyLimit(
            title: l10n.studyLimitReviewsPerDay,
            value: reviewsPerDay,
            unlimited: StudysetStudyOptions.unlimited,
            step: _reviewsStep,
            max: StudysetStudyOptions.maxReviewsPerDay,
            initial: _initialReviews,
            onChanged: (value) =>
                _change(_options.copyWith(reviewsPerDay: value)),
          ),
          if (widget.practice) ...[
            const SizedBox(height: 12),
            DailyLimit(
              title: l10n.studyLimitNewScenariosPerDay,
              value: newScenariosPerDay,
              unlimited: StudysetStudyOptions.unlimited,
              step: 1,
              max: StudysetStudyOptions.maxNewScenariosPerDay,
              initial: StudysetStudyOptions.defaultNewScenariosPerDay,
              onChanged: (value) =>
                  _change(_options.copyWith(newScenariosPerDay: value)),
            ),
          ],
          const SizedBox(height: 20),
          Text(l10n.studyOptionsOrder, style: heading),
          const SizedBox(height: 8),
          SegmentedButton<NewCardOrder>(
            segments: [
              for (final each in NewCardOrder.values)
                ButtonSegment(
                  value: each,
                  label: Text(switch (each) {
                    NewCardOrder.reviewsFirst => l10n.studyOptionsReviewsFirst,
                    NewCardOrder.mixed => l10n.studyOptionsMixed,
                    NewCardOrder.newFirst => l10n.studyOptionsNewFirst,
                  }),
                ),
            ],
            selected: {order},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                _change(_options.copyWith(order: selection.single)),
          ),
        ],
      ),
    );
  }
}
