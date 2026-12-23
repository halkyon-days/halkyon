import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/about/widget/about.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/settings_own_assistants.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_settings_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/device_dictionary_widgets.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/widget/export_library.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_settings_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_profiles_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/practice_link_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/bloc/path_view_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/bloc/privacy_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/widget/citation_settings_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/widget/device_settings_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/path_view_choice.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Settings, over the tabs: where sync stands, how this device shows the app,
/// whether it checks writing, whether it searches the web, the account (signing out, deleting it), what
/// Halkyon is, and at the bottom which release this is.
class const SettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return TopGradient(
      color: Brand.primary,
      background: theme.colorScheme.surfaceContainerLow,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(l10n.settingsTitle),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            // Built whole, not as it scrolls into view (decided
            // 2026-10-25): a card built anew on the way back up asks again
            // for what it shows (the dictionaries the instance offers, the
            // Jellyfin server it suggests) and grows once answered, which
            // pushed everything on the screen down. Settings is short.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SyncStatusCard(push: PersonDependencies.of(context).push),
                  const SizedBox(height: 12),
                  // For whoever operates the instance alone (ADR 0021,
                  // D34): what the cogs' count leads to, so it comes first
                  // after the Sync card their dot leads to.
                  const InstanceOperatorCard(below: 12),
                  const DeviceSettingsCard(),
                  const SizedBox(height: 12),
                  const CitationSettingsCard(),
                  const SizedBox(height: 12),
                  const _StudyCard(),
                  const SizedBox(height: 12),
                  const _WritingCard(),
                  const SizedBox(height: 12),
                  const PracticeLinkCard(below: 12),
                  const AssistantSettingsCard(),
                  const SizedBox(height: 12),
                  // The operator's assistants and the person's own (ADR
                  // 0021), beside the web search they are to answer in;
                  // nothing where none is offered or allowed.
                  AssistantsCard(
                    ownAssistants: SettingsOwnAssistants(
                      PersonDependencies.of(context).settings,
                    ),
                    below: 12,
                  ),
                  const JellyfinSettingsCard(),
                  const SizedBox(height: 12),
                  const DeviceDictionarySettingsCard(),
                  const _PrivacyCard(),
                  const SizedBox(height: 12),
                  const _BackupCard(),
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            l10n.settingsAccount,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        // Which account, on which instance (decided
                        // 2026-10-16), switching, signing out and deleting it:
                        // halkyone_app's, in Learn's words where only Learn can
                        // say it.
                        AccountTiles(deleteMessage: l10n.settingsDeleteMessage),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        // What changed in this version, as shown once after
                        // the update (halkyone_app's).
                        const WhatsNewTile(),
                        ListTile(
                          leading: const Icon(LucideIcons.info),
                          title: Text(l10n.settingsAbout),
                          onTap: () => showAbout(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _Version(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which release of the app this is, so that a report can name it.
class const _Version() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final version = Dependencies.of(context).appVersion;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        AppLocalizations.of(
          context,
        ).settingsVersion(version.version, version.build),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// What the person shares of their learning: whether it counts in Explore's
/// "learn this here", which nobody does unless they choose to.
class const _PrivacyCard() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocProvider(
      create: (context) =>
          PrivacySettingsBloc(PersonDependencies.of(context).settings)
            ..add(const PrivacySettingsEventStarted()),
      child: BlocBuilder<PrivacySettingsBloc, bool?>(
        builder: (context, counted) => SectionCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                l10n.settingsPrivacy,
                help: [
                  (
                    name: l10n.settingsCountLearning,
                    text: l10n.settingsCountLearningSubtitle,
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsCountLearning),
                value: counted ?? false,
                onChanged: counted == null
                    ? null
                    : (on) => context.read<PrivacySettingsBloc>().add(
                        PrivacySettingsEventCountingChosen(on),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole library exported as one archive, which the Library's Import
/// takes back (ADR 0055, D11).
class const _BackupCard() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(l10n.settingsBackup),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.archive),
            title: Text(l10n.libraryExportTitle),
            subtitle: Text(l10n.settingsExportLibrarySubtitle),
            onTap: () => exportLibrary(context),
          ),
        ],
      ),
    );
  }
}

/// How studying goes: the Pomodoro profiles, whether a session shows the
/// timer on this device, and how the person's learning paths show.
class const _StudyCard() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            l10n.settingsStudy,
            help: [
              (
                name: l10n.settingsStudyPomodoroTitle,
                text: l10n.settingsStudyPomodoroSubtitle,
              ),
              (name: l10n.settingsPathView, text: l10n.settingsPathViewHelp),
            ],
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.timer),
            title: Text(l10n.pomodoroProfiles),
            onTap: () => showPomodoroProfilesSheet(context),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsStudyPomodoroTitle),
            value: context.select<DeviceSettingsBloc, bool>(
              (bloc) => bloc.state.pomodoroWhileStudying,
            ),
            onChanged: (shown) => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventPomodoroWhileStudyingChosen(shown),
            ),
          ),
          BlocProvider(
            create: (context) =>
                PathViewBloc(PersonDependencies.of(context).settings)
                  ..add(const PathViewEventStarted()),
            child: BlocBuilder<PathViewBloc, PathView?>(
              builder: (context, view) => PathViewChoice(
                view: view,
                onChosen: (view) => context.read<PathViewBloc>().add(
                  PathViewEventChosen(view),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How writing goes on this device: whether the editors check spelling and
/// grammar as the person writes (ADR 0024), and, where the instance checks
/// none, that nothing comes of it until it does.
class const _WritingCard() extends StatefulWidget {
  @override
  State<_WritingCard> createState() => _WritingCardState();
}

class _WritingCardState() extends State<_WritingCard> {
  late final _grammar = PersonDependencies.of(context).grammar;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_grammar.look());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            l10n.settingsWriting,
            help: [
              (
                name: l10n.settingsGrammarTitle,
                text: l10n.settingsGrammarSubtitle,
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsGrammarTitle),
            value: context.select<DeviceSettingsBloc, bool>(
              (bloc) => bloc.state.checkGrammar,
            ),
            onChanged: (on) => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventCheckGrammarChosen(on),
            ),
          ),
          ValueListenableBuilder<Set<String>?>(
            valueListenable: _grammar.languages,
            builder: (context, languages, _) => switch (languages) {
              // Said only once the instance said so.
              final none? when none.isEmpty => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.info,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.settingsGrammarUnavailable,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }
}
