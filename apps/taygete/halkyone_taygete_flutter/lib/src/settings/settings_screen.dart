import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_frame.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_languages.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/widget/archive_actions.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/widget/health_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/widget/loop_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/widget/movement_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/widget/music_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/widget/profile_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The cog to [SettingsScreen], atop Home and Profile as Learn's, with the
/// count of accounts waiting for whoever operates the instance.
class const SettingsButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).settingsTitle,
    // The dot of a failing sync, which the Sync card explains, as Learn's.
    icon: const SyncTroubleBadge(
      child: WaitingAccountsBadge(child: Icon(LucideIcons.settings)),
    ),
    onPressed: () => context.push(TaygetePaths.settings),
  );
}

/// Settings, over the tabs (ADR 0030, D60), grouped in cards as Learn's:
/// where sync stands, with Sync now; the operator's card for whoever operates the instance; how this device shows the app (appearance, language); the training's
/// screens (the body's figures, Health Connect, the Polar Loop, music,
/// those the device has); the account, near the foot (halkyone_app's
/// sections: whose it is on which instance, switching, signing out and
/// deleting it, its password and authenticators) in Taygete's
/// words where only Taygete can say it; About Taygete last; and at the
/// very foot which release this is.
class const SettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final taygete = PersonScope.of<TaygetePerson>(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(text, style: theme.textTheme.titleMedium),
    );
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
                  // Where sync stands, first, as Learn's and Todo's: the
                  // cog's dot leads here.
                  SyncStatusCard(
                    push: PersonScope.of<TaygetePerson>(context).push,
                  ),
                  const SizedBox(height: 12),
                  // Accounts waiting for approval, for whoever operates
                  // the instance alone (Halkyon's ADR 0021, D34),
                  // first, as the cog's count leads here.
                  const InstanceOperatorCard(below: 12),
                  // How this device shows the app, its appearance and
                  // language, first of the app's own, as Learn's
                  // (halkyone_app's, ADR 0014's amendment of 4 Nov 2026).
                  const DeviceLookCard(languages: taygeteLanguages),
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading(l10n.settingsTraining),
                        // The figures of the person's body (D33).
                        ListTile(
                          leading: const Icon(LucideIcons.personStanding),
                          title: Text(l10n.profileTitle),
                          subtitle: Text(l10n.profileHint),
                          onTap: () => openProfileScreen(context),
                        ),
                        // The places trained at and their equipment, with
                        // the plate calculator (ADR 0034, D6).
                        ListTile(
                          leading: const Icon(LucideIcons.dumbbell),
                          title: Text(l10n.equipmentTitle),
                          subtitle: Text(l10n.equipmentHint),
                          onTap: () => openEquipmentScreen(context),
                        ),
                        // Reminders to move and suggested workouts (ADR
                        // 0037), where the phone counts steps for them.
                        if (taygete.movement != null)
                          ListTile(
                            leading: const Icon(LucideIcons.footprints),
                            title: Text(l10n.movementTitle),
                            subtitle: Text(l10n.movementHint),
                            onTap: () => openMovementScreen(context),
                          ),
                        // Health Connect on this phone (D31).
                        if (taygete.health != null)
                          ListTile(
                            leading: const Icon(LucideIcons.heartPulse),
                            title: Text(l10n.healthTitle),
                            subtitle: Text(l10n.healthHint),
                            onTap: () => openHealthScreen(context),
                          ),
                        // The person's Polar Loop on this phone (D34).
                        if (taygete.loop != null)
                          ListTile(
                            leading: const Icon(LucideIcons.watch),
                            title: Text(l10n.loopTitle),
                            subtitle: Text(l10n.loopHint),
                            onTap: () => openLoopScreen(context),
                          ),
                        // Music from Jellyfin on this phone (D47).
                        if (taygete.music != null)
                          ListTile(
                            leading: const Icon(LucideIcons.music),
                            title: Text(l10n.musicTitle),
                            subtitle: Text(l10n.musicHint),
                            onTap: () => openMusicScreen(context),
                          ),
                      ],
                    ),
                  ),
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
                        heading(l10n.accountTitle),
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
                        // the update (halkyone_app's, D61).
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
                              image: taygeteIcon,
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
    final (:version, :build) = TaygeteDependencies.of(context).appVersion;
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
