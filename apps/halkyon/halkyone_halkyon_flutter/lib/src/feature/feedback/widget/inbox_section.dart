import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/feedback_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_threads.dart';
import 'package:material_ui/material_ui.dart';

/// The person's inbox (ADR 0005, rule 6), in the Profile tab: what was
/// [shared] with them and is new to them (Halkyon's ADR 0044, D40), the
/// [discussions] they follow (ADR 0013; both given by the app, as this
/// feature can't know them), then the reports and suggestions on their published
/// studysets and those they wrote, the most recently active first, those
/// with something new marked; for people with an identity. Its heading
/// left out where its screen's title names it ([titled]).
class const InboxSection({
  required final Widget shared,
  required final Widget discussions,
  final bool titled = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocProvider(
      create: (context) =>
          FeedbackListBloc(PersonDependencies.of(context).feedback)
            ..add(const FeedbackListEventLoaded()),
      child: BlocListener<FeedbackListBloc, FeedbackListState>(
        // What the badge counts follows what the inbox shows.
        // Each reading is a new list.
        listenWhen: (before, now) => !identical(before.threads, now.threads),
        listener: (context, state) => refreshInboxCount(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (titled) ...[
              Text(l10n.inboxTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
            ],
            Text(
              l10n.inboxIntro,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            shared,
            Text(l10n.inboxDiscussions, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            discussions,
            const SizedBox(height: 12),
            Text(l10n.inboxFeedback, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            const FeedbackThreadList(),
          ],
        ),
      ),
    );
  }
}
