import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/days_list.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plans_list.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/widget/body_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_plans_section.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/widget/weight_card.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/progress_cards.dart';
import 'package:halkyone_taygete_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Profile (ADR 0030, D60): every Halkyon app's ([HalkyonProfile], decided
/// 2026-11-02), the person's own tab first (their account, how they sign
/// in, their public profile), then Taygete's in tabs under the title: Progress, with *Your body* ([BodyCard]), the last 12 weeks
/// ([WeeksCard]) and this year ([YearCard]); the person's days from the
/// Loop (D37); and, where the device doesn't record and so has no Record
/// tab, the strength plans with their sessions (ADR 0035, D8) and the
/// interval plans (D42). The cog leads to Settings.
class const ProfileTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final records = PersonScope.of<TaygetePerson>(context).recording != null;
    return HalkyonProfile(
      actions: const [SettingsButton()],
      tabs: [
        ScreenTab(label: l10n.profileTabProgress, body: const _Progress()),
        ScreenTab(label: l10n.homeDays, body: const DaysList()),
        if (!records)
          ScreenTab(
            label: l10n.homePlans,
            body: PlansList(
              header: _StrengthPlans(heading: l10n.recordPlansHeading),
            ),
          ),
      ],
    );
  }
}

/// Profile's cards, one under the other, as wide as readable text.
class const _Progress() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
      child: ListView(
        // Room at the end for the navigation bar and its fade at the foot.
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          12 + FlushNavigationBar.coverOf(context),
        ),
        children: const [
          BodyCard(),
          SizedBox(height: 12),
          WeightCard(),
          SizedBox(height: 12),
          WeeksCard(),
          SizedBox(height: 12),
          YearCard(),
        ],
      ),
    ),
  );
}

/// Strength's card and plans above the interval plans' [heading], where
/// the device doesn't record (ADR 0035, D8).
class const _StrengthPlans({required final String heading})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StrengthCard(),
              const StrengthPlansSection(),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                child: Text(
                  heading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
