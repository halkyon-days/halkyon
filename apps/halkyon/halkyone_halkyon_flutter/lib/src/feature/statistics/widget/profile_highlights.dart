import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/study_time.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/bloc/home_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/streak.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/bloc/statistics_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/model/my_progress.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The Profile's two cards under who the person is (the developer's, 27
/// Nov 2026, as Vaia's): the streak, as Home counts it, and this week's
/// study time, a point a day, against the week before, with a way to My
/// progress (the Profile's next tab, [progressTab]). Side by side but on
/// the narrowest screens.
class const ProfileHighlights({final int progressTab = 1, super.key})
    extends StatelessWidget {
  /// From how wide the two cards stand side by side.
  static const sideBySideWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => HomeBloc(
            person.studysets,
            person.cards,
            person.reviews,
            person.settings,
            person.pathProgress,
          )..add(const HomeEventStarted()),
        ),
        BlocProvider(
          create: (context) =>
              StatisticsCubit(person.reviews, person.cards, person.studysets),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          const streak = _StreakCard();
          final time = _StudyTimeCard(progressTab: progressTab);
          if (constraints.maxWidth < sideBySideWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [streak, const SizedBox(height: 12), time],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Expanded(flex: 2, child: streak),
                const SizedBox(width: 12),
                Expanded(flex: 3, child: time),
              ],
            ),
          );
        },
      ),
    );
  }
}

class const _StreakCard() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final streak = switch (context.watch<HomeBloc>().state) {
      HomeStateLoaded(:final streak) => streak,
      _ => 0,
    };
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.flame,
            size: 28,
            color: streak > 0
                ? streakFlameColor
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            '$streak',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            l10n.streakDays(streak),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class const _StudyTimeCard({required final int progressTab})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final progress = context.watch<StatisticsCubit>().state.progress;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final change = progress?.change;
    final difference = switch (progress) {
      final progress? => progress.total - progress.previousTotal,
      null => Duration.zero,
    };
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.statisticsStudyTime,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (change != null)
                Text(
                  '${change >= 0 ? '+' : ''}'
                  '${NumberFormat.percentPattern(locale).format(change)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: change >= 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            studyTimeText(l10n, progress?.total ?? Duration.zero),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(l10n.profileStudyTimeThisWeek, style: muted),
          const SizedBox(height: 8),
          if (progress != null)
            SizedBox(
              height: 32,
              width: double.infinity,
              child: CustomPaint(
                painter: _Sparkline(
                  values: [for (final bar in progress.bars) bar.total],
                  // Days still to come aren't drawn as nothing studied.
                  shown: _daysSoFar(progress),
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (progress != null && progress.previousTotal > Duration.zero)
            Text(
              difference >= Duration.zero
                  ? l10n.profileStudyTimeMore(studyTimeText(l10n, difference))
                  : l10n.profileStudyTimeLess(studyTimeText(l10n, -difference)),
              style: muted,
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () =>
                  DefaultTabController.maybeOf(context)?.animateTo(progressTab),
              child: Text(l10n.profileSeeTrends),
            ),
          ),
        ],
      ),
    );
  }

  int _daysSoFar(MyProgress progress) {
    final now = clock.now();
    return progress.bars.where((bar) => !bar.start.isAfter(now)).length;
  }
}

/// A line through [values], the first [shown] of them, no axes.
class const _Sparkline({
  required final List<Duration> values,
  required final int shown,
  required final Color color,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || shown == 0) {
      return;
    }
    final most = values.fold<int>(
      1,
      (most, each) => math.max(most, each.inSeconds),
    );
    final step = size.width / (values.length - 1);
    Offset at(int index) => Offset(
      step * index,
      size.height - 2 - (size.height - 4) * values[index].inSeconds / most,
    );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var index = 1; index < shown; index++) {
      path.lineTo(at(index).dx, at(index).dy);
    }
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawCircle(at(shown - 1), 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Sparkline old) =>
      !identical(old.values, values) ||
      old.shown != shown ||
      old.color != color;
}
