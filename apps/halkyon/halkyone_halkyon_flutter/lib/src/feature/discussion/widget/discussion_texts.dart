import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Why writing in a discussion was refused, or why the person may not.
String discussionRefusalText(
  AppLocalizations l10n,
  DiscussionRefusal refusal,
) => switch (refusal) {
  DiscussionRefusal.noIdentity => l10n.discussionRefusalNoIdentity,
  DiscussionRefusal.noProfile => l10n.discussionRefusalNoProfile,
  DiscussionRefusal.blocked => l10n.discussionRefusalBlocked,
  DiscussionRefusal.withdrawn => l10n.discussionRefusalWithdrawn,
  DiscussionRefusal.notInRelease => l10n.discussionRefusalNotInRelease,
  DiscussionRefusal.empty => l10n.discussionRefusalEmpty,
  DiscussionRefusal.tooLong => l10n.discussionRefusalTooLong,
  DiscussionRefusal.tooMany => l10n.discussionRefusalTooMany,
  DiscussionRefusal.withFiles => l10n.discussionRefusalWithFiles,
};

/// What a question is about, where that is one item: a flashcard, a note,
/// a step; null for the studyset or a topic, which the list says already.
String? discussionTargetText(
  AppLocalizations l10n,
  DiscussionTarget target,
) => switch (target.kind) {
  DiscussionTargetKind.card => l10n.discussionsAboutCard,
  DiscussionTargetKind.note => l10n.discussionsAboutNote,
  DiscussionTargetKind.step => l10n.discussionsAboutStep,
  DiscussionTargetKind.studyset => null,
};

/// [at] as a post's date, in the person's own time.
String discussionDate(BuildContext context, DateTime at) => DateFormat.yMMMd(
  AppLocalizations.of(context).localeName,
).format(at.toLocal());
