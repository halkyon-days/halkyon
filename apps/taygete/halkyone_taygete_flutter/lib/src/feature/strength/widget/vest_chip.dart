import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Offers [vest] at a set of the body (ADR 0034, D7): tapped, [onWear]
/// gets its weight, an adjustable one's lightest, to change if it's set
/// heavier.
class const VestChip({
  required final EquipmentItem vest,
  required final void Function(int grams) onWear,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ActionChip(
        avatar: const Icon(LucideIcons.shirt, size: 18),
        label: Text(
          l10n.strengthWearVest(
            l10n.itemTitle(vest),
            l10n.itemSummary(vest, locale),
          ),
        ),
        onPressed: switch (vest.grams) {
          final grams? => () => onWear(grams),
          null => null,
        },
      ),
    );
  }
}
