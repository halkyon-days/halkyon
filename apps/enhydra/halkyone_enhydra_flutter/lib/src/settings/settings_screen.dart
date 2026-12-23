import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_frame.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_languages.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/widget/archive_actions.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/settings/enhydra_settings_cards.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The cog to [SettingsScreen], atop Today and Profile (ADR 0038, D2),
/// with the count of accounts waiting for whoever operates the instance.
class const SettingsButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).settingsTitle,
    // The dot of a failing sync, which the Sync card explains, as Learn's.
    icon: const SyncTroubleBadge(
      child: WaitingAccountsBadge(child: Icon(LucideIcons.settings)),
    ),
    onPressed: () => context.push(EnhydraPaths.settings),
  );
}

/// Settings, over the tabs (ADR 0038, D11), grouped in cards as Learn's and
/// Taygete's: where sync stands; the operator's card for whoever operates the instance; how this device shows the app (appearance, language); Enhydra's
/// own groups (sitting, practice, journal); everything exported and imported
/// (ADR 0075); the account,
/// near the foot (halkyone_app's sections: whose it is on which instance,
/// switching, signing out and deleting it, its password and
/// authenticators) in Enhydra's words where only Enhydra can say it; What's new and
/// About Enhydra last; and at the very foot which release this is.
class const SettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return TopGradient(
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Where sync stands, first, as Learn's: the cog's dot leads
                  // here.
                  SyncStatusCard(
                    push: PersonScope.of<EnhydraPerson>(context).push,
                  ),
                  const SizedBox(height: 12),
                  // Accounts waiting for approval, for whoever operates
                  // the instance alone (Halkyon's ADR 0021, D34),
                  // first, as the cog's count leads here.
                  const InstanceOperatorCard(below: 12),
                  // How this device shows the app, its appearance and
                  // language, first of the app's own, as Learn's
                  // (halkyone_app's, ADR 0014's amendment of 4 Nov 2026).
                  const DeviceLookCard(languages: enhydraLanguages),
                  const SizedBox(height: 12),
                  // Enhydra's own groups (ADR 0038, D11), kept in the
                  // person's sealed settings.
                  const SittingSettingsCard(),
                  const SizedBox(height: 12),
                  const PracticeSettingsCard(),
                  const SizedBox(height: 12),
                  const JournalSettingsCard(),
                  const SizedBox(height: 12),
                  // Everything exported at once, and read back beside what
                  // the person has (ADR 0075, D3, D4), as Myrmex's.
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(LucideIcons.fileOutput),
                          title: Text(l10n.archiveExport),
                          subtitle: Text(l10n.archiveExportHint),
                          onTap: () => unawaited(exportEverything(context)),
                        ),
                        ListTile(
                          leading: const Icon(LucideIcons.fileInput),
                          title: Text(l10n.archiveImport),
                          subtitle: Text(l10n.archiveImportHint),
                          onTap: () => unawaited(importEverything(context)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          child: Text(
                            l10n.accountTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        AccountTiles(deleteMessage: l10n.accountDeleteMessage),
                        // A password and an authenticator, signing in on
                        // other devices and in the instance's other apps
                        // (ADR 0017), the only way in (Halkyon's ADR 0055).
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: AccountSecuritySection(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        // What changed in this version, as shown once after
                        // the update (halkyone_app's, Taygete's ADR 0030, D61).
                        const WhatsNewTile(),
                        // The library's credits and licences, where the
                        // instance has a library (D16).
                        const _LibraryCreditsTile(),
                        ListTile(
                          leading: const Icon(LucideIcons.info),
                          title: Text(l10n.aboutTitle),
                          // halkyone_app's About: the app's name and icon,
                          // the source of what the instance runs, which
                          // both licences ask to offer, and the licence
                          // list.
                          onTap: () => showAppAbout(
                            context,
                            icon: const Image(
                              image: enhydraIcon,
                              width: 48,
                              height: 48,
                            ),
                          ),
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

/// The library's credits and licences, beside About, where the instance has
/// a library (ADR 0038, D16).
class const _LibraryCreditsTile() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final empty = context.select<LibraryCubit, bool>(
      (cubit) => cubit.state.catalogue.isEmpty,
    );
    if (empty) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: const Icon(LucideIcons.scrollText),
      title: Text(AppLocalizations.of(context).libraryCredits),
      onTap: () => context.push(EnhydraPaths.libraryCredits),
    );
  }
}

/// Which release of the app this is, so that a report can name it.
class const _Version() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:version, :build) = EnhydraDependencies.of(context).appVersion;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        AppLocalizations.of(context).settingsVersion(version, '${build ?? ''}'),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
