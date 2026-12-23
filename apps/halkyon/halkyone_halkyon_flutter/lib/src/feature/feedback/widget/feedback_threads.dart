import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/report_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/feedback_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the public reports and suggestions on the published studyset
/// [publicId], titled [title]: each opens with its replies, and the
/// person's own can be answered in.
Future<void> showStudysetFeedback(
  BuildContext context, {
  required String publicId,
  required String title,
}) async {
  final feedback = PersonDependencies.of(context).feedback;
  await showAdaptiveSheet<void>(
    context,
    builder: (sheetContext) => BlocProvider(
      create: (context) =>
          FeedbackListBloc(feedback, publicId: publicId)
            ..add(const FeedbackListEventLoaded()),
      child: SheetScaffold(
        title: title,
        hasSnackBars: true,
        body: const FeedbackThreadList(),
      ),
    ),
  );
}

/// Shows the suggestions and reports within the shared space of the
/// studyset [studysetId] (Halkyon's ADR 0044, D47), to its members: each
/// opens with its replies, and its Owner and Editors decide on them. With
/// [writer], that member's alone (Halkyon's ADR 0065, D17).
Future<void> showSpaceFeedback(
  BuildContext context, {
  required String studysetId,
  required String title,
  String? writer,
}) async {
  final feedback = PersonDependencies.of(context).feedback;
  await showAdaptiveSheet<void>(
    context,
    builder: (sheetContext) => BlocProvider(
      create: (context) => FeedbackListBloc(
        feedback,
        studysetId: studysetId,
        writer: writer,
      )..add(const FeedbackListEventLoaded()),
      child: SheetScaffold(
        title: title,
        hasSnackBars: true,
        body: const FeedbackThreadList(),
      ),
    ),
  );
}

/// The threads of the [FeedbackListBloc] above: a spinner, a way to try
/// again, a word that there are none, or each with what it is, on what,
/// by whom and where it stands, opening it. Says what actions came to.
class const FeedbackThreadList({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<FeedbackListBloc, FeedbackListState>(
      listenWhen: (before, now) => now.outcome != null,
      listener: (context, state) {
        refreshInboxCount(context);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(switch (state.outcome!) {
                FeedbackOutcome.replied => l10n.feedbackReplied,
                FeedbackOutcome.decided => l10n.feedbackDecided,
                FeedbackOutcome.accepted => l10n.feedbackAccepted,
                FeedbackOutcome.blocked => l10n.feedbackBlocked,
                FeedbackOutcome.notTaken => l10n.feedbackNotTaken,
                FeedbackOutcome.failed => l10n.feedbackFailed,
              }),
            ),
          );
      },
      builder: (context, state) => switch (state.status) {
        FeedbackListStatus.loading => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: AppLoadingIndicator()),
        ),
        FeedbackListStatus.unreachable => Column(
          children: [
            Text(l10n.feedbackUnreachable),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => context.read<FeedbackListBloc>().add(
                const FeedbackListEventLoaded(),
              ),
              child: Text(l10n.feedbackRetry),
            ),
          ],
        ),
        FeedbackListStatus.ready when state.threads.isEmpty => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            l10n.studysetFeedbackEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        FeedbackListStatus.ready => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final thread in state.threads)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Badge(
                  isLabelVisible: thread.unseen,
                  smallSize: 8,
                  child: Icon(
                    thread.kind == FeedbackKind.report
                        ? LucideIcons.flag
                        : LucideIcons.pencilLine,
                  ),
                ),
                title: CutText(
                  _headline(l10n, thread),
                  maxLines: 2,
                ),
                subtitle: Text(
                  [
                    if (thread.forMe || thread.mine) thread.studysetTitle,
                    l10n.feedbackByOn(
                      thread.writer.name,
                      _date(context, thread.createdAt),
                    ),
                    ?_statusName(l10n, thread),
                  ].join(' · '),
                ),
                trailing: thread.messages.isEmpty
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.messageSquare, size: 16),
                          const SizedBox(width: 4),
                          Text('${thread.messages.length}'),
                        ],
                      ),
                onTap: () => showFeedbackThread(context, thread.threadId),
              ),
          ],
        ),
      },
    );
  }
}

/// Shows the thread [threadId] of the [FeedbackListBloc] above [context]:
/// what it is and says, a suggestion's content beside the author's own,
/// its replies, a reply to write for its writer and the author, and the
/// author's decisions.
Future<void> showFeedbackThread(BuildContext context, String threadId) {
  final bloc = context.read<FeedbackListBloc>();
  if (bloc.state.byId(threadId) case final thread?) {
    bloc.add(FeedbackListEventOpened(thread));
  }
  return showAdaptiveSheet<void>(
    context,
    builder: (sheetContext) => BlocProvider.value(
      value: bloc,
      child: _ThreadSheet(threadId: threadId),
    ),
  );
}

class const _ThreadSheet({required final String threadId})
    extends StatefulWidget {
  @override
  State<_ThreadSheet> createState() => _ThreadSheetState();
}

class _ThreadSheetState() extends State<_ThreadSheet> {
  final _reply = TextEditingController();

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  void _send(FeedbackListEvent event) =>
      context.read<FeedbackListBloc>().add(event);

  Future<void> _block(FeedbackThread thread) async {
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.feedbackBlockTitle(thread.writer.name),
      message: l10n.feedbackBlockMessage,
      confirmLabel: l10n.feedbackBlock(thread.writer.name),
    )) {
      _send(FeedbackListEventBlocked(thread.writer));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return BlocConsumer<FeedbackListBloc, FeedbackListState>(
      listenWhen: (before, now) => now.outcome != null,
      listener: (context, state) {
        refreshInboxCount(context);
        if (state.outcome == FeedbackOutcome.replied) {
          _reply.clear();
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(switch (state.outcome!) {
                FeedbackOutcome.replied => l10n.feedbackReplied,
                FeedbackOutcome.decided => l10n.feedbackDecided,
                FeedbackOutcome.accepted => l10n.feedbackAccepted,
                FeedbackOutcome.blocked => l10n.feedbackBlocked,
                FeedbackOutcome.notTaken => l10n.feedbackNotTaken,
                FeedbackOutcome.failed => l10n.feedbackFailed,
              }),
            ),
          );
      },
      builder: (context, state) {
        final thread = state.byId(widget.threadId);
        if (thread == null) {
          return SheetScaffold(
            title: l10n.studysetFeedback,
            body: Text(l10n.feedbackUnreachable),
          );
        }
        final open = thread.status == FeedbackStatus.open;
        final suggestion = thread.kind == FeedbackKind.suggestion;
        final canReply = thread.mine || thread.forMe;
        return SheetScaffold(
          title: suggestion ? l10n.feedbackSuggestion : l10n.feedbackReport,
          hasSnackBars: true,
          footer: canReply
              ? Row(
                  children: [
                    Expanded(
                      child: TextField(
                        maxLength: TextLimits.message,
                        buildCounter: nearLimitCounter,
                        controller: _reply,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          isDense: true,
                          border: const OutlineInputBorder(),
                          hintText: l10n.feedbackReplyHint,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: filledIconButtonStyle(context),
                      tooltip: l10n.feedbackSend,
                      icon: const Icon(LucideIcons.send),
                      onPressed: () {
                        if (_reply.text.trim().isNotEmpty) {
                          _send(
                            FeedbackListEventReplied(thread, _reply.text),
                          );
                        }
                      },
                    ),
                  ],
                )
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                [
                  thread.studysetTitle,
                  _targetName(l10n, thread.target.kind),
                  ?_statusName(l10n, thread),
                ].join(' · '),
                style: muted,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.feedbackByOn(
                  thread.writer.name,
                  _date(context, thread.createdAt),
                ),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              if (thread.category case final category?)
                Text(
                  reportCategoryLabel(l10n, category),
                  style: theme.textTheme.titleSmall,
                ),
              if (thread.body.isNotEmpty) Text(thread.body),
              if (thread.currentDraft case final draft?
                  when thread.studysetId != null) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.draftSummary(
                    draft.summary.added.values.fold(0, (a, b) => a + b),
                    draft.summary.changed.values.fold(0, (a, b) => a + b),
                    draft.summary.removed.values.fold(0, (a, b) => a + b),
                  ),
                ),
                if (draft.summary.topics.isNotEmpty)
                  Text(
                    l10n.draftTopics(draft.summary.topics.join(', ')),
                    style: muted,
                  ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    icon: const Icon(LucideIcons.listChecks, size: 18),
                    label: Text(
                      thread.forMe && open ? l10n.draftReview : l10n.draftView,
                    ),
                    onPressed: () async {
                      final bloc = context.read<FeedbackListBloc>();
                      await context.push(
                        RoutePaths.draftReview(
                          thread.studysetId!,
                          thread.threadId,
                        ),
                      );
                      bloc.add(const FeedbackListEventLoaded());
                    },
                  ),
                ),
              ],
              if (thread.proposed case final proposed?) ...[
                const SizedBox(height: 12),
                _Fields(
                  label: l10n.feedbackProposed,
                  fields: _fieldsOf(l10n, proposed),
                ),
                if (thread.forMe && state.current[thread.threadId] != null)
                  _Fields(
                    label: l10n.feedbackYours,
                    fields: _fieldsOf(l10n, state.current[thread.threadId]!),
                  ),
              ],
              if (thread.messages.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                for (final message in thread.messages)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(message.body),
                    subtitle: Text(
                      [
                        l10n.feedbackByOn(
                          message.by.name,
                          _date(context, message.createdAt),
                        ),
                        if (message.fromAuthor && thread.space == null)
                          l10n.feedbackAuthor
                        else if (message.fromAuthor)
                          l10n.feedbackDecider,
                      ].join(' · '),
                      style: muted,
                    ),
                  ),
              ],
              if (thread.forMe) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (suggestion && open) ...[
                      FilledButton.icon(
                        icon: const Icon(LucideIcons.check, size: 18),
                        label: Text(l10n.feedbackAccept),
                        onPressed: () =>
                            _send(FeedbackListEventAccepted(thread)),
                      ),
                      OutlinedButton(
                        onPressed: () => _send(
                          FeedbackListEventDecided(
                            thread,
                            FeedbackDecision.declined,
                          ),
                        ),
                        child: Text(l10n.feedbackDecline),
                      ),
                    ],
                    OutlinedButton(
                      onPressed: () => _send(
                        FeedbackListEventDecided(
                          thread,
                          open
                              ? FeedbackDecision.closed
                              : FeedbackDecision.reopened,
                        ),
                      ),
                      child: Text(
                        open ? l10n.feedbackClose : l10n.feedbackReopen,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _send(
                        FeedbackListEventDecided(
                          thread,
                          thread.hidden
                              ? FeedbackDecision.shown
                              : FeedbackDecision.hidden,
                        ),
                      ),
                      child: Text(
                        thread.hidden ? l10n.feedbackShow : l10n.feedbackHide,
                      ),
                    ),
                    // Within a shared space, its Owner removes a member
                    // rather than blocking them.
                    if (!thread.mine && thread.space == null)
                      TextButton.icon(
                        icon: Icon(
                          LucideIcons.ban,
                          size: 18,
                          color: theme.colorScheme.error,
                        ),
                        label: Text(
                          l10n.feedbackBlock(thread.writer.name),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                        onPressed: () => _block(thread),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// A content's fields as plain text, under [label].
class const _Fields({
  required final String label,
  required final List<(String, String)> fields,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelLarge),
              for (final (name, text) in fields)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$name: ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: text),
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

/// The fields of a card's, note's or step's payload [json] a person reads,
/// as plain text, those empty left out.
List<(String, String)> _fieldsOf(
  AppLocalizations l10n,
  Map<String, Object?> json,
) {
  String text(Object? value) => switch (value) {
    final String text => text,
    final List<Object?> list => [
      for (final item in list) text(item),
    ].join('; '),
    final Map<String, Object?> rich => _plain(rich),
    _ => '',
  };
  return [
    for (final (key, label) in [
      ('title', l10n.noteFieldTitle),
      ('front', l10n.composerLabelFront),
      ('reading', l10n.vocabularyReading),
      ('meanings', l10n.vocabularyMeanings),
      ('back', l10n.composerLabelBack),
      ('body', l10n.noteFieldBody),
      ('hints', l10n.cardHints),
      ('explanation', l10n.cardExplanation),
    ])
      if (text(json[key]).trim() case final value when value.isNotEmpty)
        (label, value),
  ];
}

/// Rich text's plain text; empty for what isn't rich text.
String _plain(Map<String, Object?> json) {
  try {
    return RichContent.fromJson(json).plainText.trim();
  } on Object {
    return '';
  }
}

/// What [thread] is, in a line: a report's category or a suggestion, and
/// the start of what its writer says.
String _headline(AppLocalizations l10n, FeedbackThread thread) => [
  switch (thread.category) {
    final category? => reportCategoryLabel(l10n, category),
    null => l10n.feedbackSuggestion,
  },
  if (thread.body.isNotEmpty) thread.body,
].join(': ');

String _targetName(AppLocalizations l10n, FeedbackTargetKind kind) =>
    switch (kind) {
      FeedbackTargetKind.studyset => l10n.feedbackOnStudyset,
      FeedbackTargetKind.card => l10n.feedbackOnCard,
      FeedbackTargetKind.note => l10n.feedbackOnNote,
      FeedbackTargetKind.step => l10n.feedbackOnStep,
      FeedbackTargetKind.newCard => l10n.feedbackOnNewCard,
      FeedbackTargetKind.newNote => l10n.feedbackOnNewNote,
    };

/// Where [thread] stands, unless open and shown.
String? _statusName(AppLocalizations l10n, FeedbackThread thread) => [
  switch (thread.status) {
    FeedbackStatus.open => null,
    FeedbackStatus.closed => l10n.feedbackStatusClosed,
    FeedbackStatus.accepted => l10n.feedbackStatusAccepted,
    FeedbackStatus.declined => l10n.feedbackStatusDeclined,
  },
  if (thread.hidden) l10n.feedbackStatusHidden,
].nonNulls.join(' · ').ifNotEmpty;

String _date(BuildContext context, DateTime at) => DateFormat.yMMMd(
  AppLocalizations.of(context).localeName,
).format(at.toLocal());

extension on String {
  String? get ifNotEmpty => isEmpty ? null : this;
}
