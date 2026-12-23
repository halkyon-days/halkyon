import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/assistant/bloc/assistant_use_cubit.dart';
import 'package:halkyone_app/src/assistant/bloc/assistants_cubit.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/assistant/model/assistant_provider.dart';
import 'package:halkyone_app/src/assistant/model/own_assistant.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_provider_view.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_use_view.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_words.dart';
import 'package:halkyone_app/src/assistant/widget/model_strength_bars.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// An app's settings' Assistants card (Halkyon's ADR 0021, points 6,
/// 9 and 10), [below] of space after it: what is left of the person's
/// budget for all of them (D58); the assistants the operator granted, by
/// provider (D60), each read and agreed to once (D40); the person's use;
/// the instance's privacy page; and, where the
/// operator allows them (D6) or some are kept, assistants with the
/// person's own key in [ownAssistants]. Nothing at all where none is
/// offered and none allowed.
class const AssistantsCard({
  /// Where the app keeps the person's own assistants (its settings, sealed
  /// with their key); none where it keeps none.
  final OwnAssistantStore? ownAssistants,
  final double below = 0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => AssistantsCubit(
      AppScope.of(context).assistants,
      ownAssistants: ownAssistants,
    )..load(),
    child: _AssistantsView(below: below, ownKept: ownAssistants != null),
  );
}

class const _AssistantsView({
  required final double below,
  required final bool ownKept,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final instance = AppScope.of(context).serverName;
    final privacyPage = InstanceScope.maybeOf(
      context,
    )?.choice.current?.url.resolve('privacy');
    return BlocConsumer<AssistantsCubit, AssistantsState>(
      listenWhen: (previous, current) =>
          current.problem != null && current.problem != previous.problem,
      listener: (context, state) =>
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text(assistantProblemText(context, state.problem!)),
            ),
          ),
      builder: (context, state) {
        if (state.loading || !state.showsAnything) {
          return const SizedBox.shrink();
        }
        final offer = state.offer;
        final subtitle = theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: below),
          child: SectionCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.assistantsTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (offer.assistants.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(LucideIcons.wallet),
                    title: Text(l10n.assistantYourBudget),
                    subtitle: Text(
                      assistantLeftLines(
                        context,
                        offer.left,
                        currency: offer.currency,
                      ).join('\n'),
                    ),
                  ),
                for (final (provider, assistants) in byProvider(
                  offer.assistants,
                  (assistant) => assistant.host,
                )) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ProviderLabel(provider),
                  ),
                  for (final assistant in assistants)
                    _OfferedTile(
                      assistant: assistant,
                      provider: provider,
                      agreeing: state.agreeing,
                    ),
                ],
                if (offer.assistants.isNotEmpty) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(LucideIcons.chartColumn),
                    title: Text(l10n.assistantYourUse),
                    trailing: const Icon(LucideIcons.chevronRight),
                    onTap: () => unawaited(_showUse(context, offer)),
                  ),
                  if (privacyPage != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(LucideIcons.shieldCheck),
                      title: Text(l10n.assistantPrivacyPage(instance)),
                      trailing: const Icon(LucideIcons.externalLink),
                      onTap: () => unawaited(
                        launchUrl(
                          privacyPage,
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ),
                ],
                if (ownKept && (offer.ownKeys || state.own.isNotEmpty)) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    // Why own keys go unasked, where they are not allowed,
                    // behind its question mark (decided 3 Nov 2026).
                    child: offer.ownKeys
                        ? Text(l10n.assistantOwnTitle, style: subtitle)
                        : ExplainedTitle(
                            l10n.assistantOwnTitle,
                            help: l10n.assistantOwnNotAllowed(instance),
                            style: subtitle,
                          ),
                  ),
                  for (final own in state.own)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(LucideIcons.keyRound),
                      title: CutText(
                        own.name,
                        maxLines: 1,
                      ),
                      subtitle: Text(_modelAt(l10n, own)),
                      trailing: const Icon(LucideIcons.chevronRight),
                      onTap: () => unawaited(_editOwn(context, editing: own)),
                    ),
                  if (offer.ownKeys)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(LucideIcons.plus),
                      title: Text(l10n.assistantOwnAdd),
                      onTap: () => unawaited(_editOwn(context)),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static String _modelAt(HalkyonAppLocalizations l10n, OwnAssistant own) {
    try {
      return l10n.assistantModelAt(own.model, own.host);
    } on FormatException {
      return own.model;
    }
  }

  Future<void> _showUse(BuildContext context, AssistantsOffer offer) {
    final assistants = AppScope.of(context).assistants;
    return showAdaptiveSheet<void>(
      context,
      builder: (context) => BlocProvider(
        // The person's figures are every month's: the month shown is
        // picked from them.
        create: (context) => AssistantUseCubit(
          (month) async => [
            for (final use in await assistants.figures())
              if (use.month == month) use,
          ],
        )..show(),
        child: SheetScaffold(
          title: HalkyonAppLocalizations.of(context).assistantYourUse,
          body: AssistantUseView(
            names: {
              for (final assistant in offer.assistants)
                assistant.id: assistant.name,
            },
            currency: offer.currency,
          ),
        ),
      ),
    );
  }

  Future<void> _editOwn(BuildContext context, {OwnAssistant? editing}) {
    final cubit = context.read<AssistantsCubit>();
    return showAdaptiveSheet<void>(
      context,
      swipeable: false,
      builder: (context) => BlocProvider.value(
        value: cubit,
        child: _OwnAssistantSheet(editing: editing),
      ),
    );
  }
}

class const _OfferedTile({
  required final OfferedAssistant assistant,
  required final AssistantProvider provider,
  required final String? agreeing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    // Not agreed yet, the tile says so in its last line rather than with a
    // button beside it, which would leave its lines half the width.
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(LucideIcons.sparkles, color: providerColor(provider)),
      // How strong it is beside the others, by its name (D71).
      title: Row(
        children: [
          Flexible(child: Text(assistant.name)),
          const SizedBox(width: 8),
          ModelStrengthBars(assistant.strength),
        ],
      ),
      subtitle: Text.rich(
        TextSpan(
          text: l10n.assistantModelAt(assistant.model, assistant.host),
          children: [
            if (!assistant.agreed)
              TextSpan(
                text: '\n${l10n.assistantAgree}',
                style: TextStyle(color: theme.colorScheme.primary),
              ),
          ],
        ),
      ),
      trailing: agreeing == assistant.id
          ? const ButtonLoadingIndicator()
          : const Icon(LucideIcons.chevronRight),
      onTap: agreeing == null ? () => _consent(context) : null,
    );
  }

  void _consent(BuildContext context) => unawaited(
    showAssistantConsentSheet(
      context,
      assistant: assistant,
      cubit: context.read<AssistantsCubit>(),
    ),
  );
}

/// What goes where with [assistant] (Halkyon's ADR 0021, D40), to
/// agree to before asking it the first time, or as agreed since; [cubit]
/// agrees.
Future<void> showAssistantConsentSheet(
  BuildContext context, {
  required OfferedAssistant assistant,
  required AssistantsCubit cubit,
}) {
  final instance = AppScope.of(context).serverName;
  return showAdaptiveSheet<void>(
    context,
    builder: (context) => BlocProvider.value(
      value: cubit,
      child: _ConsentSheet(assistant: assistant, instance: instance),
    ),
  );
}

class const _ConsentSheet({
  required final OfferedAssistant assistant,
  required final String instance,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<AssistantsCubit>().state;
    // As the instance offers it now: agreed while this sheet showed.
    final offered =
        state.offer.assistants
            .where((each) => each.id == assistant.id)
            .firstOrNull ??
        assistant;
    final agreeing = state.agreeing == assistant.id;
    final points = [
      (
        LucideIcons.sparkles,
        l10n.assistantConsentModel(offered.model, offered.host),
      ),
      (LucideIcons.layers, l10n.assistantConsentProvider(offered.host)),
      (LucideIcons.send, l10n.assistantConsentWhatGoes),
      if (offered.images) (LucideIcons.image, l10n.assistantConsentImages),
      (LucideIcons.server, l10n.assistantConsentInstance(instance)),
      (LucideIcons.chartColumn, l10n.assistantConsentOperator(instance)),
      (LucideIcons.lock, l10n.assistantConsentConversations),
    ];
    return SheetScaffold(
      title: l10n.assistantConsentTitle(offered.name),
      busy: agreeing,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (icon, text) in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text)),
                ],
              ),
            ),
          if (offered.agreedAt case final agreed?)
            Text(
              l10n.assistantConsentAgreedOn(
                DateFormat.yMMMd(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(agreed.toLocal()),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      footer: offered.agreed
          ? null
          : FilledButton(
              onPressed: agreeing
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      final cubit = context.read<AssistantsCubit>();
                      await cubit.agree(offered.id);
                      if (cubit.state.problem == null) {
                        navigator.pop();
                      }
                    },
              child: agreeing
                  ? const ButtonLoadingIndicator()
                  : Text(l10n.assistantConsentAgree),
            ),
    );
  }
}

/// The APIs a person's own key is asked in, by their providers' own names.
String _protocolName(LlmProtocol protocol) => switch (protocol) {
  LlmProtocol.anthropic => 'Anthropic Messages',
  LlmProtocol.openai => 'OpenAI Chat Completions',
  LlmProtocol.openaiResponses => 'OpenAI Responses',
};

/// An assistant with the person's own key, added or changed (point 10):
/// its name, its API and address, the model, the key, whether it reads
/// images; removed after asking.
class const _OwnAssistantSheet({required final OwnAssistant? editing})
    extends StatefulWidget {
  @override
  State<_OwnAssistantSheet> createState() => _OwnAssistantSheetState();
}

class _OwnAssistantSheetState() extends State<_OwnAssistantSheet> {
  late final _name = TextEditingController(text: widget.editing?.name ?? '');
  late final _baseUrl = TextEditingController(
    text: widget.editing?.baseUrl ?? '',
  );
  late final _model = TextEditingController(text: widget.editing?.model ?? '');
  late final _key = TextEditingController(text: widget.editing?.apiKey ?? '');
  late var _protocol = widget.editing?.protocol ?? LlmProtocol.anthropic;
  late var _images = widget.editing?.images ?? false;

  var _busy = false;
  OwnAssistantSaved? _outcome;

  @override
  void dispose() {
    _name.dispose();
    _baseUrl.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  String? get _baseUrlText =>
      _baseUrl.text.trim().isEmpty ? null : _baseUrl.text.trim();

  bool get _baseUrlValid {
    try {
      LlmEndpoint(
        protocol: _protocol,
        model: 'model',
        apiKey: '',
        baseUrl: _baseUrlText,
      );
      return true;
    } on FormatException {
      return false;
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty ||
        _model.text.trim().isEmpty ||
        !_baseUrlValid) {
      return;
    }
    setState(() {
      _busy = true;
      _outcome = null;
    });
    final outcome = await context.read<AssistantsCubit>().saveOwn(
      OwnAssistant(
        id: widget.editing?.id ?? generateUuid(),
        name: _name.text.trim(),
        protocol: _protocol,
        baseUrl: _baseUrlText,
        model: _model.text.trim(),
        apiKey: _key.text.trim(),
        images: _images,
      ),
    );
    if (!mounted) {
      return;
    }
    if (outcome == OwnAssistantSaved.kept) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _outcome = outcome;
      });
    }
  }

  Future<void> _remove(OwnAssistant own) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final cubit = context.read<AssistantsCubit>();
    if (await confirmDestructiveAction(
      context,
      title: l10n.assistantOwnRemoveTitle(own.name),
      message: l10n.assistantOwnRemoveMessage,
      confirmLabel: l10n.assistantOwnRemove,
    )) {
      await cubit.removeOwn(own.id);
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final editing = widget.editing;
    return SheetScaffold(
      title: editing == null ? l10n.assistantOwnAdd : l10n.assistantOwnEdit,
      busy: _busy,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              l10n.assistantOwnNote,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextField(
            controller: _name,
            enabled: !_busy,
            maxLength: TextLimits.name,
            buildCounter: nearLimitCounter,
            onChanged: (_) => setState(() {}),
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.assistantOwnName),
              missing: _name.text.trim().isEmpty,
            ),
          ),
          const SizedBox(height: 8),
          Text(l10n.assistantOwnProtocol, style: theme.textTheme.titleSmall),
          RadioGroup<LlmProtocol>(
            groupValue: _protocol,
            onChanged: (protocol) {
              if (!_busy && protocol != null) {
                setState(() => _protocol = protocol);
              }
            },
            child: Column(
              children: [
                for (final protocol in LlmProtocol.values)
                  RadioListTile<LlmProtocol>(
                    contentPadding: EdgeInsets.zero,
                    value: protocol,
                    title: Text(_protocolName(protocol)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _baseUrl,
            enabled: !_busy,
            autocorrect: false,
            keyboardType: TextInputType.url,
            maxLength: TextLimits.address,
            buildCounter: nearLimitCounter,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.assistantOwnBaseUrl,
              hintText: _protocol.defaultBaseUrl,
              helperText: l10n.assistantOwnBaseUrlHelper,
              helperMaxLines: 3,
              errorText: _baseUrlValid ? null : l10n.assistantOwnBaseUrlInvalid,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _model,
            enabled: !_busy,
            autocorrect: false,
            maxLength: TextLimits.phrase,
            buildCounter: nearLimitCounter,
            onChanged: (_) => setState(() {}),
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.assistantOwnModel),
              missing: _model.text.trim().isEmpty,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _key,
            enabled: !_busy,
            autocorrect: false,
            enableSuggestions: false,
            obscureText: true,
            maxLength: TextLimits.reference,
            buildCounter: nearLimitCounter,
            decoration: InputDecoration(
              labelText: l10n.assistantOwnKey,
              helperText: l10n.assistantOwnKeyHelper,
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.assistantOwnImages),
            value: _images,
            onChanged: _busy ? null : (on) => setState(() => _images = on),
          ),
          if (_outcome case final outcome?
              when outcome != OwnAssistantSaved.kept)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                outcome == OwnAssistantSaved.refused
                    ? l10n.assistantOwnRefused
                    : l10n.assistantProblemFailed,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          if (editing != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                icon: const Icon(LucideIcons.trash2),
                label: Text(l10n.assistantOwnRemove),
                onPressed: _busy ? null : () => unawaited(_remove(editing)),
              ),
            ),
        ],
      ),
      footer: FilledButton(
        onPressed: _busy ? null : () => unawaited(_save()),
        child: Text(l10n.assistantOwnSave),
      ),
    );
  }
}
