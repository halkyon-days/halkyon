import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_connect.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Settings' card for Jellyfin: what it is for, what stays private, and
/// the account, or the form to connect one.
class const JellyfinSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            l10n.jellyfinTitle,
            help: [
              (name: null, text: l10n.jellyfinSubtitle),
              (name: null, text: l10n.jellyfinPrivacy),
            ],
          ),
          const SizedBox(height: 8),
          const JellyfinAccountView(),
        ],
      ),
    );
  }
}
