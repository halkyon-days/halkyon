import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/reading_deadlines_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/deadline_status.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/reading_deadlines.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The reading deadlines on a line of days: each a bar from its start (or
/// today) to its last day, filled as far as it is read, coloured by how it
/// stands; today marked. A tap on one opens its PDF.
class const ReadingTimelineScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final person = PersonDependencies.of(context);
      return ReadingDeadlinesBloc(person.pdfSources, person.studysets)
        ..add(const ReadingDeadlinesEventStarted());
    },
    child: Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).timelineTitle)),
      body: BlocBuilder<ReadingDeadlinesBloc, ReadingDeadlinesState>(
        builder: (context, state) {
          final l10n = AppLocalizations.of(context);
          final theme = Theme.of(context);
          if (!state.loaded) {
            return const Center(child: AppLoadingIndicator());
          }
          final all = [...state.deadlines.current, ...state.deadlines.upcoming];
          if (all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.timelineEmpty,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(l10n.timelineEmptyHint, textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          return _Timeline(deadlines: all);
        },
      ),
    ),
  );
}

class const _Timeline({required final List<PdfDeadline> deadlines})
    extends StatelessWidget {
  static const _labelWidth = 150.0;
  static const _rowHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final today = calendarDayOf(clock.now());
    DateTime date(CalendarDay day) => DateTime(day.year, day.month, day.day);
    final first = date(today);
    var last = first.add(const Duration(days: 7));
    for (final (:pdf, status: _) in deadlines) {
      final due = date(pdf.content.deadline!.due);
      if (due.isAfter(last)) {
        last = due;
      }
    }
    final days = math.max(1, last.difference(first).inDays + 1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - _labelWidth - 32;
        double x(DateTime day) =>
            (day.difference(first).inDays / days).clamp(0.0, 1.0) * width;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // The days, seven of them marked.
            SizedBox(
              height: 32,
              child: Stack(
                children: [
                  for (var i = 0; i <= 6; i++)
                    Positioned(
                      left: _labelWidth + width * i / 6,
                      child: Text(
                        localizations.formatShortMonthDay(
                          first.add(Duration(days: (days * i / 6).round())),
                        ),
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                ],
              ),
            ),
            for (final deadline in deadlines)
              _Row(
                deadline: deadline,
                labelWidth: _labelWidth,
                height: _rowHeight,
                start: x(
                  date(pdf(deadline).content.deadline!.start ?? today),
                ),
                end: x(date(pdf(deadline).content.deadline!.due)) + 8,
                todayX: x(first),
                todayLabel: l10n.timelineToday,
              ),
          ],
        );
      },
    );
  }

  PdfSource pdf(PdfDeadline deadline) => deadline.pdf;
}

class const _Row({
  required final PdfDeadline deadline,
  required final double labelWidth,
  required final double height,
  required final double start,
  required final double end,
  required final double todayX,
  required final String todayLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (:pdf, :status) = deadline;
    final target = pdf.content.deadline!.targetPage;
    final (color, icon) = switch (status.state) {
      DeadlineState.overdue => (colors.error, LucideIcons.circleAlert),
      DeadlineState.dueToday => (
        theme.extras.warning,
        LucideIcons.calendarClock,
      ),
      DeadlineState.upcoming => (colors.outline, LucideIcons.calendar),
      DeadlineState.onTrack ||
      DeadlineState.met => (colors.primary, LucideIcons.bookOpen),
    };
    final barWidth = math.max<double>(8, end - start);
    return InkWell(
      onTap: () => context.push(RoutePaths.pdf(pdf.id)),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            SizedBox(
              width: labelWidth,
              child: Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CutText(
                      pdf.content.title,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: todayX,
                    top: 0,
                    bottom: 0,
                    child: Tooltip(
                      message: todayLabel,
                      child: SizedBox(
                        width: 2,
                        child: ColoredBox(color: colors.outlineVariant),
                      ),
                    ),
                  ),
                  Positioned(
                    left: start,
                    width: barWidth,
                    height: 22,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(
                              color: color.withValues(alpha: 0.18),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: status.fraction,
                            heightFactor: 1,
                            child: ColoredBox(
                              color: color.withValues(alpha: 0.55),
                            ),
                          ),
                          Center(
                            child: Text(
                              l10n.timelinePages(
                                target - status.pagesLeft,
                                target,
                              ),
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
