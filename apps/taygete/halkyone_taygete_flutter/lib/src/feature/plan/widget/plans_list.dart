import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/bloc/plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_templates.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's interval plans as home lists them (ADR 0030, D42): by name,
/// each with its steps, time and distance; a new one made from nothing or
/// from a template; [header], where given, above them.
class const PlansList({final Widget? header, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<PlansCubit, PlansState>(
      builder: (context, state) {
        if (!state.loaded) {
          return const Center(child: AppLoadingIndicator());
        }
        final plans = state.visible;
        return ListView(
          // Room for the screen's button, and for what floats over the foot
          // (the navigation bar on a phone), the body's bottom padding.
          padding: EdgeInsets.only(
            bottom: 88 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ?header,
            for (final row in [
              ListTile(
                leading: const Icon(LucideIcons.plus),
                title: Text(l10n.plansNew),
                onTap: () => _new(context),
              ),
              if (plans.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: EmptyListMessage(
                    icon: LucideIcons.listOrdered,
                    title: l10n.plansEmptyTitle,
                    hint: l10n.plansEmptyHint,
                  ),
                ),
              for (final plan in plans)
                switch (plan.content) {
                  final content? => ListTile(
                    leading: const Icon(LucideIcons.listOrdered),
                    title: Text(content.name),
                    subtitle: Text(planSummary(l10n, locale, content)),
                    onTap: () => openPlanScreen(context, content, id: plan.id),
                  ),
                  null => ListTile(
                    leading: const Icon(LucideIcons.lock),
                    title: Text(l10n.planLocked),
                  ),
                },
            ])
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: row,
                ),
              ),
          ],
        );
      },
    );
  }

  /// Asks what the new plan starts from, then opens it.
  Future<void> _new(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final start = await showAdaptiveSheet<PlanContent>(
      context,
      builder: (context) => SheetScaffold(
        title: l10n.plansNew,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.file),
              title: Text(l10n.plansNewEmpty),
              onTap: () => Navigator.of(
                context,
              ).pop(const PlanContent(name: '', blocks: [])),
            ),
            for (final template in planTemplates(l10n))
              ListTile(
                leading: const Icon(LucideIcons.listOrdered),
                title: Text(template.name),
                subtitle: Text(planSummary(l10n, locale, template)),
                onTap: () => Navigator.of(context).pop(template),
              ),
          ],
        ),
      ),
    );
    if (start != null && context.mounted) {
      await openPlanScreen(context, start);
    }
  }
}
