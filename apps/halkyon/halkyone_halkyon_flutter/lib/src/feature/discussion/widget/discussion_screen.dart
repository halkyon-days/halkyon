import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/bloc/discussion_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/comment_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_composer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A discussion (ADR 0013): the question [questionId] with its comments,
/// then its answers, the accepted one first, each with its comments. The
/// person answers and comments, edits and deletes their own posts, accepts
/// an answer to their question, and, as the studyset's author, hides posts
/// and blocks people. Opening it marks it read.
class const DiscussionScreen({required final String questionId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => DiscussionBloc(
      PersonDependencies.of(context).discussions,
      questionId: questionId,
    )..add(const DiscussionEventLoaded()),
    child: const _Discussion(),
  );
}

class const _Discussion() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<DiscussionBloc, DiscussionState>(
      listenWhen: (before, now) =>
          now.outcomes != before.outcomes ||
          before.status != DiscussionStatus.ready &&
              now.status == DiscussionStatus.ready,
      listener: (context, state) {
        // What the inbox's badge counts may have changed: read, or acted on.
        refreshInboxCount(context);
        final outcome = state.outcome;
        if (outcome == null) {
          return;
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(switch (outcome) {
                DiscussionOutcome.answered => l10n.discussionAnswered,
                DiscussionOutcome.commented => l10n.discussionCommented,
                DiscussionOutcome.edited => l10n.discussionSaved,
                DiscussionOutcome.deleted => l10n.discussionDeletedDone,
                DiscussionOutcome.accepted => l10n.discussionAcceptedDone,
                DiscussionOutcome.unaccepted => l10n.discussionUnacceptedDone,
                DiscussionOutcome.hidden => l10n.discussionHiddenDone,
                DiscussionOutcome.shown => l10n.discussionShownDone,
                DiscussionOutcome.blocked => l10n.discussionBlockedDone,
                DiscussionOutcome.refused => discussionRefusalText(
                  l10n,
                  state.refusal ?? DiscussionRefusal.empty,
                ),
                DiscussionOutcome.failed => l10n.discussionFailed,
              }),
            ),
          );
      },
      builder: (context, state) {
        final discussion = state.discussion;
        final mayAnswer =
            state.status == DiscussionStatus.ready &&
            discussion != null &&
            discussion.refusal == null &&
            !discussion.question.deleted;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.discussionTitle)),
          floatingActionButton: mayAnswer
              ? FloatingActionButton.extended(
                  onPressed: state.busy ? null : () => _answer(context),
                  icon: const Icon(LucideIcons.reply),
                  label: Text(l10n.discussionWriteAnswer),
                )
              : null,
          body: switch (state.status) {
            DiscussionStatus.loading => const Center(
              child: AppLoadingIndicator(),
            ),
            DiscussionStatus.missing => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.discussionMissing),
              ),
            ),
            DiscussionStatus.unreachable => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.discussionsUnreachable),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => context.read<DiscussionBloc>().add(
                        const DiscussionEventLoaded(),
                      ),
                      child: Text(l10n.feedbackRetry),
                    ),
                  ],
                ),
              ),
            ),
            DiscussionStatus.ready => _Body(discussion!),
          },
        );
      },
    );
  }

  static Future<void> _answer(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<DiscussionBloc>();
    final draft = await composeDiscussionPost(
      context,
      heading: l10n.discussionYourAnswer,
    );
    if (draft != null) {
      bloc.add(DiscussionEventAnswered(draft.content));
    }
  }
}

class const _Body(final Discussion discussion) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final question = discussion.question;
    final mayWrite = discussion.refusal == null;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: ListView(
          // Room for the button floating over the end.
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Text(
              l10n.discussionsOn(discussion.studysetTitle),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              question.deleted
                  ? l10n.discussionsDeletedQuestion
                  : question.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontStyle: question.deleted ? FontStyle.italic : null,
              ),
            ),
            if (discussionTargetText(l10n, discussion.target) case final about?)
              Text(about, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            _Post(
              discussion: discussion,
              post: question,
              mayComment: mayWrite && !question.deleted,
            ),
            const Divider(height: 32),
            Text(
              l10n.discussionsAnswers(discussion.answers.length),
              style: theme.textTheme.titleMedium,
            ),
            for (final answer in discussion.answers) ...[
              const SizedBox(height: 12),
              Card.outlined(
                margin: EdgeInsets.zero,
                shape: answer.id == discussion.acceptedAnswerId
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 2,
                        ),
                      )
                    : null,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: _Post(
                    discussion: discussion,
                    post: answer,
                    mayComment: mayWrite && !answer.deleted,
                  ),
                ),
              ),
            ],
            if (discussion.refusal case final refusal?) ...[
              const SizedBox(height: 16),
              Text(
                discussionRefusalText(l10n, refusal),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A question or an answer: who wrote it and when, what it says, accepting
/// it (an answer, for the asker), its menu, and its comments with a way to
/// add one.
class const _Post({
  required final Discussion discussion,
  required final DiscussionPost post,
  required final bool mayComment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accepted = post.id == discussion.acceptedAnswerId;
    final mayAccept =
        discussion.asker &&
        post.kind == DiscussionPostKind.answer &&
        !post.deleted;
    final content = post.content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _Byline(post)),
            if (accepted)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: Chip(
                  avatar: Icon(
                    LucideIcons.circleCheckBig,
                    color: theme.colorScheme.primary,
                  ),
                  label: Text(l10n.discussionsAccepted),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            _PostMenu(discussion: discussion, post: post),
          ],
        ),
        if (post.deleted || content == null)
          Text(
            l10n.discussionDeleted,
            style: const TextStyle(fontStyle: FontStyle.italic),
          )
        else
          HalkyonContentView(content: content),
        if (mayAccept || mayComment)
          Wrap(
            spacing: 8,
            children: [
              if (mayAccept)
                TextButton.icon(
                  onPressed: () => context.read<DiscussionBloc>().add(
                    DiscussionEventAccepted(accepted ? null : post.id),
                  ),
                  icon: Icon(
                    accepted ? LucideIcons.undo2 : LucideIcons.circleCheck,
                  ),
                  label: Text(
                    accepted ? l10n.discussionUnaccept : l10n.discussionAccept,
                  ),
                ),
              if (mayComment)
                TextButton.icon(
                  onPressed: () => _comment(context),
                  icon: const Icon(LucideIcons.messageSquare),
                  label: Text(l10n.discussionComment),
                ),
            ],
          ),
        for (final comment in discussion.commentsOn(post.id))
          _Comment(discussion: discussion, comment: comment),
      ],
    );
  }

  Future<void> _comment(BuildContext context) async {
    final bloc = context.read<DiscussionBloc>();
    final text = await writeDiscussionComment(context);
    if (text != null) {
      bloc.add(DiscussionEventCommented(post.id, text));
    }
  }
}

/// Who wrote [post] (with the studyset's author marked), when, and whether
/// it was edited or hidden.
class const _Byline(final DiscussionPost post) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return CutText(
      [
        l10n.discussionsBy(
          post.by?.name ?? l10n.discussionsSomeone,
          discussionDate(context, post.createdAt),
        ),
        if (post.fromAuthor) l10n.feedbackAuthor,
        if (post.editedAt != null) l10n.discussionEdited,
        if (post.hidden) l10n.discussionsHidden,
      ].join(' · '),
      maxLines: 2,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// A comment: what it says, who wrote it and when, and its menu.
class const _Comment({
  required final Discussion discussion,
  required final DiscussionPost comment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comment.deleted ? l10n.discussionDeleted : comment.text,
                  style: comment.deleted
                      ? const TextStyle(fontStyle: FontStyle.italic)
                      : null,
                ),
                _Byline(comment),
              ],
            ),
          ),
          _PostMenu(discussion: discussion, post: comment),
        ],
      ),
    );
  }
}

/// What can be done with [post]: editing and deleting the person's own,
/// and, for the studyset's author, hiding or showing others' and blocking
/// their writers. Nothing shows where nothing can be done.
class const _PostMenu({
  required final Discussion discussion,
  required final DiscussionPost post,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mine = post.mine && !post.deleted;
    final moderates = discussion.author && !post.mine;
    final writer = post.by;
    if (!mine && !moderates) {
      return const SizedBox(width: 8);
    }
    return PopupMenuButton<_PostAction>(
      icon: const Icon(LucideIcons.ellipsisVertical),
      tooltip: l10n.discussionMenu,
      onSelected: (action) => _act(context, action),
      itemBuilder: (context) => [
        if (mine) ...[
          PopupMenuItem(
            value: _PostAction.edit,
            child: Text(l10n.discussionMenuEdit),
          ),
          PopupMenuItem(
            value: _PostAction.delete,
            child: Text(l10n.discussionMenuDelete),
          ),
        ],
        if (moderates) ...[
          PopupMenuItem(
            value: post.hidden ? _PostAction.show : _PostAction.hide,
            child: Text(
              post.hidden ? l10n.discussionMenuShow : l10n.discussionMenuHide,
            ),
          ),
          if (writer != null)
            PopupMenuItem(
              value: _PostAction.block,
              child: Text(l10n.discussionMenuBlock(writer.name)),
            ),
        ],
      ],
    );
  }

  Future<void> _act(BuildContext context, _PostAction action) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<DiscussionBloc>();
    switch (action) {
      case _PostAction.edit:
        if (post.kind == DiscussionPostKind.comment) {
          final text = await writeDiscussionComment(
            context,
            initial: post.text,
          );
          if (text != null) {
            bloc.add(DiscussionEventCommentEdited(post.id, text));
          }
        } else {
          final question = post.kind == DiscussionPostKind.question;
          final draft = await composeDiscussionPost(
            context,
            heading: l10n.discussionEditHeading,
            withTitle: question,
            initialTitle: post.title,
            initial: post.content,
          );
          if (draft != null) {
            bloc.add(
              DiscussionEventEdited(
                post.id,
                draft.content,
                title: question ? draft.title : null,
              ),
            );
          }
        }
      case _PostAction.delete:
        if (await confirmDestructiveAction(
          context,
          title: l10n.discussionDeleteTitle,
          message: l10n.discussionDeleteBody,
          confirmLabel: l10n.discussionMenuDelete,
        )) {
          bloc.add(DiscussionEventDeleted(post.id));
        }
      case _PostAction.hide || _PostAction.show:
        bloc.add(
          DiscussionEventHidden(post.id, hidden: action == _PostAction.hide),
        );
      case _PostAction.block:
        if (post.by case final writer?) {
          bloc.add(DiscussionEventBlocked(writer));
        }
    }
  }
}

enum _PostAction() {
  edit,
  delete,
  hide,
  show,
  block,
}
