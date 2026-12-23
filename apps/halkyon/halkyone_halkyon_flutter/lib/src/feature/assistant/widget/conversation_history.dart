import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/conversation_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's kept conversations (ADR 0021, D48), the newest first, those
/// asked on [studysetId] before the rest, each with who answers and how far
/// it looks: opening one continues it in its sheet; deleting one takes it
/// off at once, with an Undo for a moment.
Future<void> showConversationHistory(
  BuildContext context, {
  String? studysetId,
}) {
  final assistants = context.read<AssistantsCubit>();
  return showAdaptiveSheet<void>(
    context,
    builder: (context) => BlocProvider.value(
      value: assistants,
      child: _History(studysetId: studysetId),
    ),
  );
}

class const _History({final String? studysetId}) extends StatefulWidget {
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState() extends State<_History> {
  late final _conversations = PersonDependencies.of(
    context,
  ).conversations.watch();

  /// The conversations being deleted, which the list leaves out at once.
  late final _deleting = PersonDependencies.of(
    context,
  ).conversationDeletions.watchPending();

  /// Every studyset's title, for the conversations asked on one.
  late final Future<Map<String, String>> _titles =
      PersonDependencies.of(
        context,
      ).studysets.withDeleted().then(
        (all) => {
          for (final studyset in all) studyset.id: studyset.content.title,
        },
      );

  /// [all] with those asked on the studyset open first, each part newest
  /// first, as they come.
  List<AssistantConversation> _ordered(List<AssistantConversation> all) => [
    for (final conversation in all)
      if (conversation.scope.studysetId == widget.studysetId &&
          widget.studysetId != null)
        conversation,
    for (final conversation in all)
      if (conversation.scope.studysetId != widget.studysetId ||
          widget.studysetId == null)
        conversation,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.assistantHistory,
      // A deletion's Undo shows on it, not behind its barrier.
      hasSnackBars: true,
      body: StreamBuilder<Set<String>>(
        stream: _deleting,
        builder: (context, deleting) =>
            StreamBuilder<List<AssistantConversation>>(
              stream: _conversations,
              builder: (context, snapshot) => switch (snapshot.data
                  ?.where(
                    (conversation) =>
                        !(deleting.data?.contains(conversation.id) ?? false),
                  )
                  .toList()) {
                null => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: AppLoadingIndicator()),
                ),
                [] => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: EmptyListMessage(
                    icon: LucideIcons.messagesSquare,
                    title: l10n.assistantHistoryEmpty,
                    hint: l10n.assistantHistoryEmptyHint,
                  ),
                ),
                final all => FutureBuilder<Map<String, String>>(
                  future: _titles,
                  builder: (context, titles) => Column(
                    children: [
                      for (final conversation in _ordered(all))
                        _ConversationTile(
                          conversation: conversation,
                          studysetTitle:
                              switch (conversation.scope.studysetId) {
                                final id? => titles.data?[id],
                                null => null,
                              },
                        ),
                    ],
                  ),
                ),
              },
            ),
      ),
    );
  }
}

class const _ConversationTile({
  required final AssistantConversation conversation,
  required final String? studysetTitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final assistants = context.watch<AssistantsCubit>().state;
    final choice = assistantChoiceOf(assistants, conversation.assistant);
    final name = choice?.name ?? l10n.assistantGone;
    final scope = conversation.scope;
    final reach = scopeText(l10n, scope);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(switch (conversation.task) {
        _ when choice == null => LucideIcons.circleSlash,
        AssistantTask.ask => LucideIcons.sparkles,
        AssistantTask.explain => LucideIcons.messageCircleQuestion,
        AssistantTask.check => LucideIcons.spellCheck,
      }),
      title: CutText(
        conversation.title,
        maxLines: 1,
      ),
      subtitle: CutText(
        [
          name,
          ?switch (conversation.task) {
            AssistantTask.ask => null,
            AssistantTask.explain => l10n.assistantHistoryExplained,
            AssistantTask.check => l10n.assistantHistoryChecked,
          },
          if (studysetTitle != null && scope.reach != AssistantReach.library)
            '$studysetTitle · $reach'
          else
            reach,
          DateFormat.yMMMd(locale).format(conversation.startedAt.toLocal()),
        ].join(' · '),
        maxLines: 2,
      ),
      trailing: IconButton(
        tooltip: l10n.assistantHistoryDelete,
        icon: const Icon(LucideIcons.trash2),
        onPressed: () => _delete(context),
      ),
      onTap: () {
        // The conversation's sheet over the screen, not over this list,
        // opened from the navigator, which outlives the list.
        final navigator = Navigator.of(context)..pop();
        final efforts = context.read<DeviceSettingsBloc>().state.askEfforts;
        unawaited(
          showConversation(
            navigator.context,
            choice: choice,
            assistant: conversation.assistant,
            name: name,
            scope: scope,
            task: conversation.task,
            conversationId: conversation.id,
            // Its follow-ups at the effort the person asks it at (D63).
            effort: choice == null ? null : effortFor(choice, efforts),
          ),
        );
      },
    );
  }

  /// Takes the conversation off at once and offers to undo that for a
  /// moment, as a card or a note; it is blanked and deleted once that is
  /// over, the deletion outliving this list.
  void _delete(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deletions = PersonDependencies.of(context).conversationDeletions
      ..delete(conversation.id);
    showUndoSnackBar(
      context,
      message: l10n.assistantHistoryDeleted,
      onUndo: () => deletions.undo(conversation.id),
    );
  }
}
