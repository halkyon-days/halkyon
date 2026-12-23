import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/bloc/discussion_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_tile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The discussions the person follows, in their inbox (ADR 0013): those on
/// their published studysets and those they asked, answered or commented
/// in, the last active first, those with something new marked; each opens.
class const DiscussionInbox({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocProvider(
      create: (context) =>
          DiscussionListBloc(PersonDependencies.of(context).discussions)
            ..add(const DiscussionListEventLoaded()),
      child: BlocConsumer<DiscussionListBloc, DiscussionListState>(
        // What the badge counts follows what the inbox shows.
        listenWhen: (before, now) =>
            !identical(before.questions, now.questions),
        listener: (context, state) => refreshInboxCount(context),
        builder: (context, state) => switch (state.status) {
          DiscussionListStatus.loading => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: AppLoadingIndicator()),
          ),
          DiscussionListStatus.unreachable => Text(
            l10n.discussionsUnreachable,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          DiscussionListStatus.ready when state.questions.isEmpty => Text(
            l10n.inboxDiscussionsEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          DiscussionListStatus.ready => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final summary in state.questions)
                DiscussionTile(
                  summary: summary,
                  showStudyset: true,
                  onTap: () => context.push(
                    RoutePaths.discussion(summary.publicId, summary.questionId),
                  ),
                ),
            ],
          ),
        },
      ),
    );
  }
}
