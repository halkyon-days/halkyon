import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/reading_deadlines_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/deadline_status.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/reading_deadlines.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Home's reading deadlines: those running, the fewest days left first, each
/// with the page to reach today; then those to come. A tap opens the
/// timeline. Without any it shows nothing, and leaves no gap: it keeps the
/// one below it itself. While Home is arranged ([placeholder]) it shows its
/// name and when it appears instead, so that it can be moved and hidden
/// whether there are deadlines or not.
class const ReadingDeadlinesCard({final bool placeholder = false, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final person = PersonDependencies.of(context);
      return ReadingDeadlinesBloc(person.pdfSources, person.studysets)
        ..add(const ReadingDeadlinesEventStarted());
    },
    child: BlocBuilder<ReadingDeadlinesBloc, ReadingDeadlinesState>(
      builder: (context, state) {
        final l10n = AppLocalizations.of(context);
        final theme = Theme.of(context);
        final deadlines = state.deadlines;
        if (placeholder) {
          return Card(
            child: ListTile(
              leading: const Icon(LucideIcons.calendarClock),
              title: Text(l10n.homeWidgetDeadlines),
              subtitle: Text(l10n.deadlinesPlaceholder),
            ),
          );
        }
        if (deadlines.isEmpty) {
          return const SizedBox.shrink();
        }
        TextStyle? heading() => theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 1.2,
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: HomeCard(
            title: l10n.deadlinesTitle,
            icon: LucideIcons.calendarClock,
            trailing: Tooltip(
              message: l10n.deadlinesOpenTimeline,
              child: const Icon(LucideIcons.chevronRight),
            ),
            onTap: () => context.push(RoutePaths.readingTimeline),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (deadlines.current.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.deadlinesCurrent.toUpperCase(),
                    style: heading(),
                  ),
                  for (final deadline in deadlines.current)
                    _Current(deadline: deadline),
                ],
                if (deadlines.upcoming.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.deadlinesUpcoming.toUpperCase(),
                    style: heading(),
                  ),
                  for (final (:pdf, :status) in deadlines.upcoming)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: CutText(
                              pdf.content.title,
                              maxLines: 1,
                            ),
                          ),
                          Text(
                            l10n.deadlineStartsIn(status.daysUntilStart),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

class const _Current({required final PdfDeadline deadline})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (:pdf, :status) = deadline;
    final target = pdf.content.deadline!.targetPage;
    final shares = pdf.content.kind == FileKind.markdown;
    final late = switch (status.state) {
      DeadlineState.overdue || DeadlineState.dueToday => true,
      _ => false,
    };
    final when = switch (status.state) {
      DeadlineState.overdue => l10n.deadlinePassedShort,
      DeadlineState.dueToday => l10n.deadlineDueTodayShort,
      _ => l10n.deadlineDaysLeft(status.daysLeft),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CutText(
            pdf.content.title,
            maxLines: 1,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            shares
                ? l10n.markdownDeadlinesProgress(
                    markdownShareOf(target - status.pagesLeft),
                    markdownShareOf(target),
                    when,
                  )
                : l10n.deadlinesProgress(
                    target - status.pagesLeft,
                    target,
                    when,
                  ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: late
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Chip(
            visualDensity: VisualDensity.compact,
            avatar: const Icon(LucideIcons.bookOpen, size: 16),
            label: Text(
              shares
                  ? l10n.markdownToShareToday(
                      markdownShareOf(status.pageToReachToday),
                    )
                  : l10n.deadlineToPageToday(status.pageToReachToday),
            ),
          ),
        ],
      ),
    );
  }
}
