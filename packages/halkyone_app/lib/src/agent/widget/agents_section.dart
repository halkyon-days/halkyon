import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/agent/bloc/agents_cubit.dart';
import 'package:halkyone_app/src/agent/model/agent.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_app/src/handle/widget/handle_field.dart';
import 'package:halkyone_app/src/password/widget/secret_clipboard.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The Profile's card of the person's agents (Halkyon's ADR 0044, D6, D12,
/// D45): what an agent is, each of theirs with its handle and when it last
/// signed in, and making one, its token shown once; a new token, taking it
/// back and deleting from each one's menu. Nothing where the instance
/// offers no agents and the person has none. [clipboard] copies a token,
/// for a while. Its heading left out where its screen's title names it
/// ([titled]).
class const AgentsSection({
  final bool titled = true,
  final SecretClipboard clipboard = const PlatformSecretClipboard(),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => AgentsCubit(AppScope.of(context).agents)..load(),
    child: _AgentsCard(clipboard: clipboard, titled: titled),
  );
}

class const _AgentsCard({
  required final SecretClipboard clipboard,
  required final bool titled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<AgentsCubit>().state;
    if (!state.shown) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (titled) ...[
              Text(l10n.agentsTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
            ],
            Text(l10n.agentsIntro),
            const SizedBox(height: 8),
            if (state.agents.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.agentsNone,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final agent in state.agents)
              _AgentRow(agent: agent, clipboard: clipboard),
            if (state.problem case final problem?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  agentProblemText(l10n, problem),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (state.offered ?? false) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: state.busy || state.agents.length >= maxAgents
                      ? null
                      : () => unawaited(_make(context)),
                  icon: const Icon(LucideIcons.bot),
                  label: Text(l10n.agentsMake),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _make(BuildContext context) async {
    final cubit = context.read<AgentsCubit>();
    final made = await showDialog<MadeAgent>(
      context: context,
      builder: (dialogContext) => BlocProvider.value(
        value: cubit,
        child: const _MakeAgentDialog(),
      ),
    );
    cubit.forgetMakeProblem();
    if (made != null && context.mounted) {
      await showAgentToken(context, made, clipboard: clipboard);
    }
  }
}

/// What [problem] means, in words.
String agentProblemText(HalkyonAppLocalizations l10n, AgentProblem problem) =>
    switch (problem) {
      AgentProblem.agentsOff => l10n.agentProblemAgentsOff,
      AgentProblem.tooMany => l10n.agentProblemTooMany(maxAgents),
      AgentProblem.handleInvalid => l10n.handleInvalid,
      AgentProblem.handleReserved => l10n.handleReserved,
      AgentProblem.handleTaken => l10n.handleTaken,
      AgentProblem.tooManyHandleChecks => l10n.handleTooManyChecks,
      AgentProblem.nameTooLong => l10n.agentProblemNameTooLong,
      AgentProblem.notFound => l10n.agentProblemNotFound,
      AgentProblem.failed => l10n.agentProblemFailed,
    };

class const _AgentRow({
  required final Agent agent,
  required final SecretClipboard clipboard,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final busy = context.select<AgentsCubit, bool>((cubit) => cubit.state.busy);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(LucideIcons.bot),
      title: CutText(agent.name, maxLines: 1),
      subtitle: CutText(
        switch ((agent.hasToken, agent.lastUsedAt)) {
          (false, _) => l10n.agentsNoToken(agent.handle),
          (true, null) => l10n.agentsNeverUsed(agent.handle),
          (true, final at?) => l10n.agentsLastUsed(
            agent.handle,
            DateFormat.yMMMd(l10n.localeName).format(at.toLocal()),
          ),
        },
        maxLines: 1,
      ),
      trailing: PopupMenuButton<_Action>(
        icon: const Icon(LucideIcons.ellipsisVertical),
        tooltip: l10n.agentsActions(agent.handle),
        enabled: !busy,
        onSelected: (action) => unawaited(_act(context, action)),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _Action.newToken,
            child: Text(l10n.agentsNewToken),
          ),
          if (agent.hasToken)
            PopupMenuItem(
              value: _Action.revoke,
              child: Text(l10n.agentsRevoke),
            ),
          PopupMenuItem(value: _Action.delete, child: Text(l10n.agentsDelete)),
        ],
      ),
    );
  }

  Future<void> _act(BuildContext context, _Action action) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<AgentsCubit>();
    switch (action) {
      case _Action.newToken:
        if (await cubit.newToken(agent.id) case final MadeAgent made
            when context.mounted) {
          await showAgentToken(context, made, clipboard: clipboard);
        }
      case _Action.revoke:
        if (await confirmDestructiveAction(
          context,
          title: l10n.agentsRevokeTitle(agent.handle),
          message: l10n.agentsRevokeMessage,
          confirmLabel: l10n.agentsRevoke,
        )) {
          await cubit.revoke(agent.id);
        }
      case _Action.delete:
        if (await confirmDestructiveAction(
          context,
          title: l10n.agentsDeleteTitle(agent.handle),
          message: l10n.agentsDeleteMessage,
          confirmLabel: l10n.agentsDelete,
        )) {
          await cubit.delete(agent.id);
        }
    }
  }
}

enum _Action() {
  newToken,
  revoke,
  delete,
}

/// Asks for an agent's name and handle, and makes it; pops what was made.
class const _MakeAgentDialog() extends StatefulWidget {
  @override
  State<_MakeAgentDialog> createState() => _MakeAgentDialogState();
}

class _MakeAgentDialogState() extends State<_MakeAgentDialog> {
  final _name = TextEditingController();
  final _handle = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final state = context.watch<AgentsCubit>().state;
    final problem = state.makeProblem;
    final handleProblem = switch (problem) {
      AgentProblem.handleInvalid ||
      AgentProblem.handleReserved ||
      AgentProblem.handleTaken ||
      AgentProblem.tooManyHandleChecks => problem,
      _ => null,
    };
    return AlertDialog(
      title: Text(l10n.agentsMake),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: TextLimits.name,
              buildCounter: nearLimitCounter,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.agentsName,
                errorText: problem == AgentProblem.nameTooLong
                    ? l10n.agentProblemNameTooLong
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            HandleField(
              controller: _handle,
              enabled: !state.busy,
              errorText: switch (handleProblem) {
                final problem? => agentProblemText(l10n, problem),
                null => null,
              },
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => unawaited(_make()),
            ),
            if (problem != null &&
                handleProblem == null &&
                problem != AgentProblem.nameTooLong)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  agentProblemText(l10n, problem),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        ListenableBuilder(
          listenable: _handle,
          builder: (context, _) => FilledButton(
            onPressed: state.busy || handleOf(_handle.text).isEmpty
                ? null
                : () => unawaited(_make()),
            child: state.busy
                ? const ButtonLoadingIndicator()
                : Text(l10n.agentsMakeAction),
          ),
        ),
      ],
    );
  }

  Future<void> _make() async {
    final cubit = context.read<AgentsCubit>();
    final made = await cubit.create(
      name: _name.text,
      handle: handleOf(_handle.text),
    );
    if (made != null && mounted) {
      Navigator.of(context).pop(made);
    }
  }
}

/// Shows [made]'s token, this once, with a button copying it through
/// [clipboard].
Future<void> showAgentToken(
  BuildContext context,
  MadeAgent made, {
  required SecretClipboard clipboard,
}) => showDialog<void>(
  context: context,
  builder: (context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.agentsTokenTitle(made.agent.handle)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.agentsTokenBody),
          const SizedBox(height: 12),
          SelectableText(
            made.token,
            style: const TextStyle(fontFamily: appMonoFontFamily),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.maybeOf(context);
            await clipboard.copy(made.token);
            messenger?.showSnackBar(
              SnackBar(content: Text(l10n.agentsTokenCopied)),
            );
          },
          icon: const Icon(LucideIcons.copy),
          label: Text(l10n.agentsTokenCopy),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.agentsDone),
        ),
      ],
    );
  },
);
