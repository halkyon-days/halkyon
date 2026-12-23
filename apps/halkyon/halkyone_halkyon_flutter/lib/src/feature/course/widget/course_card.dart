import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart' show SpaceRole;
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_share.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A course among the library's studysets, its card as theirs (ADR 0079,
/// A5 and A6, the developer's of 18 and 19 Dec 2026): on top a bar in its
/// colour; its title with the secondary title as a kicker and how many of
/// its steps are done; then how far it is, a bar in its colour in place of a
/// divider; at the bottom whose it is, Share and its options
/// ([courseOptions]). A tap opens it; a long press or a right click opens its
/// options over the dimmed screen, the card lifted. Archived it is dimmed,
/// as a studyset is. It is no favourite, so it has no heart.
///
/// Share opens its space's members; what a Viewer's options leave out is
/// [courseOptions]'.
class const CourseCard({required final Course course, super.key})
    extends StatefulWidget {
  @override
  State<CourseCard> createState() => _CourseCardState();
}

class _CourseCardState() extends State<CourseCard> {
  Course get _course => widget.course;

  Future<void> _openMenu() async {
    unawaited(HapticFeedback.selectionClick());
    final chosen = await showLiftedMenu<CourseOption>(
      context: context,
      lifted: (lifted) => widget,
      entries: [
        for (final entry in courseOptions(
          AppLocalizations.of(context),
          _course,
        ))
          (
            value: entry.option,
            icon: entry.icon,
            label: entry.label,
            destroys: entry.destroys,
          ),
      ],
    );
    if (chosen != null && mounted) {
      await doCourseOption(context, chosen, _course);
    }
  }

  /// Whose it is: the person's, else its owner's by the name the device
  /// keeps of its members, else someone else's.
  String _by(AppLocalizations l10n) {
    if (_course.owned) {
      return l10n.studysetByYou;
    }
    final owner = PersonDependencies.of(context).spaceFaces
        .of(_course.space)
        .where((face) => face.role == SpaceRole.owner)
        .firstOrNull;
    if (owner != null && owner.name.isNotEmpty) {
      return l10n.studysetByAuthor(owner.name);
    }
    if (owner?.handle case final handle?) {
      return l10n.studysetByAuthor('@$handle');
    }
    return l10n.courseByOthers;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final course = _course;
    final total = course.steps.length;
    final archived = course.isArchived;
    final color = archived
        ? theme.colorScheme.outlineVariant
        : PaletteColor.byName(course.content.colorName)?.background ??
              theme.colorScheme.outline;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: ticked(
          () => unawaited(
            GoRouter.of(context).push<void>(RoutePaths.course(course.id)),
          ),
        ),
        onLongPress: _openMenu,
        onSecondaryTap: _openMenu,
        // Dimming doesn't stop taps: the options take it out again.
        child: Opacity(
          opacity: archived ? 0.6 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TitleWithKicker(
                        title: course.content.title,
                        kicker: course.content.secondaryTitle,
                        titleStyle: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        // level with the studysets' cards beside it
                        reserveKickerSpace: true,
                      ),
                      const Spacer(),
                      const SizedBox(height: 12),
                      Text(
                        l10n.courseStepsDone(course.doneCount, total),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // how far it is, where a studyset's card has its divider
              LinearProgressIndicator(
                value: total == 0 ? 0 : course.doneCount / total,
                minHeight: 4,
                color: color,
                backgroundColor: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.zero,
                stopIndicatorColor: Colors.transparent,
                trackGap: 0,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _By(_by(l10n)),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        course.shared ? LucideIcons.users : LucideIcons.lock,
                      ),
                      tooltip: l10n.courseShare,
                      onPressed: ticked(
                        () => unawaited(shareCourse(context, _course)),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.ellipsis),
                      tooltip: l10n.courseOptions,
                      onPressed: _openMenu,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whose the course is, where a text button would sit: it only says.
class const _By(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.user, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: CutText(
              text,
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
