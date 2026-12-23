import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A question in a list: its title (or that it was deleted), who asked it
/// and when, what about where that is one item, how many answers it has,
/// whether one is accepted, hidden, and whether something in it is new;
/// with [showStudyset], on which studyset.
class const DiscussionTile({
  required final DiscussionSummary summary,
  required final VoidCallback onTap,
  final bool showStudyset = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      leading: Badge(
        isLabelVisible: summary.unseen,
        smallSize: 8,
        child: Icon(
          summary.accepted
              ? LucideIcons.circleCheckBig
              : LucideIcons.messageCircleQuestionMark,
          color: summary.accepted ? theme.colorScheme.primary : null,
        ),
      ),
      title: CutText(
        summary.deleted ? l10n.discussionsDeletedQuestion : summary.title,
        maxLines: 2,
        style: summary.deleted
            ? const TextStyle(fontStyle: FontStyle.italic)
            : null,
      ),
      subtitle: CutText(
        [
          if (showStudyset) summary.studysetTitle,
          l10n.discussionsBy(
            summary.asker?.name ?? l10n.discussionsSomeone,
            discussionDate(context, summary.createdAt),
          ),
          ?discussionTargetText(l10n, summary.target),
          l10n.discussionsAnswers(summary.answers),
          if (summary.hidden) l10n.discussionsHidden,
        ].join(' · '),
        maxLines: 2,
      ),
      onTap: onTap,
    );
  }
}
