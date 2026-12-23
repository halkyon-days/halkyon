import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the item sheet ended with.
sealed class ItemSheetResult();

/// The item as changed, or as it was where nothing changed.
final class const ItemEdited(final EquipmentItem item)
    implements ItemSheetResult;

/// The item taken off the place.
final class const ItemRemoved() implements ItemSheetResult;

/// Changes [item] on a sheet (ADR 0034, D2): the person's own's name; how
/// many; a loadable one's own weight; a weight vest's, up to how much it
/// adjusts; the weights of what is counted by weight, each with how many. Null where it was left; [added] for an item
/// not on the place yet, which has nothing to remove.
Future<ItemSheetResult?> showItemSheet(
  BuildContext context,
  EquipmentItem item, {
  bool added = false,
}) => showAdaptiveSheet<ItemSheetResult>(
  context,
  builder: (context) => _ItemSheet(item, added: added),
);

class const _ItemSheet(final EquipmentItem item, {required final bool added})
    extends StatefulWidget {
  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

/// A weight being written: its kilograms and how many.
final class _Weight(String kilograms, int count) {
  final field = TextEditingController(text: kilograms);
  int count = count;
}

class _ItemSheetState() extends State<_ItemSheet> {
  late var _count = widget.item.count;
  late final _name = TextEditingController(text: widget.item.name ?? '');
  late final _grams = TextEditingController();
  late final _gramsUpTo = TextEditingController();
  final _weights = <_Weight>[];
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    final locale = Localizations.localeOf(context).toString();
    if (widget.item.grams case final grams?) {
      _grams.text = kilograms(grams, locale);
    }
    if (widget.item.gramsUpTo case final upTo?) {
      _gramsUpTo.text = kilograms(upTo, locale);
    }
    final weights = widget.item.weights.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    _weights.addAll([
      for (final grams in weights)
        _Weight(kilograms(grams, locale), widget.item.weights[grams]!),
    ]);
  }

  @override
  void dispose() {
    _name.dispose();
    _grams.dispose();
    _gramsUpTo.dispose();
    for (final weight in _weights) {
      weight.field.dispose();
    }
    super.dispose();
  }

  EquipmentKind get _kind => widget.item.kind;

  bool get _vest => _kind == EquipmentKind.weightVest;

  /// Whether the vest's upper weight is empty (one weight) or above its
  /// weight.
  bool get _upToValid {
    if (_gramsUpTo.text.trim().isEmpty) {
      return true;
    }
    final (from, upTo) = (gramsOf(_grams.text), gramsOf(_gramsUpTo.text));
    return upTo != null && (from == null || upTo > from);
  }

  /// The item as written; null while something isn't valid.
  EquipmentItem? get _item {
    final grams = _kind.weighs ? gramsOf(_grams.text) : null;
    if (_kind.weighs && grams == null || _vest && !_upToValid) {
      return null;
    }
    final weights = <int, int>{};
    for (final weight in _weights) {
      final grams = gramsOf(weight.field.text);
      if (grams == null) {
        return null;
      }
      weights[grams] = (weights[grams] ?? 0) + weight.count;
    }
    final name = _name.text.trim();
    if (_kind == EquipmentKind.own && name.isEmpty) {
      return null;
    }
    return EquipmentItem(
      kind: _kind,
      name: _kind == EquipmentKind.own ? name : null,
      count: _kind.byWeight ? 1 : _count,
      grams: grams,
      gramsUpTo: _vest ? gramsOf(_gramsUpTo.text) : null,
      weights: weights,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = _item;
    final kgFormatter = FilteringTextInputFormatter.allow(RegExp('[0-9.,]'));
    return SheetScaffold(
      title: l10n.itemTitle(widget.item),
      body: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_kind == EquipmentKind.own) ...[
              TextField(
                controller: _name,
                maxLength: TextLimits.name,
                buildCounter: nearLimitCounter,
                textCapitalization: TextCapitalization.sentences,
                decoration: requiredDecoration(
                  context,
                  InputDecoration(labelText: l10n.itemName),
                  missing: _name.text.trim().isEmpty,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
            ],
            if (!_kind.byWeight && !_vest)
              Row(
                children: [
                  Expanded(child: Text(l10n.itemHowMany)),
                  SizedBox(
                    width: 156,
                    child: CountStepper(
                      value: '$_count',
                      onFewer: _count > 1
                          ? () => setState(() => _count--)
                          : null,
                      onMore: () => setState(() => _count++),
                      onTyped: (count) => setState(() => _count = count),
                    ),
                  ),
                ],
              ),
            if (_kind.weighs) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _grams,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [kgFormatter],
                decoration: InputDecoration(
                  labelText: _vest ? l10n.itemVestWeight : l10n.itemOwnWeight,
                  suffixText: 'kg',
                  errorText: gramsOf(_grams.text) == null
                      ? l10n.itemWeightInvalid
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (_vest) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _gramsUpTo,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [kgFormatter],
                decoration: InputDecoration(
                  labelText: l10n.itemVestUpTo,
                  helperText: l10n.itemVestUpToHint,
                  suffixText: 'kg',
                  errorText: _upToValid ? null : l10n.itemVestUpToInvalid,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (_kind.byWeight) ...[
              Text(
                l10n.itemWeights,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              for (final (index, weight) in _weights.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: weight.field,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [kgFormatter],
                          decoration: InputDecoration(
                            suffixText: 'kg',
                            isDense: true,
                            errorText: gramsOf(weight.field.text) == null
                                ? l10n.itemWeightInvalid
                                : null,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 156,
                        child: CountStepper(
                          value: '${weight.count}',
                          suffix: ' ×',
                          onFewer: weight.count > 1
                              ? () => setState(() => weight.count--)
                              : null,
                          onMore: () => setState(() => weight.count++),
                          onTyped: (count) =>
                              setState(() => weight.count = count),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.itemRemove,
                        icon: const Icon(LucideIcons.x),
                        onPressed: () => setState(() {
                          _weights.removeAt(index).field.dispose();
                        }),
                      ),
                    ],
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => setState(() => _weights.add(_Weight('', 2))),
                  icon: const Icon(LucideIcons.plus),
                  label: Text(l10n.itemAddWeight),
                ),
              ),
            ],
          ],
        ),
      ),
      footer: Row(
        children: [
          if (!widget.added)
            TextButton.icon(
              onPressed: () => Navigator.of(context).pop(const ItemRemoved()),
              icon: const Icon(LucideIcons.trash2),
              label: Text(l10n.itemRemove),
            ),
          const Spacer(),
          FilledButton(
            onPressed: item == null
                ? null
                : () => Navigator.of(context).pop(ItemEdited(item)),
            child: Text(l10n.itemDone),
          ),
        ],
      ),
    );
  }
}
