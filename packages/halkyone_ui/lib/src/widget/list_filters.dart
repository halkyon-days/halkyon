import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/widget/adaptive_sheet.dart';
import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:halkyone_ui/src/widget/list_search_bar.dart';
import 'package:material_ui/material_ui.dart';

/// The filters of a list, every list's the same (ADR 0061): a chip each,
/// below its [ListSearchBar], in one row swiped sideways where the width
/// runs out (the developer's, 27 Nov 2026; a further line before).
class const ListFilters({required final List<Widget> children, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          child,
        ],
      ],
    ),
  );
}

/// One filter of a list: its name, or what it is set to while it [narrows]
/// the list, and a tap opening the sheet that sets it.
class const ListFilterChip({
  required final IconData icon,
  required final String label,
  required final VoidCallback onOpen,
  final bool narrows = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FilterChip(
    avatar: Icon(icon, size: 18),
    label: CutText(label, maxLines: 1),
    selected: narrows,
    showCheckmark: false,
    onSelected: (_) => onOpen(),
  );
}

/// What the chip of a filter called [name] says: its name, the one value
/// [chosen], or how many are.
String filterLabel(String name, Set<String> chosen) => switch (chosen.length) {
  0 => name,
  1 => chosen.single,
  final count => '$name ($count)',
};

/// From how many values on a filter's sheet has a search above them.
const _searchFrom = 12;

/// A value a list can be narrowed to, and how many of its rows have it,
/// where that is said.
typedef FilterValue = ({String value, int? count});

/// Opens the sheet of a filter with several [values] to tick, [chosen]
/// ticked; every change applies as it is made ([onChanged]). With many
/// values, a search finds one, and only those in view are built. Each shows
/// as [labelOf] says, where its value isn't how it is read.
Future<void> showFilterValuesSheet(
  BuildContext context, {
  required String title,
  required List<FilterValue> values,
  required Set<String> chosen,
  required ValueChanged<Set<String>> onChanged,
  String Function(String value)? labelOf,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => _ValuesSheet(
    title: title,
    values: values,
    labelOf: labelOf ?? (value) => value,
    chosen: chosen,
    onChanged: onChanged,
  ),
);

class const _ValuesSheet({
  required final String title,
  required final List<FilterValue> values,
  required final String Function(String value) labelOf,
  required final Set<String> chosen,
  required final ValueChanged<Set<String>> onChanged,
}) extends StatefulWidget {
  @override
  State<_ValuesSheet> createState() => _ValuesSheetState();
}

class _ValuesSheetState() extends State<_ValuesSheet> {
  late var _chosen = widget.chosen;
  var _query = '';

  void _set(Set<String> chosen) {
    setState(() => _chosen = chosen);
    widget.onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonUiLocalizations.of(context);
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final each in widget.values)
        if (each.value.toLowerCase().contains(query) ||
            widget.labelOf(each.value).toLowerCase().contains(query))
          each,
    ];
    return SheetScaffold(
      title: widget.title,
      footer: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: _chosen.isEmpty ? null : () => _set(const {}),
          child: Text(l10n.clearFilter),
        ),
      ),
      slivers: [
        if (widget.values.length >= _searchFrom)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListSearchBar(
                hintText: l10n.searchValues,
                onChanged: (text) => setState(() => _query = text),
              ),
            ),
          ),
        SliverList.builder(
          itemCount: shown.length,
          itemBuilder: (context, index) {
            final (:value, :count) = shown[index];
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: CutText(
                widget.labelOf(value),
                maxLines: 2,
              ),
              secondary: count == null
                  ? null
                  : Text(
                      '$count',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
              value: _chosen.contains(value),
              onChanged: (on) => _set(
                on ?? false
                    ? {..._chosen, value}
                    : ({..._chosen}..remove(value)),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Opens the sheet of a filter with one of [choices] to pick, [chosen]
/// picked, each with its label; what is picked applies at once
/// ([onChanged]). With many choices, a search finds one.
Future<void> showFilterChoiceSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required List<(T? value, String label)> choices,
  required T? chosen,
  required ValueChanged<T?> onChanged,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => _ChoiceSheet<T>(
    title: title,
    choices: choices,
    chosen: chosen,
    onChanged: onChanged,
  ),
);

class const _ChoiceSheet<T extends Object>({
  required final String title,
  required final List<(T? value, String label)> choices,
  required final T? chosen,
  required final ValueChanged<T?> onChanged,
}) extends StatefulWidget {
  @override
  State<_ChoiceSheet<T>> createState() => _ChoiceSheetState<T>();
}

class _ChoiceSheetState<T extends Object>() extends State<_ChoiceSheet<T>> {
  /// The place of what is picked: a radio button's value may not be null.
  late var _index = widget.choices.indexWhere(
    (choice) => choice.$1 == widget.chosen,
  );
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    return SheetScaffold(
      title: widget.title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.choices.length >= _searchFrom) ...[
            ListSearchBar(
              hintText: HalkyonUiLocalizations.of(context).searchValues,
              onChanged: (text) => setState(() => _query = text),
            ),
            const SizedBox(height: 8),
          ],
          RadioGroup<int>(
            groupValue: _index,
            onChanged: (index) {
              if (index != null) {
                setState(() => _index = index);
                widget.onChanged(widget.choices[index].$1);
              }
            },
            child: Column(
              children: [
                for (final (index, (_, label)) in widget.choices.indexed)
                  if (label.toLowerCase().contains(query))
                    RadioListTile<int>(
                      contentPadding: EdgeInsets.zero,
                      value: index,
                      title: CutText(
                        label,
                        maxLines: 2,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
