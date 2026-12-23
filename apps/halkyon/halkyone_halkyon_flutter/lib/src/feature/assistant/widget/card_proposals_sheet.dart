import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/card_proposals_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/card_proposals.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/asking.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Whether an assistant can be asked for flashcards here; what offers it
/// shows only then (D56).
bool proposesCards(BuildContext context) =>
    context.select<AssistantsCubit, bool>(
      (cubit) => assistantChoicesOf(cubit.state).isNotEmpty,
    );

/// Has the assistant answering next propose flashcards from [text] for the
/// studyset [studysetId] (ADR 0021, D55), in a sheet where the person
/// chooses them, changes them and adds them, tied to [source] where they
/// come from a PDF's page; once [readyToAsk], [text] counting as the
/// studyset's content (a note, a page), so a private one goes only once
/// agreed to. Says how many were added.
Future<void> proposeCards(
  BuildContext context, {
  required String studysetId,
  required String text,
  PdfPageRef? source,
}) async {
  final choice = nextAssistant(context);
  if (choice == null || text.trim().isEmpty) {
    return;
  }
  final scope = AssistantScope(
    studysetId: studysetId,
    partsFrom: {studysetId},
  );
  if (!await readyToAsk(context, choice: choice, scope: scope) ||
      !context.mounted) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final proposals = CardProposalsCubit(
    assistants: Dependencies.of(context).assistants,
    cards: PersonDependencies.of(context).cards,
    choice: choice,
    text: text,
    studysetId: studysetId,
    source: source,
  );
  unawaited(proposals.propose());
  final added = await showAdaptiveSheet<int>(
    context,
    builder: (context) => BlocProvider.value(
      value: proposals,
      child: _ProposalsSheet(name: choice.name),
    ),
  );
  await proposals.close();
  if (added != null && added > 0) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.proposalsAdded(added))));
  }
}

/// The cards [name] proposes, each chosen or not, changed in a sheet of
/// its own, and Add for those chosen, which closes with how many.
class const _ProposalsSheet({required final String name})
    extends StatefulWidget {
  @override
  State<_ProposalsSheet> createState() => _ProposalsSheetState();
}

class _ProposalsSheetState() extends State<_ProposalsSheet> {
  var _adding = false;

  Future<void> _add() async {
    setState(() => _adding = true);
    final added = await context.read<CardProposalsCubit>().add();
    if (mounted) {
      Navigator.of(context).pop(added);
    }
  }

  Future<void> _edit(int index, ProposedCard card) async {
    final proposals = context.read<CardProposalsCubit>();
    final edited = await showAdaptiveSheet<ProposedCard>(
      context,
      builder: (context) => _EditSheet(card: card),
    );
    if (edited != null && !proposals.isClosed) {
      proposals.edit(index, edited);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<CardProposalsCubit>().state;
    CardProposalsCubit proposals() => context.read<CardProposalsCubit>();
    final count = state.chosen.length;
    return SheetScaffold(
      title: l10n.proposalsTitle(widget.name),
      busy: _adding,
      body: switch (state.stage) {
        ProposalStage.writing => Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              const AppLoadingIndicator(),
              const SizedBox(height: 12),
              Text(l10n.proposalsWriting(widget.name)),
            ],
          ),
        ),
        ProposalStage.none || ProposalStage.failed => Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                switch (state.failure) {
                  final failure? => assistantProblemText(context, failure),
                  null => l10n.proposalsNone(widget.name),
                },
                style: state.failure == null
                    ? null
                    : TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                icon: const Icon(LucideIcons.rotateCw),
                label: Text(l10n.commonTryAgain),
                onPressed: () => unawaited(proposals().propose()),
              ),
            ],
          ),
        ),
        ProposalStage.proposed => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.proposalsCheck,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            for (final (index, card) in state.cards.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: state.chosen.contains(index),
                  onChanged: (_) => proposals().toggle(index),
                ),
                title: Text(card.front),
                subtitle: Text(card.back),
                trailing: IconButton(
                  tooltip: l10n.proposalsEdit,
                  icon: const Icon(LucideIcons.pencil),
                  onPressed: () => unawaited(_edit(index, card)),
                ),
                onTap: () => proposals().toggle(index),
              ),
          ],
        ),
      },
      footer: FilledButton(
        onPressed:
            state.stage == ProposalStage.proposed && count > 0 && !_adding
            ? () => unawaited(_add())
            : null,
        child: _adding
            ? const ButtonLoadingIndicator()
            : Text(l10n.proposalsAdd(count)),
      ),
    );
  }
}

/// A card proposed, its front and back changed; closes with it as changed.
class const _EditSheet({required final ProposedCard card})
    extends StatefulWidget {
  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState() extends State<_EditSheet> {
  late final _front = TextEditingController(text: widget.card.front);
  late final _back = TextEditingController(text: widget.card.back);

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.proposalsEdit,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, controller) in [
            (l10n.composerLabelFront, _front),
            (l10n.composerLabelBack, _back),
          ]) ...[
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => TextField(
                controller: controller,
                maxLength: ProposedCard.maxSideLength,
                buildCounter: nearLimitCounter,
                minLines: 1,
                maxLines: 4,
                decoration: requiredDecoration(
                  context,
                  InputDecoration(labelText: label),
                  missing: controller.text.trim().isEmpty,
                ),
              ),
            ),
          ],
        ],
      ),
      footer: ListenableBuilder(
        listenable: Listenable.merge([_front, _back]),
        builder: (context, _) => FilledButton(
          onPressed: _front.text.trim().isEmpty || _back.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(
                  ProposedCard(
                    front: _front.text.trim(),
                    back: _back.text.trim(),
                  ),
                ),
          child: Text(l10n.commonSave),
        ),
      ),
    );
  }
}
