import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_colors.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_counts_line.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/share_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A studyset in the library. On top a bar in its colour; below, its title
/// with the secondary title as a kicker, the subject it is filed under
/// (ADR 0041, D8), and what it holds; beside the title
/// the action it invites, inside a ring its mature cards fill, with how many
/// cards are due; at the bottom who made it, its star, whether it is
/// public and its options.
///
/// Tapping the card opens the studyset. The action is a review when reviews
/// are due, studying when only new cards are, practising when no card but
/// practice is left today (ADR 0082, D6), and otherwise adding content,
/// which opens the studyset too: the card only invites a session that has
/// something to study. A long press or a right click opens its options
/// over the dimmed screen, the card lifted (`showLiftedMenu`; the
/// developer's list of 17 Dec 2026: a long press made it a favourite
/// unasked); the heart, which a hovering pointer reveals and which stays in
/// view while it is a favourite, makes it one or no longer one.
/// An archived studyset rests: dimmed, in a neutral colour, paused instead
/// of inviting anything.
///
/// Who made it is the person ("By you") or, in a copy of a published
/// studyset, its author by the handle its location names. Whether it is
/// public is a lock or a globe, which opens the Publish sheet. One someone
/// shared with the person says New until they open it (Halkyon's ADR 0044,
/// D40).
class const StudysetCard({
  /// The studyset.
  required final Studyset studyset,

  /// Its cards' progress; null while it is being worked out.
  required final StudyProgress? progress,

  /// Whether it is out on Explore: published, not withdrawn.
  required final bool published,

  /// Opens the Publish sheet.
  required final VoidCallback onShare,

  /// Opens the studyset.
  required final VoidCallback onOpen,

  /// Starts what it invites: a study session on it, or its practice.
  required final VoidCallback onStudy,

  /// Stars it, or takes its star away.
  required final VoidCallback onToggleStar,

  /// Does one of its options, as every menu of a studyset has them.
  required final ValueChanged<StudysetOption> onOption,
  super.key,
}) extends StatefulWidget {
  @override
  State<StudysetCard> createState() => _StudysetCardState();
}

class _StudysetCardState() extends State<StudysetCard> {
  var _hovering = false;

  Future<void> _openMenu() async {
    unawaited(HapticFeedback.selectionClick());
    final l10n = AppLocalizations.of(context);
    final chosen = await showLiftedMenu<StudysetOption>(
      context: context,
      lifted: (lifted) => widget,
      entries: [
        for (final entry in studysetOptions(l10n, widget.studyset))
          (
            value: entry.option,
            icon: entry.icon,
            label: entry.label,
            destroys: entry.destroys,
          ),
      ],
    );
    if (chosen != null) {
      widget.onOption(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studyset = widget.studyset;
    final archived = studyset.isArchived;
    final color = archived
        ? theme.colorScheme.outlineVariant
        : PaletteColor.byName(studyset.content.colorName)?.background ??
              theme.colorScheme.outline;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: InkWell(
          // A locked studyset (ADR 0019) has nothing to open: it says why.
          onTap: ticked(
            studyset.isLocked
                ? () => showLockedStudyset(
                    context,
                    keysOnDevice: studyset.keysOnDevice,
                  )
                : widget.onOpen,
          ),
          onLongPress: _openMenu,
          onSecondaryTap: _openMenu,
          // Dimming doesn't stop taps: the options still take it out of the
          // archive.
          child: Opacity(
            opacity: archived ? 0.6 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 4, color: color),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TitleWithKicker(
                          title: studyset.isLocked
                              ? AppLocalizations.of(context).studysetLockedTitle
                              : studyset.content.title,
                          kicker: studyset.content.secondaryTitle,
                          titleStyle: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          // Cards with and without a kicker sit side by side
                          // in the grid; this keeps their titles and actions
                          // level.
                          reserveKickerSpace: true,
                          trailing: archived
                              ? const _Paused()
                              : _Action(
                                  progress: widget.progress,
                                  color: color,
                                  onStudy: widget.onStudy,
                                  onAdd: widget.onOpen,
                                ),
                        ),
                        // The subject and the counts sit together on the
                        // bar, 12 below the title; a taller card beside it
                        // in its row (SliverCardRows) leaves its room above them
                        // (the developer's, 18 Nov 2026: 25 above them in
                        // a grid of cards all 212 high was too much, and
                        // the room between them, 17 Nov, no better).
                        const Spacer(),
                        const SizedBox(height: 12),
                        if (Subject.byId(studyset.content.subject)
                            case final subject?) ...[
                          _SubjectLine(
                            subject: subject,
                            language: studyset.content.frontLanguage,
                          ),
                          const SizedBox(height: 8),
                        ],
                        _Holds(progress: widget.progress),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, thickness: 1),
                _BottomBar(
                  isNew: context.select<NewSharesCubit?, bool>(
                    (shares) => shares?.isNew(studyset.sharedIn) ?? false,
                  ),
                  by: _by(AppLocalizations.of(context), studyset),
                  published: widget.published,
                  onShare: widget.onShare,
                  starred: studyset.isStarred,
                  starVisible: studyset.isStarred || _hovering,
                  onToggleStar: widget.onToggleStar,
                  studyset: studyset,
                  onOption: widget.onOption,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Who made [studyset]: the person, or the author of the published
/// studyset it is a copy of.
String _by(AppLocalizations l10n, Studyset studyset) {
  final content = studyset.content;
  if (content.published == null) {
    return l10n.studysetByYou;
  }
  final handle = content.publishedAt
      ?.split('/')
      .where((part) => part.startsWith('@'))
      .firstOrNull;
  return handle == null ? l10n.studysetByOthers : l10n.studysetByAuthor(handle);
}

/// The subject a studyset is filed under, with its icon; a language course
/// names its language beside (ADR 0041, D3).
class const _SubjectLine({
  required final Subject subject,
  required final String? language,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final name = subject.nameIn(l10n);
    return Row(
      children: [
        Icon(subject.icon, size: 14, color: style?.color),
        const SizedBox(width: 6),
        Expanded(
          child: CutText(
            switch (language) {
              final tag? when subject == Subject.languages =>
                '$name · ${contentLanguageName(l10n, tag)}',
              _ => name,
            },
            style: style,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}

/// What the studyset holds; a muted bar of the same height while that is
/// still being worked out, which "No content yet" would misstate.
class const _Holds({required final StudyProgress? progress})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final progress = this.progress;
    if (progress == null) {
      final fontSize = theme.textTheme.bodySmall?.fontSize ?? 12;
      return SizedBox(
        height: fontSize * 1.4,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 132,
            height: fontSize,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurfaceVariant.withValues(
                alpha: 0.18,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      );
    }
    return ContentCountsLine(
      counts: [
        (count: progress.paths, label: l10n.studysetCountPaths),
        (count: progress.cards, label: l10n.studysetCountFlashcards),
        (count: progress.notes, label: l10n.studysetCountNotes),
        (count: progress.files, label: l10n.studysetCountFiles),
      ],
      placeholder: l10n.studysetNoContent,
    );
  }
}

/// The action a studyset invites, inside the ring of its mastery, with a
/// badge counting the cards due, or the practice left once none is.
class const _Action({
  required final StudyProgress? progress,
  required final Color color,
  required final VoidCallback onStudy,
  required final VoidCallback onAdd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final progress = this.progress;
    final due = progress?.invited ?? 0;
    final (icon, tooltip, onPressed) = switch (progress) {
      StudyProgress(reviewsDue: > 0) => (
        LucideIcons.glasses,
        l10n.studysetActionReview,
        onStudy,
      ),
      StudyProgress(due: > 0) => (
        LucideIcons.play,
        l10n.studysetActionStudy,
        onStudy,
      ),
      StudyProgress(practice: > 0) => (
        LucideIcons.terminal,
        l10n.practiceStartShort,
        onStudy,
      ),
      _ => (LucideIcons.plus, l10n.studysetActionAdd, onAdd),
    };
    final ring = SizedBox.square(
      dimension: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 44,
            // Sweeps up from empty when the card appears, and on to the new
            // share when it changes.
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress?.mastery ?? 0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                valueColor: AlwaysStoppedAnimation(color),
                backgroundColor: color.withValues(alpha: 0.2),
                strokeWidth: 3,
              ),
            ),
          ),
          IconButton(icon: Icon(icon), tooltip: tooltip, onPressed: onPressed),
        ],
      ),
    );
    if (due == 0) {
      return ring;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ring,
        // Pinned at its right edge, so a longer count grows over the ring
        // rather than past the card's edge; and at most "99+".
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            height: 16,
            constraints: const BoxConstraints(minWidth: 16),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: theme.colorScheme.error,
              shape: const StadiumBorder(),
            ),
            child: Text(
              due > 99 ? '99+' : '$due',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onError,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// In place of the action while the studyset rests in the archive.
class const _Paused() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: Tooltip(
      message: AppLocalizations.of(context).studysetArchived,
      child: Icon(
        LucideIcons.circlePause,
        size: 28,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Who made it, the star, whether it is public, and the options.
class const _BottomBar({
  required final bool isNew,
  required final String by,
  required final bool published,
  required final VoidCallback onShare,
  required final bool starred,
  required final bool starVisible,
  required final VoidCallback onToggleStar,
  required final Studyset studyset,
  required final ValueChanged<StudysetOption> onOption,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isNew)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Badge(
                        label: Text(l10n.studysetNew),
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        textColor: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  Flexible(child: _By(by)),
                ],
              ),
            ),
          ),
          // Its place is kept while hidden, so revealing it doesn't move the
          // options.
          IgnorePointer(
            ignoring: !starVisible,
            child: AnimatedOpacity(
              opacity: starVisible ? 1 : 0,
              duration: const Duration(milliseconds: 120),
              child: IconButton(
                // A heart (the developer's, 16 Nov 2026, as Myrmex's
                // favourites); Lucide has no filled one, and its fill is
                // what says it is on.
                icon: Icon(
                  starred ? Icons.favorite : Icons.favorite_border,
                ),
                color: starred
                    ? Theme.of(context).halkyonColors.favourite
                    : null,
                tooltip: starred
                    ? l10n.studysetUnfavorite
                    : l10n.studysetFavorite,
                onPressed: ticked(onToggleStar),
              ),
            ),
          ),
          IconButton(
            icon: Icon(visibilityIcon(studyset, published: published)),
            tooltip: visibilityLabel(l10n, studyset, published: published),
            onPressed: ticked(onShare),
          ),
          StudysetOptionsButton(
            studyset: studyset,
            icon: const Icon(LucideIcons.ellipsis),
            onSelected: onOption,
          ),
        ],
      ),
    );
  }
}

/// Who made the studyset, where a text button would sit: it only says.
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

/// Says why a locked studyset can't be opened (ADR 0019): its key isn't
/// on this device, which signing in with the password brings
/// ([keysOnDevice] false, the reading of 22 Oct); or its key doesn't open,
/// lost in an account reset, and it can only be deleted, from its options.
Future<void> showLockedStudyset(
  BuildContext context, {
  required bool keysOnDevice,
}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(LucideIcons.lockKeyhole),
      title: Text(l10n.studysetLockedTitle),
      content: Text(
        keysOnDevice ? l10n.studysetLockedBody : l10n.studysetLockedNoKeysBody,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}
