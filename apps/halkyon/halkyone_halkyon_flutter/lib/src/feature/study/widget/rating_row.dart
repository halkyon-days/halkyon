import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/round_order.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The four ratings, side by side: each a tile in its colour with a face
/// and its name, and below it, in spaced repetition, when the card would
/// come back. The [suggested] one, if any, is outlined.
class const RatingRow({
  /// When the card would be due after each rating; none while cramming.
  required final Map<Rating, DateTime> nextDue,

  /// When the card appeared, from which the waits count.
  required final DateTime shownAt,

  /// Where the card would come again in the round after a rating that has
  /// it due within the day, in place of the wait.
  final Map<Rating, ComesBack> comesBack = const {},

  /// Called with the rating chosen.
  required final ValueChanged<Rating> onRated,

  /// The rating how the card went suggests, such as writing it with no
  /// mistakes Good.
  final Rating? suggested,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rating in Rating.values)
          Expanded(
            child: _RatingTile(
              label: ratingLabel(l10n, rating),
              icon: ratingIcon(rating),
              color: ratingColor(context, rating),
              wait: switch ((comesBack[rating], nextDue[rating])) {
                (ComesBackIn(:final cards), _) => l10n.studyComesBackIn(cards),
                (ComesBackAtEnd(), _) => l10n.studyComesBackAtEnd,
                (ComesBackNow(), _) => l10n.studyComesBackNow,
                (null, final due?) => inWaitLabel(
                  l10n,
                  due.difference(shownAt),
                ),
                (null, null) => null,
              },
              onTap: () => onRated(rating),
              // The keys 1 to 4 rate, in the ratings' order.
              shortcut: '${rating.index + 1}',
              suggested: rating == suggested,
            ),
          ),
      ],
    );
  }
}

/// A rating's tile: a face and the name in white on its colour; under the
/// pointer, as Vaia's, a tint of its colour outlined in it, the face and
/// name in it, and above it the key that rates so ([shortcut]; the
/// developer's, 1 Dec 2026). Below it the [wait], if any.
class const _RatingTile({
  required final String label,
  required final IconData icon,
  required final Color color,
  required final String? wait,
  required final VoidCallback onTap,
  required final String shortcut,
  final bool suggested = false,
}) extends StatefulWidget {
  @override
  State<_RatingTile> createState() => _RatingTileState();
}

class _RatingTileState() extends State<_RatingTile> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wait = widget.wait;
    // Legible on the tint in both themes: the colour itself in the dark,
    // a darker shade of it in the light.
    final foreground = !_hovering
        ? Colors.white
        : theme.brightness == Brightness.dark
        ? Color.lerp(widget.color, Colors.white, 0.35)!
        : Color.lerp(widget.color, Colors.black, 0.35)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          child: Tooltip(
            message: AppLocalizations.of(context)
                .studyShortcut(widget.shortcut),
            preferBelow: false,
            // Under a mouse alone: a phone has no keys to name.
            triggerMode: TooltipTriggerMode.manual,
            waitDuration: keyNameWait,
            exitDuration: keyNameWait,
            child: Material(
              color: _hovering
                  ? Color.alphaBlend(
                      widget.color.withValues(alpha: 0.28),
                      theme.colorScheme.surface,
                    )
                  : widget.color,
              shape: RoundedRectangleBorder(
                side: _hovering
                    ? BorderSide(color: widget.color, width: 2)
                    : widget.suggested
                    ? BorderSide(color: theme.colorScheme.onSurface, width: 3)
                    : BorderSide.none,
                borderRadius: BorderRadius.circular(8),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(widget.icon, color: foreground, size: 28),
                      const SizedBox(height: 2),
                      CutText(
                        widget.label,
                        maxLines: 1,
                        style: TextStyle(
                          color: foreground,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (wait != null) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                LucideIcons.clock,
                size: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: CutText(
                  wait,
                  maxLines: 1,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// How long the pointer rests on a button of the session before its key's
/// name shows, and how long the name stays after it goes: as Vaia's, half a
/// second each way, so passing over the buttons shows none (the developer's,
/// 3 Dec 2026).
const keyNameWait = Duration(milliseconds: 500);

/// [rating]'s name as the person sees it.
String ratingLabel(AppLocalizations l10n, Rating rating) => switch (rating) {
  Rating.again => l10n.studyRatingBad,
  Rating.hard => l10n.studyRatingOk,
  Rating.good => l10n.studyRatingGood,
  Rating.easy => l10n.studyRatingPerfect,
};

/// [rating]'s face: from a frown for Bad to a laugh for Perfect.
IconData ratingIcon(Rating rating) => switch (rating) {
  Rating.again => LucideIcons.frown,
  Rating.hard => LucideIcons.meh,
  Rating.good => LucideIcons.smile,
  Rating.easy => LucideIcons.laugh,
};

/// [wait] the short way: minutes, hours, days, months or years.
String waitLabel(AppLocalizations l10n, Duration wait) => switch (wait) {
  < const Duration(hours: 1) => l10n.studyMinutes(wait.inMinutes.clamp(1, 59)),
  < const Duration(days: 1) => l10n.studyHours(wait.inHours),
  < const Duration(days: 30) => l10n.studyDays(wait.inDays),
  < const Duration(days: 365) => l10n.studyMonths(wait.inDays ~/ 30),
  _ => l10n.studyYears(wait.inDays ~/ 365),
};

/// When a card comes back after [wait]: "in 10 min", "in 3 days".
String inWaitLabel(AppLocalizations l10n, Duration wait) => switch (wait) {
  < const Duration(hours: 1) => l10n.studyInMinutes(
    wait.inMinutes.clamp(1, 59),
  ),
  < const Duration(days: 1) => l10n.studyInHours(wait.inHours),
  < const Duration(days: 30) => l10n.studyInDays(wait.inDays),
  < const Duration(days: 365) => l10n.studyInMonths(wait.inDays ~/ 30),
  _ => l10n.studyInYears(wait.inDays ~/ 365),
};
