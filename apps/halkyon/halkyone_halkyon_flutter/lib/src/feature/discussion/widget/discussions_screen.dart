import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/bloc/discussion_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_composer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A published studyset's discussions (ADR 0013): its questions, those
/// within the topic [topic] (named [title]), found by what their titles
/// say, each opening its discussion; asking about the topic (or the
/// studyset as a whole), [version] being the release the topic is of; and,
/// with [ask], asking about one card, note or step as the screen opens.
class const DiscussionsScreen({
  required final String publicId,
  final String? topic,
  final int? version,
  final String? title,
  final DiscussionTarget? ask,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => DiscussionListBloc(
      PersonDependencies.of(context).discussions,
      publicId: publicId,
      topic: topic,
    )..add(const DiscussionListEventLoaded()),
    child: _Discussions(this),
  );
}

class const _Discussions(final DiscussionsScreen screen)
    extends StatefulWidget {
  @override
  State<_Discussions> createState() => _DiscussionsState();
}

class _DiscussionsState() extends State<_Discussions> {
  final _search = TextEditingController();
  Timer? _searching;
  var _askedAtOpen = false;

  /// What asking from the screen is about: its topic, or the studyset as a
  /// whole.
  DiscussionTarget get _here => DiscussionTarget(
    kind: DiscussionTargetKind.studyset,
    item: widget.screen.topic ?? '',
    version: widget.screen.version ?? 0,
  );

  @override
  void dispose() {
    _searching?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _ask(DiscussionTarget target) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<DiscussionListBloc>();
    final draft = await composeDiscussionPost(
      context,
      heading: l10n.discussionsAsk,
      withTitle: true,
    );
    if (draft != null) {
      bloc.add(DiscussionListEventAsked(target, draft.title, draft.content));
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final screen = widget.screen;
    return MultiBlocListener(
      listeners: [
        // A question asked opens.
        BlocListener<DiscussionListBloc, DiscussionListState>(
          listenWhen: (before, now) =>
              now.asked != null && now.asked != before.asked,
          listener: (context, state) => unawaited(
            context.push(RoutePaths.discussion(screen.publicId, state.asked!)),
          ),
        ),
        BlocListener<DiscussionListBloc, DiscussionListState>(
          listenWhen: (before, now) =>
              now.refusal != null && now.refusal != before.refusal ||
              now.failed && !before.failed,
          listener: (context, state) => _say(switch (state.refusal) {
            final refusal? => discussionRefusalText(l10n, refusal),
            null => l10n.discussionFailed,
          }),
        ),
        // Asking about a card, note or step as the screen opens, once it
        // knows whether the person may.
        BlocListener<DiscussionListBloc, DiscussionListState>(
          listenWhen: (before, now) =>
              before.status != DiscussionListStatus.ready &&
              now.status == DiscussionListStatus.ready,
          listener: (context, state) {
            final ask = screen.ask;
            if (ask == null || _askedAtOpen) {
              return;
            }
            _askedAtOpen = true;
            if (state.askRefusal case final refusal?) {
              _say(discussionRefusalText(l10n, refusal));
            } else {
              unawaited(_ask(ask));
            }
          },
        ),
      ],
      child: BlocBuilder<DiscussionListBloc, DiscussionListState>(
        builder: (context, state) => Scaffold(
          // The search grows out of its button, Ctrl+K opening it too (the
          // developer's list of 17 Dec 2026).
          appBar: SearchAppBar(
            title: TitleWithKicker(
              kicker: screen.title,
              title: l10n.discussionsTitle,
              titleMaxLines: 1,
            ),
            searchable: state.status == DiscussionListStatus.ready,
            controller: _search,
            hintText: l10n.discussionsSearch,
            onChanged: (query) {
              _searching?.cancel();
              _searching = Timer(
                // Emptied, everything shows again at once.
                query.isEmpty
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                () => context.read<DiscussionListBloc>().add(
                  DiscussionListEventQueryChanged(query.trim()),
                ),
              );
            },
          ),
          floatingActionButton:
              state.status == DiscussionListStatus.ready &&
                  state.askRefusal == null
              ? FloatingActionButton.extended(
                  onPressed: state.asking ? null : () => _ask(_here),
                  icon: const Icon(LucideIcons.messageSquarePlus),
                  label: Text(l10n.discussionsAsk),
                )
              : null,
          body: switch (state.status) {
            DiscussionListStatus.loading => const Center(
              child: AppLoadingIndicator(),
            ),
            DiscussionListStatus.unreachable => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.discussionsUnreachable),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => context.read<DiscussionListBloc>().add(
                        const DiscussionListEventLoaded(),
                      ),
                      child: Text(l10n.feedbackRetry),
                    ),
                  ],
                ),
              ),
            ),
            DiscussionListStatus.ready => Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: ListView.builder(
                  // Room for the button floating over the end.
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: state.questions.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return switch (state.askRefusal) {
                        final refusal? => Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Text(
                            discussionRefusalText(l10n, refusal),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        null when state.questions.isEmpty =>
                          state.query.isEmpty
                              ? EmptyListMessage(
                                  icon: LucideIcons.messagesSquare,
                                  title: l10n.discussionsEmpty,
                                  hint: l10n.discussionsEmptyHint,
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(l10n.discussionsNoMatch),
                                ),
                        null => const SizedBox.shrink(),
                      };
                    }
                    if (index == state.questions.length + 1) {
                      return state.hasMore
                          ? Padding(
                              padding: const EdgeInsets.all(16),
                              child: Center(
                                child: OutlinedButton(
                                  onPressed: state.loadingMore
                                      ? null
                                      : () => context
                                            .read<DiscussionListBloc>()
                                            .add(
                                              const DiscussionListEventMoreRequested(),
                                            ),
                                  child: Text(l10n.discussionsMore),
                                ),
                              ),
                            )
                          : const SizedBox.shrink();
                    }
                    final summary = state.questions[index - 1];
                    return DiscussionTile(
                      summary: summary,
                      onTap: () => context.push(
                        RoutePaths.discussion(
                          screen.publicId,
                          summary.questionId,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}
