import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The reading companion's Settings (Halkyon's ADR 0047, D13): where sync
/// stands and the account, switching it or signing out; everything else is
/// the app's.
class const CompanionSettingsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SyncStatusCard(push: PersonDependencies.of(context).push),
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
                AccountTiles(deleteMessage: l10n.settingsDeleteMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
