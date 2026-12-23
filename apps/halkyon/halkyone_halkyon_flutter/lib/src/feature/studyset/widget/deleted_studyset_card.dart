import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A studyset waiting in Recently deleted: shaped as the library's other
/// cards, with a neutral bar, its title with the secondary title as a
/// kicker, and at its foot how long until it goes for good, Restore, and in
/// its options Delete now. What is deleted doesn't open: a tap does nothing.
class const DeletedStudysetCard({
  /// The studyset, deleted.
  required final Studyset studyset,

  /// Brings it back.
  required final VoidCallback onRestore,

  /// Deletes it for good, after asking.
  required final VoidCallback onDeleteNow,
  super.key,
}) extends StatelessWidget {
  /// The days until [studyset] goes for good, as of [now], a day begun
  /// counting whole: 14 as it is deleted, 1 within its last day, 0 once its
  /// time is over and it waits for a device to delete it.
  static int daysLeft(Studyset studyset, DateTime now) =>
      switch (studyset.goesAt) {
        final goes? when goes.isAfter(now) =>
          (goes.difference(now).inMinutes / Duration.minutesPerDay).ceil(),
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: colors.outlineVariant),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Opacity(
                opacity: 0.6,
                child: TitleWithKicker(
                  title: studyset.content.title,
                  kicker: studyset.content.secondaryTitle,
                  titleStyle: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  reserveKickerSpace: true,
                ),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: Row(
              children: [
                Icon(
                  LucideIcons.hourglass,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CutText(
                    l10n.libraryDeletedDaysLeft(
                      daysLeft(studyset, clock.now()),
                    ),
                    maxLines: 1,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onRestore,
                  child: Text(l10n.libraryRestore),
                ),
                PopupMenuButton<_Option>(
                  icon: const Icon(LucideIcons.ellipsis),
                  tooltip: l10n.studysetOptions,
                  onSelected: (option) => switch (option) {
                    _Option.deleteNow => onDeleteNow(),
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _Option.deleteNow,
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.trash2,
                            size: 18,
                            color: colors.error,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            l10n.libraryDeleteNow,
                            style: TextStyle(color: colors.error),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What a deleted studyset's options offer.
enum _Option() {
  deleteNow,
}
