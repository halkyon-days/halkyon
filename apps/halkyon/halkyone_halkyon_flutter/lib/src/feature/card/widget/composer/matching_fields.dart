import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A matching card's categories and items, each item assigned to one
/// category: plain one-line fields, as the labels are short. Two of each at
/// least; no more categories than items, as each needs one. Its own text is
/// the truth while it shows; give it a key per card.
class const MatchingFields({
  /// The categories and items.
  required final Matching matching,

  /// Called with all of it after every change, blank rows included; an item
  /// not assigned yet has the target -1.
  required final ValueChanged<Matching> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<MatchingFields> createState() => _MatchingFieldsState();
}

class _MatchingFieldsState() extends State<MatchingFields> {
  late final _targets = [
    for (final target in _atLeastTwo(widget.matching.targets))
      TextEditingController(text: target),
  ];
  late final _items = [
    for (final item in _atLeastTwo(widget.matching.items.map((i) => i.text)))
      TextEditingController(text: item),
  ];
  late final _itemTargets = [
    for (final item in widget.matching.items) item.target,
    for (var i = widget.matching.items.length; i < _items.length; i++) -1,
  ];

  static List<String> _atLeastTwo(Iterable<String> texts) => [
    ...texts,
    for (var i = texts.length; i < 2; i++) '',
  ];

  @override
  void dispose() {
    for (final controller in [..._targets, ..._items]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _emit() => widget.onChanged(
    Matching(
      targets: [for (final target in _targets) target.text],
      items: [
        for (var i = 0; i < _items.length; i++)
          MatchingItem(text: _items[i].text, target: _itemTargets[i]),
      ],
    ),
  );

  void _removeTarget(int index) {
    setState(() {
      _targets.removeAt(index).dispose();
      // Items in it are unassigned; those after it move up one.
      for (var i = 0; i < _itemTargets.length; i++) {
        final target = _itemTargets[i];
        _itemTargets[i] = target == index
            ? -1
            : target > index
            ? target - 1
            : target;
      }
    });
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hintStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    String targetLabel(int t) => _targets[t].text.trim().isEmpty
        ? l10n.matchingCategory(t + 1)
        : _targets[t].text.trim();
    final canAddTarget = _targets.length < _items.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.matchingCategories, style: theme.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(l10n.matchingCategoriesHint, style: hintStyle),
        const SizedBox(height: 8),
        for (final (t, target) in _targets.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    readOnly: StudysetAccess.of(context).viewOnly,
                    maxLength: TextLimits.phrase,
                    buildCounter: nearLimitCounter,
                    controller: target,
                    decoration: InputDecoration(
                      hintText: l10n.matchingCategory(t + 1),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(_emit),
                  ),
                ),
                IconButton(
                  tooltip: _targets.length > 2
                      ? l10n.matchingRemoveCategory
                      : l10n.matchingMinCategories,
                  onPressed: _targets.length > 2
                      ? () => _removeTarget(t)
                      : null,
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: Tooltip(
            message: canAddTarget
                ? l10n.matchingAddCategory
                : l10n.matchingAddCategoryBlocked,
            child: TextButton.icon(
              onPressed: canAddTarget
                  ? () {
                      setState(() => _targets.add(TextEditingController()));
                      _emit();
                    }
                  : null,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.matchingAddCategory),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.matchingItems, style: theme.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(l10n.matchingItemsHint, style: hintStyle),
        const SizedBox(height: 8),
        for (final (i, item) in _items.indexed)
          Padding(
            key: ObjectKey(item),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    readOnly: StudysetAccess.of(context).viewOnly,
                    maxLength: TextLimits.phrase,
                    buildCounter: nearLimitCounter,
                    controller: item,
                    decoration: InputDecoration(
                      hintText: l10n.matchingItem(i + 1),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => _emit(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _itemTargets[i] < _targets.length
                        ? _itemTargets[i]
                        : -1,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: -1,
                        child: Text(l10n.matchingUnassigned),
                      ),
                      for (var t = 0; t < _targets.length; t++)
                        DropdownMenuItem(
                          value: t,
                          child: CutText(
                            targetLabel(t),
                          ),
                        ),
                    ],
                    onChanged: (target) {
                      setState(() => _itemTargets[i] = target ?? -1);
                      _emit();
                    },
                  ),
                ),
                IconButton(
                  tooltip: _items.length > 2
                      ? l10n.matchingRemoveItem
                      : l10n.matchingMinItems,
                  onPressed: _items.length > 2
                      ? () {
                          setState(() {
                            _items.removeAt(i).dispose();
                            _itemTargets.removeAt(i);
                          });
                          _emit();
                        }
                      : null,
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              setState(() {
                _items.add(TextEditingController());
                _itemTargets.add(-1);
              });
              _emit();
            },
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l10n.matchingAddItem),
          ),
        ),
      ],
    );
  }
}
