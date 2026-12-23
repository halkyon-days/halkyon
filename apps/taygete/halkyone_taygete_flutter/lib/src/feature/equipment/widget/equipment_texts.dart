import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// [grams] in kilograms as the person's language writes them, without
/// trailing zeros: 20, 2.5, 1.25.
String kilograms(int grams, String locale) =>
    NumberFormat('0.###', locale).format(grams / 1000);

/// The grams [text] says in kilograms, a comma or a point either way; null
/// for what is no weight above 0.
int? gramsOf(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite || value <= 0) {
    return null;
  }
  return (value * 1000).round();
}

/// The weights [text] lists, in kilograms, by spaces, semicolons or commas
/// between them (a comma followed by a digit with no space is a decimal
/// comma, as in 62,5); null where one isn't a weight.
List<int>? gramsListOf(String text) {
  final parts = text
      .split(RegExp(r'[;\s]+|,(?=\s|$)'))
      .where((part) => part.isNotEmpty)
      .toList();
  final grams = [for (final part in parts) gramsOf(part)];
  return grams.contains(null) || grams.isEmpty
      ? null
      : grams.whereType<int>().toList();
}

extension EquipmentTexts on AppLocalizations {
  /// [item]'s name: its kind's, or the person's own.
  String itemTitle(EquipmentItem item) => switch (item.name) {
    final name? when item.kind == EquipmentKind.own && name.isNotEmpty => name,
    _ => equipmentKind(item.kind.name),
  };

  /// [plates] from the inside out, those of one weight in a row together:
  /// "20 kg + 2 × 10 kg".
  String plateList(List<int> plates, String locale) {
    final runs = <(int, int)>[];
    for (final plate in plates) {
      if (runs.isNotEmpty && runs.last.$1 == plate) {
        runs.last = (plate, runs.last.$2 + 1);
      } else {
        runs.add((plate, 1));
      }
    }
    return [
      for (final (grams, count) in runs)
        if (count == 1)
          weightKg(kilograms(grams, locale))
        else
          weightCount(count, kilograms(grams, locale)),
    ].join(' + ');
  }

  /// What [item] holds, in a line: its own weight, how many, its weights.
  String itemSummary(EquipmentItem item, String locale) => [
    if (item.kind.byWeight)
      for (final grams
          in item.weights.keys.toList()..sort((a, b) => b.compareTo(a)))
        weightCount(item.weights[grams]!, kilograms(grams, locale))
    else ...[
      if (item.count > 1) '${item.count} ×',
      if (item.grams case final grams? when item.kind.weighs)
        switch (item.gramsUpTo) {
          final upTo? => weightRangeKg(
            kilograms(grams, locale),
            kilograms(upTo, locale),
          ),
          null => weightKg(kilograms(grams, locale)),
        },
    ],
  ].join(item.kind.byWeight ? ', ' : ' ');
}

/// The icon of [kind]'s equipment.
IconData equipmentIcon(EquipmentKind kind) => switch (kind) {
  EquipmentKind.barbell ||
  EquipmentKind.ezBar ||
  EquipmentKind.trapBar => LucideIcons.dumbbell,
  EquipmentKind.dumbbellHandle ||
  EquipmentKind.fixedDumbbells => LucideIcons.dumbbell,
  EquipmentKind.plates => LucideIcons.disc,
  EquipmentKind.kettlebells => LucideIcons.weight,
  EquipmentKind.weightVest => LucideIcons.shirt,
  EquipmentKind.bench => LucideIcons.armchair,
  EquipmentKind.rack => LucideIcons.columns3,
  EquipmentKind.pullUpBar || EquipmentKind.dipBars => LucideIcons.grip,
  EquipmentKind.cableMachine => LucideIcons.cable,
  EquipmentKind.bands => LucideIcons.infinity,
  EquipmentKind.own => LucideIcons.package,
};
