import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/pick_up.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/start_studying.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Home's Pick up learning (decided 2026-11-02, after Vaia's): the
/// studysets studied, the one studied last first, so that one studied long
/// ago sinks; [shown] of them, the others behind Show more. Each with its
/// name opening it, how much of it is learnt, when it was last studied,
/// and today's task, which starts studying it. The progress is the
/// library's, worked out once for every screen
/// (`StudysetProgressRepository`). With nothing studied it takes no room,
/// but while the dashboard is arranged ([placeholder]).
class const PickUpCard({
  required final List<PickUp> pickUp,
  required final DateTime now,
  final bool placeholder = false,
  super.key,
}) extends StatefulWidget {
  /// How many show before Show more.
  static const shown = 3;

  @override
  State<PickUpCard> createState() => _PickUpCardState();
}

class _PickUpCardState() extends State<PickUpCard> {
  late final _progress = PersonDependencies.of(
    context,
  ).studysetProgress.watch();
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (widget.pickUp.isEmpty) {
      return widget.placeholder
          ? Card(
              child: ListTile(
                leading: const Icon(LucideIcons.bookOpenCheck),
                title: Text(l10n.homeWidgetPickUp),
                subtitle: Text(l10n.homePickUpPlaceholder),
              ),
            )
          : const SizedBox.shrink();
    }
    final listed = _all
        ? widget.pickUp
        : widget.pickUp.take(PickUpCard.shown).toList();
    final more = widget.pickUp.length - PickUpCard.shown;
    return StreamBuilder<Map<String, StudyProgress>>(
      stream: _progress,
      builder: (context, snapshot) => Padding(
        // The gap below, kept here as the reading deadlines keep theirs.
        padding: const EdgeInsets.only(bottom: 16),
        // One card, a row each studyset (the developer's list of 17 Dec
        // 2026).
        child: HomeCard(
          title: l10n.homeWidgetPickUp,
          padding: EdgeInsets.fromLTRB(16, 16, 16, more > 0 ? 4 : 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, each) in listed.indexed) ...[
                if (index > 0) const Divider(height: 24),
                _Studyset(
                  pickUp: each,
                  progress: snapshot.data?[each.studyset.id],
                  now: widget.now,
                ),
              ],
              if (more > 0)
                Align(
                  child: TextButton(
                    onPressed: () => setState(() => _all = !_all),
                    child: Text(
                      _all ? l10n.homePickUpFewer : l10n.homePickUpMore(more),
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

/// One studyset to pick up, a row of the card: its name opening it, its learnt share as a
/// bar, when it was last studied, and today's task.
class const _Studyset({
  required final PickUp pickUp,
  required final StudyProgress? progress,
  required final DateTime now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final studyset = pickUp.studyset;
    final color =
        PaletteColor.byName(studyset.content.colorName)?.background ??
        colors.primary;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final today = localDay(now);
    final lastDay = localDay(pickUp.lastStudied.toLocal());
    // Rounded: a day with a clock change is 23 or 25 hours long.
    final daysAgo = (today.difference(lastDay).inHours / 24).round();
    final learned = progress?.mastery ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          // In the Library tab, as a favourite opens from Home.
          onTap: () => context.go(RoutePaths.studyset(studyset.id)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Flexible(
                  child: CutText(
                    studyset.content.title,
                    maxLines: 1,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(LucideIcons.chevronRight, size: 18),
              ],
            ),
          ),
        ),
        LinearProgressIndicator(
          value: learned,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
          color: color,
          backgroundColor: color.withValues(alpha: 0.2),
          stopIndicatorRadius: 0,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.homePickUpStudied(daysAgo < 0 ? 0 : daysAgo),
                style: muted,
              ),
            ),
            Text(
              l10n.homePickUpLearned((learned * 100).round()),
              style: muted,
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Task(studysetId: studyset.id, progress: progress),
      ],
    );
  }
}

/// Today's task in a studyset: its reviews and new cards, which starts
/// studying it, outlined while reviews wait; or that nothing is due.
class const _Task({
  required final String studysetId,
  required final StudyProgress? progress,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = this.progress;
    if (progress == null) {
      return const SizedBox(height: 48);
    }
    final reviews = progress.reviewsDue;
    final fresh = progress.due - reviews;
    // Done for today, with a way to go on past the day's limits, which the
    // session offers (the developer's list of 17 Dec 2026).
    if (reviews == 0 && fresh == 0) {
      return Row(
        children: [
          Icon(LucideIcons.circleCheck, size: 18, color: theme.extras.success),
          const SizedBox(width: 8),
          Flexible(
            child: CutText(
              l10n.homePickUpDone,
              maxLines: 1,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          if (progress.cards > 0) ...[
            Text(
              ' · ',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(0, 40),
              ),
              onPressed: () => unawaited(_study(context)),
              child: Text(l10n.homePickUpKeepGoing),
            ),
          ],
        ],
      );
    }
    final (icon, text) = switch ((reviews, fresh)) {
      (> 0, > 0) => (
        LucideIcons.glasses,
        l10n.homePickUpReviewAndLearn(reviews, fresh),
      ),
      (> 0, _) => (LucideIcons.glasses, l10n.homePickUpReview(reviews)),
      _ => (LucideIcons.play, l10n.homePickUpLearn(fresh)),
    };
    return Material(
      color: colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        // Reviews waiting stand out, as their cards slip while they wait.
        side: reviews > 0
            ? BorderSide(color: colors.primary, width: 1.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => unawaited(_study(context)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
              const Icon(LucideIcons.chevronRight, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _study(BuildContext context) async {
    final progress = PersonDependencies.of(context).studysetProgress;
    await startStudying(context, studysetId);
    // The session's reviews changed what is due.
    progress.refresh();
  }
}
