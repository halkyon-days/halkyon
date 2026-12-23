import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/stored_file_image.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_content_markdown.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/assistant_pane_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_dock_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/turn_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/composer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/private_sends.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a conversation with [choice] in [scope] for [task] in a sheet over
/// the screen it is asked on (ADR 0021, D47): at the window's full height
/// (decided 2026-11-01), dragged by its header, with follow-up questions at
/// its foot; where halkyone_ui's sheets are dialogs (from expanded windows
/// on, and on the desktop), a dialog as tall as the window allows. Close
/// ends it; going any other way (swiped down, back, a tap beside it) folds
/// it into the assistant's button, kept going ([ConversationDockCubit]),
/// which [reopenConversation] opens again. A conversation folded away before
/// goes as this one starts. Asks [question] with [chosen] at once where
/// given, a new conversation called [title] where given, or continues the
/// kept conversation [conversationId]. [choice] null shows a kept
/// conversation whose assistant has gone, which can't go on.
Future<void> showConversation(
  BuildContext context, {
  required AssistantChoice? choice,
  required AssistantRef assistant,
  required String name,
  required AssistantScope scope,
  AssistantTask task = AssistantTask.ask,
  String? title,
  String? conversationId,
  String? question,
  List<AssistantPart> chosen = const [],

  /// The effort its questions ask at, one the assistant offers (D63); null
  /// for its own.
  LlmEffort? effort,
}) {
  final person = PersonDependencies.of(context);
  final dock = context.read<ConversationDockCubit>();
  unawaited(dock.clear());
  final cubit = ConversationCubit(
    assistants: Dependencies.of(context).assistants,
    lookups: person.assistantLookups,
    conversations: person.conversations,
    choice: choice,
    assistant: assistant,
    scope: scope,
    conversationId: conversationId,
    task: task,
    title: title,
    answerIn: Localizations.localeOf(context).toLanguageTag(),
    effort: effort,
  );
  unawaited(() async {
    await cubit.open();
    if (question != null) {
      await cubit.ask(question, chosen);
    }
  }());
  return _present(
    context,
    dock,
    ConversationDockState(
      cubit: cubit,
      name: name,
      scope: scope,
      choice: choice,
    ),
  );
}

/// Opens the conversation folded away into the assistant's button again,
/// if one is.
Future<void> reopenConversation(BuildContext context) async {
  final dock = context.read<ConversationDockCubit>();
  if (dock.take() case final docked?) {
    await _present(context, dock, docked);
  }
}

/// Shows [conversation] in its sheet or dialog, and ends it once closed
/// with Close, else folds it away into [dock]; in the assistant's pane
/// instead where it [AssistantPaneCubit.hosts] one (the developer's, 16 Nov
/// 2026), which ends or folds it away itself.
Future<void> _present(
  BuildContext context,
  ConversationDockCubit dock,
  ConversationDockState conversation,
) async {
  final pane = context.read<AssistantPaneCubit>();
  if (pane.hosts) {
    await pane.show(conversation, dock);
    return;
  }
  dock.showing(conversation.cubit);
  // The cubit outlives the sheet: it is ended or folded away below.
  Widget provided(Widget child) =>
      BlocProvider.value(value: conversation.cubit, child: child);
  // A dialog where halkyone_ui's sheets are (Myrmex's ADR 0033, D11): from
  // expanded windows on, and on the desktop at every width.
  final closed = sheetShowsAsDialog(context)
      ? await showDialog<bool>(
          context: context,
          builder: (context) => provided(
            _ConversationDialog(
              name: conversation.name,
              scope: conversation.scope,
              choice: conversation.choice,
            ),
          ),
        )
      : await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (context) => provided(
            _ConversationSheet(
              name: conversation.name,
              scope: conversation.scope,
              choice: conversation.choice,
            ),
          ),
        );
  if (dock.isClosed) {
    return;
  }
  if (closed ?? false) {
    // Ending the cubit stops an answer on its way.
    await dock.ended(conversation.cubit);
  } else {
    await dock.dock(conversation);
  }
}

/// The conversation as a dialog, as tall as the window lets it, up to a
/// reading width: nothing to drag.
class const _ConversationDialog({
  required final String name,
  required final AssistantScope scope,
  required final AssistantChoice? choice,
}) extends StatefulWidget {
  @override
  State<_ConversationDialog> createState() => _ConversationDialogState();
}

class _ConversationDialogState() extends State<_ConversationDialog> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: context.windowSize.isAtLeastMedium
        ? const EdgeInsets.symmetric(horizontal: 40, vertical: 32)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    clipBehavior: Clip.antiAlias,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: SizedBox.expand(
        child: _ConversationView(
          controller: _controller,
          name: widget.name,
          scope: widget.scope,
          choice: widget.choice,
          handle: false,
        ),
      ),
    ),
  );
}

/// The conversation as a bottom sheet at the window's full height: its
/// header drags it, the conversation scrolls beneath (decided 2026-11-01:
/// at half height, as a draggable sheet, it grew only once its list was
/// scrolled to the top).
class const _ConversationSheet({
  required final String name,
  required final AssistantScope scope,
  required final AssistantChoice? choice,
}) extends StatefulWidget {
  @override
  State<_ConversationSheet> createState() => _ConversationSheetState();
}

class _ConversationSheetState() extends State<_ConversationSheet> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    // The keyboard pushes the sheet up rather than covering the field.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox.expand(
      child: _ConversationView(
        controller: _controller,
        name: widget.name,
        scope: widget.scope,
        choice: widget.choice,
        handle: true,
      ),
    ),
  );
}

/// The conversation in the assistant's pane: [onClose] ends it.
class const ConversationPaneView({
  /// Who answers, as the header names them.
  required final String name,

  /// How far it looks.
  required final AssistantScope scope,

  /// Who answers; null for an assistant no longer offered.
  required final AssistantChoice? choice,

  /// Ends the conversation, with Close.
  required final VoidCallback onClose,
  super.key,
}) extends StatefulWidget {
  @override
  State<ConversationPaneView> createState() => _ConversationPaneViewState();
}

class _ConversationPaneViewState() extends State<ConversationPaneView> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    // The keyboard lifts the field at its foot.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: _ConversationView(
      controller: _controller,
      name: widget.name,
      scope: widget.scope,
      choice: widget.choice,
      handle: false,
      onClose: widget.onClose,
    ),
  );
}

class const _ConversationView({
  required final ScrollController controller,
  required final String name,
  required final AssistantScope scope,

  /// Who answers; null for an assistant no longer offered, which can't go
  /// on.
  required final AssistantChoice? choice,

  /// Whether a handle to drag it by sits on top: in a bottom sheet.
  required final bool handle,

  /// Ends it, with Close; its sheet or dialog closing as ending it where
  /// null.
  final VoidCallback? onClose,
}) extends StatelessWidget {
  /// How close to its end the conversation counts as followed: closer, it
  /// follows the answer as it grows.
  static const _followWithin = 48.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<ConversationCubit, ConversationState>(
      listener: (context, state) {
        final following =
            !controller.hasClients ||
            controller.position.extentAfter < _followWithin;
        if (following) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (controller.hasClients) {
              controller.jumpTo(controller.position.maxScrollExtent);
            }
          });
        }
      },
      builder: (context, state) => Column(
        children: [
          // Above the list, so a drag on it moves the sheet, not the list.
          _Header(
            name: name,
            scope: scope,
            handle: handle,
            onClose: onClose,
          ),
          Expanded(
            child: CustomScrollView(
              controller: controller,
              slivers: [
                if (!state.keeps)
                  SliverToBoxAdapter(
                    child: _Note(
                      icon: LucideIcons.hardDriveDownload,
                      text: l10n.assistantNotKept,
                    ),
                  ),
                if (state.reading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: AppLoadingIndicator()),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  sliver: SliverList.list(
                    children: [
                      for (final turn in state.turns)
                        _Turn(view: TurnView.of(turn.messages)),
                      if (state.asking case final asking?)
                        _Turn(
                          view: TurnView.of(asking.messages),
                          streaming: asking.text,
                          approving: switch (asking.approving) {
                            final image? => _ImageApproval(
                              name: name,
                              image: image,
                            ),
                            null => null,
                          },
                        ),
                      if (state.unanswered case final unanswered?)
                        _Unanswered(
                          unanswered: unanswered,
                          choice: choice,
                          scope: scope,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          if (choice case final choice?)
            _FollowUp(
              asking: state.asking != null || state.reading,
              choice: choice,
              scope: scope,
            )
          else
            _Note(icon: LucideIcons.circleSlash, text: l10n.assistantGoneNote),
        ],
      ),
    );
  }
}

/// The handle to drag the sheet by (where [handle]), who answers and how
/// far it looks, and Close.
class const _Header({
  required final String name,
  required final AssistantScope scope,
  required final bool handle,
  required final VoidCallback? onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (handle)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.4,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: Row(
              children: [
                Icon(
                  LucideIcons.sparkles,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CutText(
                        name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                      ),
                      CutText(
                        scopeText(l10n, scope),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.assistantClose,
                  icon: const Icon(LucideIcons.x),
                  // Ends the conversation; any other way out folds it.
                  onPressed: onClose ?? () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A line saying something about the whole conversation.
class const _Note({
  required final IconData icon,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: style?.color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}

/// A turn: the question on the end side, with what went along; each
/// lookup; the answer, as Markdown once whole, or [streaming] while it is
/// written.
class const _Turn({
  required final TurnView view,
  final String? streaming,

  /// What the person is asked to approve, in place of the answer being
  /// written.
  final Widget? approving,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final streaming = this.streaming;
    final written = [
      view.answer,
      ?streaming,
    ].where((text) => text.trim().isNotEmpty).join('\n\n');
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Question(view: view),
          for (final lookup in view.lookups)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    lookup.kind.showsImage
                        ? LucideIcons.image
                        : LucideIcons.search,
                    size: 14,
                    color: quiet?.color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(lookupText(l10n, lookup), style: quiet)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          if (streaming != null) ...[
            if (written.isNotEmpty) Text(written),
            if (approving case final approving?)
              approving
            else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const SizedBox.square(
                      dimension: 16,
                      child: ButtonLoadingIndicator(),
                    ),
                    const SizedBox(width: 8),
                    Text(l10n.assistantAnswering, style: quiet),
                  ],
                ),
              ),
          ] else ...[
            if (written.isEmpty)
              Text(l10n.assistantNoAnswer, style: quiet)
            else
              _Answer(markdown: written),
            if (view.stoppedEarly)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.assistantStoppedEarly, style: quiet),
              ),
          ],
        ],
      ),
    );
  }
}

/// The image [name] asks to see (D12), shown only once the person
/// approves it: Show it, or Don't show.
class const _ImageApproval({
  required final String name,
  required final AskedImage image,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A card's image as the person knows it, so they see what
                  // they approve; a page by its number and title.
                  if (image.assetId case final assetId?)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox.square(
                        dimension: 56,
                        child: Image(
                          image: StoredFileImage(
                            PersonDependencies.of(context).assets,
                            assetId,
                          ),
                          fit: BoxFit.cover,
                          errorBuilder: (context, _, _) => Icon(
                            LucideIcons.image,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(
                      LucideIcons.fileImage,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(switch (image.kind) {
                      LookupKind.pageImage => l10n.assistantImageAskPage(
                        name,
                        image.number,
                        image.title,
                      ),
                      _ => l10n.assistantImageAskCard(
                        name,
                        image.number,
                        image.title,
                      ),
                    }),
                  ),
                ],
              ),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () =>
                        context.read<ConversationCubit>().approveImage(
                          approved: false,
                        ),
                    child: Text(l10n.assistantImageDontShow),
                  ),
                  FilledButton.tonal(
                    onPressed: () =>
                        context.read<ConversationCubit>().approveImage(
                          approved: true,
                        ),
                    child: Text(l10n.assistantImageShow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What was asked, on the end side as the person's own words.
class const _Question({required final TurnView view}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FractionallySizedBox(
        widthFactor: 0.85,
        alignment: AlignmentDirectional.centerEnd,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              // The question's words can be chosen and copied too.
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (view.question.isNotEmpty)
                      Text(
                        view.question,
                        style: TextStyle(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    for (final part in view.sent)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: CutText(
                          partText(l10n, part),
                          maxLines: 2,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer
                                .withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A whole answer, as the Markdown it is written in, with Copy beneath.
class const _Answer({required final String markdown}) extends StatefulWidget {
  @override
  State<_Answer> createState() => _AnswerState();
}

class _AnswerState() extends State<_Answer> {
  // Decoded once, not with every state the conversation goes through.
  late var _content = _decoded(widget.markdown);

  static RichContent _decoded(String markdown) =>
      markdownToRichDocument(markdown).toRichContent();

  @override
  void didUpdateWidget(_Answer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.markdown != oldWidget.markdown) {
      _content = _decoded(widget.markdown);
    }
  }

  Future<void> _copy() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: widget.markdown));
    messenger.showSnackBar(SnackBar(content: Text(l10n.assistantCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Its text chosen with a mouse and copied in parts (the
        // developer's, 27 Nov 2026); on a touch screen, where the editor
        // offers no Copy over what is chosen, Copy below takes it whole.
        HalkyonContentView(
          content: _content,
          selectable: switch (defaultTargetPlatform) {
            TargetPlatform.android || TargetPlatform.iOS => false,
            _ => true,
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          // Moved out by the room around its icon (a compact button is 40
          // wide, its icon 16), so the icon lines up with the answer's text
          // while the button keeps its size to tap.
          child: Transform.translate(
            offset: Offset(
              Directionality.of(context) == TextDirection.rtl ? 12 : -12,
              0,
            ),
            child: IconButton(
              tooltip: l10n.assistantCopyAnswer,
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              icon: const Icon(LucideIcons.copy),
              onPressed: () => unawaited(_copy()),
            ),
          ),
        ),
      ],
    );
  }
}

/// A question that got no answer: why, and Try again, which asks
/// [choice] once more within [scope].
class const _Unanswered({
  required final Unanswered unanswered,
  required final AssistantChoice? choice,
  required final AssistantScope scope,
}) extends StatelessWidget {
  Future<void> _retry(BuildContext context, AssistantChoice choice) async {
    final cubit = context.read<ConversationCubit>();
    // Taken back since, a private studyset's agreement is asked again
    // (D17).
    if (await confirmPrivateSends(context, choice: choice, scope: scope)) {
      await cubit.retry();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final failure = unanswered.failure;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Question(view: TurnView.of([unanswered.question])),
          const SizedBox(height: 12),
          Text(
            failure == null
                ? l10n.assistantStopped
                : assistantProblemText(context, failure),
            style: TextStyle(
              color: failure == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.error,
            ),
          ),
          if (choice case final choice?)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(LucideIcons.rotateCcw),
                label: Text(l10n.commonTryAgain),
                onPressed: () => unawaited(_retry(context, choice)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The field for a follow-up question to [choice] within [scope], laid
/// out as the field asking first (D67): the files attached, the text, and
/// below it + and the microphone, then Ask, or Stop while an answer is on
/// its way.
class const _FollowUp({
  required final bool asking,
  required final AssistantChoice choice,
  required final AssistantScope scope,
}) extends StatefulWidget {
  @override
  State<_FollowUp> createState() => _FollowUpState();
}

class _FollowUpState() extends State<_FollowUp> {
  final _question = TextEditingController();

  /// The files attached to the follow-up.
  final _attached = <AssistantPart>[];

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  bool get _canAsk => _question.text.trim().isNotEmpty || _attached.isNotEmpty;

  Future<void> _ask() async {
    final question = _question.text;
    if (!_canAsk || widget.asking) {
      return;
    }
    final cubit = context.read<ConversationCubit>();
    // A follow-up sends the conversation again, a private studyset's
    // content with it, so it goes only while agreed to (D9, D17).
    if (!await confirmPrivateSends(
          context,
          choice: widget.choice,
          scope: widget.scope,
        ) ||
        !mounted) {
      return;
    }
    lowerKeyboardAfterSending();
    final attached = [..._attached];
    _question.clear();
    setState(_attached.clear);
    unawaited(cubit.ask(question, attached));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_attached.isNotEmpty)
              AttachedFiles(
                files: _attached,
                onRemove: (file) => setState(() => _attached.remove(file)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: SendKeys(
                controller: _question,
                onSend: () => unawaited(_ask()),
                child: TextField(
                  controller: _question,
                  maxLength: TextLimits.message,
                  buildCounter: nearLimitCounter,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: questionInputAction,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => unawaited(_ask()),
                  decoration: InputDecoration(
                    hintText: l10n.assistantFollowUp,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                  ),
                ),
              ),
            ),
            Row(
              children: [
                AttachButton(
                  images: widget.choice.images,
                  assistant: widget.choice.name,
                  onAttached: (part) => setState(() => _attached.add(part)),
                ),
                const Spacer(),
                if (widget.asking)
                  IconButton(
                    tooltip: l10n.assistantStop,
                    style: boxedButtonStyle(
                      context,
                      background: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      foreground: Theme.of(
                        context,
                      ).colorScheme.onPrimaryContainer,
                    ),
                    icon: const Icon(LucideIcons.square, size: 18),
                    onPressed: () =>
                        unawaited(context.read<ConversationCubit>().stop()),
                  )
                else
                  SpeakOrSend(
                    controller: _question,
                    canSend: () => _canAsk,
                    onSend: () => unawaited(_ask()),
                    sendTooltip: l10n.assistantSendAsk,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
