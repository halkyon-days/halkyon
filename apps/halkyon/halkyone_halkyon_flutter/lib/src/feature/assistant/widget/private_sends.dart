import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Whether [choice] may be sent what a question within [scope] sends of
/// private studysets (ADR 0021, D9, D17): at once where nothing private
/// goes, where it runs on this machine, or where the person agreed for each
/// of them already; else once they agree to the warning, which names the
/// provider's host and links its terms, and is kept in their settings, so
/// it is asked once per studyset and assistant. False where they don't
/// agree.
Future<bool> confirmPrivateSends(
  BuildContext context, {
  required AssistantChoice choice,
  required AssistantScope scope,
}) async {
  if (choice case PersonalAssistant(:final assistant)
      when _onThisMachine(assistant)) {
    return true;
  }
  final person = PersonDependencies.of(context);
  final instance = AppScope.of(context).serverName;
  final key = assistantRefOf(choice).key;
  final sent = await person.assistantLookups.privateSent(scope);
  if (sent.isEmpty) {
    return true;
  }
  final settings = await person.settings.read();
  final asked = [
    for (final studyset in sent)
      if (!settings.agreedToSend(studyset.id, key)) studyset,
  ];
  if (asked.isEmpty) {
    return true;
  }
  if (!context.mounted) {
    return false;
  }
  final agreed =
      await showDialog<bool>(
        context: context,
        builder: (context) => _PrivateSendDialog(
          choice: choice,
          instance: instance,
          studysets: asked,
        ),
      ) ??
      false;
  if (!agreed) {
    return false;
  }
  try {
    await person.settings.update(
      (settings) => settings.withPrivateAgreements([
        for (final studyset in asked) studyset.id,
      ], key),
    );
  } on OwnAssistantRefused {
    // Settings this device can't seal keep nothing new; this question goes
    // as agreed, and the next asks again.
  }
  return true;
}

/// Whether [assistant] runs on this machine; one whose address won't do
/// fails before anything is sent, so it counts as elsewhere.
bool _onThisMachine(OwnAssistant assistant) {
  try {
    return assistant.onThisMachine;
  } on FormatException {
    return false;
  }
}

/// The warning of D9: which private [studysets] would go to [choice],
/// where to, under whose terms, and that it is asked once.
class const _PrivateSendDialog({
  required final AssistantChoice choice,
  required final String instance,
  required final List<Studyset> studysets,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = studysets.length;
    final host = choice.host;
    final terms = providerTermsOf(host);
    return AlertDialog(
      icon: const Icon(LucideIcons.shieldAlert),
      title: Text(l10n.assistantPrivateTitle(count, choice.name)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final studyset in studysets)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.lock,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: CutText(
                        studyset.content.title,
                        maxLines: 1,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(switch (choice) {
              GrantedAssistant() => l10n.assistantPrivateGranted(
                count,
                choice.name,
                instance,
                host,
              ),
              PersonalAssistant() => l10n.assistantPrivateOwn(
                count,
                choice.name,
                host,
              ),
            }),
            const SizedBox(height: 12),
            Text(l10n.assistantPrivateOnce),
            if (terms != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const Icon(LucideIcons.externalLink, size: 16),
                  label: Text(l10n.assistantPrivateTerms),
                  onPressed: () => unawaited(
                    launchUrl(terms, mode: LaunchMode.externalApplication),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.assistantPrivateSend),
        ),
      ],
    );
  }
}

/// The assistants the person agreed may be sent [studyset]'s content, as
/// its privacy dialog lists them (D17): those of the studyset it is private
/// by, each with Take back; and whether what is written in it is checked
/// for spelling and grammar (ADR 0024), the answer taken back likewise, so
/// it is asked again. Nothing while neither was answered.
class const PrivateAgreements({
  required final Studyset studyset,
  super.key,
}) extends StatefulWidget {
  @override
  State<PrivateAgreements> createState() => _PrivateAgreementsState();
}

class _PrivateAgreementsState() extends State<PrivateAgreements> {
  late final _person = PersonDependencies.of(context);
  late final _settings = _person.settings.watch();

  /// The studyset [PrivateAgreements.studyset] is private by.
  late final Future<String?> _top = _person.studysets.all().then(
    (all) => privateTopOf(widget.studyset.id, all),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final assistants = context.watch<AssistantsCubit>().state;
    return FutureBuilder<String?>(
      future: _top,
      builder: (context, top) => StreamBuilder<PersonSettings>(
        stream: _settings,
        builder: (context, settings) {
          final id = top.data;
          final known = settings.data;
          if (id == null || known == null) {
            return const SizedBox.shrink();
          }
          // The checks are agreed to as an assistant is, and shown apart.
          final agreed = {...known.privateAgreementsOf(id)}
            ..remove(grammarAgreementKey);
          final grammar = known.grammarAnswerOf(id);
          if (agreed.isEmpty && grammar == null) {
            return const SizedBox.shrink();
          }
          final choices = assistantChoicesOf(assistants);
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (agreed.isNotEmpty)
                  Text(
                    l10n.studysetPrivacyAssistants,
                    style: theme.textTheme.titleSmall,
                  ),
                for (final key in agreed.toList()..sort())
                  Row(
                    children: [
                      Icon(
                        key.startsWith('own:')
                            ? LucideIcons.keyRound
                            : LucideIcons.sparkles,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: CutText(
                          choices
                                  .where(
                                    (choice) =>
                                        assistantRefOf(choice).key == key,
                                  )
                                  .firstOrNull
                                  ?.name ??
                              l10n.assistantGone,
                          maxLines: 1,
                        ),
                      ),
                      TextButton(
                        onPressed: () => unawaited(
                          _person.settings.update(
                            (settings) =>
                                settings.withoutPrivateAgreement(id, key),
                          ),
                        ),
                        child: Text(l10n.studysetPrivacyTakeBack),
                      ),
                    ],
                  ),
                if (grammar != null) ...[
                  if (agreed.isNotEmpty) const SizedBox(height: 12),
                  Text(
                    l10n.studysetPrivacyGrammar,
                    style: theme.textTheme.titleSmall,
                  ),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.spellCheck,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          grammar
                              ? l10n.studysetPrivacyGrammarChecked(
                                  AppScope.of(context).serverName,
                                )
                              : l10n.studysetPrivacyGrammarNotChecked,
                        ),
                      ),
                      TextButton(
                        onPressed: () => unawaited(
                          _person.settings.update(
                            (settings) => settings.withoutGrammarAnswer(id),
                          ),
                        ),
                        child: Text(l10n.studysetPrivacyTakeBack),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
