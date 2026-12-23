import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_frame.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_languages.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/widget/project_archive_actions.dart';
import 'package:halkyone_myrmex_flutter/src/settings/myrmex_settings_cards.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The cog to [SettingsScreen], atop Browse (ADR 0033, D2), with the count of
/// accounts waiting for whoever operates the instance.
class const SettingsButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).settingsTitle,
    // The dot of a failing sync, which the Sync card explains, as Learn's.
    icon: const SyncTroubleBadge(
      child: WaitingAccountsBadge(child: Icon(LucideIcons.settings)),
    ),
    onPressed: () => context.push(MyrmexPaths.settings),
  );
}

/// Settings, over the tabs (ADR 0033, D4), grouped in cards as Learn's and
/// Taygete's: where sync stands; the operator's card for whoever operates the instance; how this device shows the app (appearance, language); Todo's
/// own groups as their settings come (none is shown empty); the account,
/// near the foot (halkyone_app's sections: whose it is on which instance,
/// switching, signing out and deleting it, its password and
/// authenticators) in Todo's words where only Todo can say it; What's new and
/// About Myrmex last; and at the very foot which release this is.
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
                    push: PersonScope.of<MyrmexPerson>(context).push,
                  ),
                  const SizedBox(height: 12),
                  // Accounts waiting for approval, for whoever operates
                  // the instance alone (Halkyon's ADR 0021, D34),
                  // first, as the cog's count leads here.
                  const InstanceOperatorCard(below: 12),
                  // How this device shows the app, its appearance and
                  // language, first of the app's own, as Learn's
                  // (halkyone_app's, ADR 0014's amendment of 4 Nov 2026).
                  const DeviceLookCard(languages: myrmexLanguages),
                  const SizedBox(height: 12),
                  // Todo's own groups (ADR 0033, D4), kept in the person's
                  // sealed settings.
                  const TaskSettingsCard(),
                  const SizedBox(height: 12),
                  const ReminderSettingsCard(),
                  const SizedBox(height: 12),
                  const WeatherSettingsCard(),
                  const SizedBox(height: 12),
                  // Everything exported at once (ADR 0055, D11), and a
                  // project or everything exported in Myrmex read back
                  // beside the person's (ADR 0052, D17).
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(LucideIcons.fileOutput),
                          title: Text(l10n.projectExportAll),
                          subtitle: Text(l10n.projectExportAllHint),
                          onTap: () => unawaited(exportEverything(context)),
                        ),
                        ListTile(
                          leading: const Icon(LucideIcons.fileInput),
                          title: Text(l10n.projectImport),
                          subtitle: Text(l10n.projectImportHint),
                          onTap: () => unawaited(importProject(context)),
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
                              image: myrmexIcon,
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

/// Which release of the app this is, so that a report can name it.
class const _Version() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:version, :build) = MyrmexDependencies.of(context).appVersion;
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
