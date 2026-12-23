import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/today_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/week_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workouts_list.dart';
import 'package:halkyone_taygete_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_taygete_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Home (ADR 0030, D60): today from the Loop ([TodayCard]) and this week
/// ([WeekCard]) over the person's workouts
/// (D24); the cog to Settings.
class const HomeTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final records = PersonScope.of<TaygetePerson>(context).recording != null;
    return TabScreen(
      title: l10n.shellTabHome,
      actions: const [SettingsButton()],
      body: WorkoutsList(
        header: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [TodayCard(), WeekCard()],
              ),
            ),
          ),
        ),
        empty: Center(
          child: EmptyListMessage(
            icon: LucideIcons.activity,
            title: l10n.homeEmptyTitle,
            hint: records ? l10n.homeRecordHint : l10n.homeEmptyHint,
          ),
        ),
      ),
    );
  }
}
