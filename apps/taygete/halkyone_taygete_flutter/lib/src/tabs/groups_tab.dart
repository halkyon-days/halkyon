import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Groups (ADR 0030, D60): training with others, to come; until then, what
/// it will be.
class const GroupsTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabScreen(
      title: l10n.shellTabGroups,
      body: Center(
        child: EmptyListMessage(
          icon: LucideIcons.users,
          title: l10n.groupsLaterTitle,
          hint: l10n.groupsLaterHint,
        ),
      ),
    );
  }
}
