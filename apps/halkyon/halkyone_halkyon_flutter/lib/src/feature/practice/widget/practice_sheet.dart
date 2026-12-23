import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Practises [scenario] on the person's own machine, until Halkyon sets up
/// its VM (ADR 0082, D5; the developer's, 19 Dec 2026): its task, its setup
/// and check to run, its hints one at a time; solved, the person rates it
/// OK, Good or Perfect, and seeing the way rates it Bad. A rating made is
/// offered to undo once the sheet has closed.
Future<void> practiseScenario(
  BuildContext context,
  PracticeScenario scenario,
) async {
  final l10n = AppLocalizations.of(context);
  final reviews = PersonDependencies.of(context).reviews;
  final messenger = ScaffoldMessenger.of(context);
  final rated = await _practise(context, scenario);
  if (rated == null) {
    return;
  }
  showUndoSnackBarOn(
    messenger,
    message: l10n.practiceRated(ratingLabel(l10n, rated.rating)),
    onUndo: () => unawaited(
      reviews.undo(
        cardId: scenario.id,
        reviewedAt: rated.at,
        mode: StudyMode.practice,
      ),
    ),
  );
}

/// Goes through today's practice, from [today] (ADR 0082, D6): the first
/// scenario it holds, then, once that is rated, the first it holds anew
/// without those done, until none is left or a sheet closes unrated.
Future<void> practiseToday(
  BuildContext context,
  Future<List<PracticeScenario>> Function({Set<String> done}) today,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final done = <String>{};
  while (true) {
    final left = await today(done: done);
    if (left.isEmpty) {
      if (done.isNotEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.practiceTodayDone)));
      }
      return;
    }
    if (!context.mounted ||
        await _practise(context, left.first, left: left.length) == null) {
      return;
    }
    done.add(left.first.id);
  }
}

/// Opens [scenario]'s sheet: its rating once made, or null where it closed
/// without one. In today's practice, [left] says how many are left with it.
Future<({Rating rating, DateTime at})?> _practise(
  BuildContext context,
  PracticeScenario scenario, {
  int? left,
}) => showAdaptiveSheet<({Rating rating, DateTime at})>(
  context,
  builder: (context) => _PracticeSheet(scenario: scenario, left: left),
);

class const _PracticeSheet({
  required final PracticeScenario scenario,
  final int? left,
}) extends StatefulWidget {
  @override
  State<_PracticeSheet> createState() => _PracticeSheetState();
}

class _PracticeSheetState() extends State<_PracticeSheet> {
  /// When it opened: a review's duration runs from here to its rating.
  final _opened = clock.now();

  var _hintsShown = 0;
  var _solved = false;
  var _saving = false;

  /// When seeing the way rated it Bad; null until then.
  DateTime? _wayShownAt;

  bool get _wayShown => _wayShownAt != null;

  /// Records [rating]: when, once kept; null where it wasn't.
  Future<DateTime?> _record(Rating rating) async {
    final reviews = PersonDependencies.of(context).reviews;
    final at = clock.now();
    setState(() => _saving = true);
    try {
      await reviews.record(
        cardId: widget.scenario.id,
        rating: rating,
        reviewedAt: at,
        duration: at.difference(_opened),
        mode: StudyMode.practice,
      );
      return at;
      // A rating not kept is said, and can be made again.
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).practiceRatingFailed),
          ),
        );
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _rate(Rating rating) async {
    if (await _record(rating) case final at? when mounted) {
      Navigator.of(context).pop((rating: rating, at: at));
    }
  }

  Future<void> _showWay() async {
    if (await _record(Rating.again) case final at? when mounted) {
      setState(() => _wayShownAt = at);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = widget.scenario.content;
    final hints = content.hints;
    return SheetScaffold(
      title: content.title,
      // "Copied", or a rating not kept, show on it
      hasSnackBars: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (widget.left case final left?)
            Text(
              l10n.practiceTodayLeft(left),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          Text(
            l10n.practiceOwnMachine,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          _Section(
            title: l10n.practiceScenarioTask,
            child: HalkyonContentView(content: content.task),
          ),
          if (content.setup.trim().isNotEmpty)
            _Section(
              title: l10n.practiceSetUp,
              child: _Script(content.setup, hint: l10n.practiceSetUpHint),
            ),
          if (content.check.trim().isNotEmpty)
            _Section(
              title: l10n.practiceCheck,
              child: _Script(
                content.check,
                hint: l10n.practiceScenarioCheckHint,
              ),
            ),
          for (final (index, hint) in hints.take(_hintsShown).indexed)
            _Section(
              title: l10n.practiceScenarioHint(index + 1),
              child: HalkyonContentView(content: hint),
            ),
          if (_hintsShown < hints.length && !_wayShown && !_solved)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(LucideIcons.lightbulb),
                label: Text(l10n.practiceHintShow(_hintsShown + 1)),
                onPressed: () => setState(() => _hintsShown++),
              ),
            ),
          if (_wayShown)
            _Section(
              title: l10n.practiceScenarioSolution,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  switch (content.solution) {
                    final way? => HalkyonContentView(content: way),
                    null => Text(l10n.practiceNoWay),
                  },
                  Text(
                    l10n.practiceWayRated,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          if (_solved) ...[
            Text(l10n.practiceHowWasIt, style: theme.textTheme.titleSmall),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                // Bad is for giving up or seeing the way (ADR 0082, D5).
                for (final rating in [Rating.hard, Rating.good, Rating.easy])
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      foregroundColor: ratingColor(context, rating),
                    ),
                    icon: Icon(ratingIcon(rating)),
                    label: Text(ratingLabel(l10n, rating)),
                    onPressed: _saving ? null : () => unawaited(_rate(rating)),
                  ),
              ],
            ),
          ],
        ],
      ),
      action: switch (_wayShownAt) {
        final at? => FilledButton(
          onPressed: () =>
              Navigator.of(context).pop((rating: Rating.again, at: at)),
          child: Text(
            (widget.left ?? 0) > 1 ? l10n.practiceNext : l10n.practiceDone,
          ),
        ),
        null when _solved => null,
        null => Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: _saving ? null : () => unawaited(_showWay()),
              child: Text(l10n.practiceShowWay),
            ),
            FilledButton(
              onPressed: _saving ? null : () => setState(() => _solved = true),
              child: Text(l10n.practiceSolved),
            ),
          ],
        ),
      },
    );
  }
}

/// A part of the sheet under its title.
class const _Section({required final String title, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      child,
    ],
  );
}

/// A script to run, in the code font, with a button copying it.
class const _Script(final String text, {required final String hint})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    text,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontFamily: appMonoFontFamily,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.copy),
                tooltip: l10n.practiceCopy,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.practiceCopied)),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        Text(hint, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
