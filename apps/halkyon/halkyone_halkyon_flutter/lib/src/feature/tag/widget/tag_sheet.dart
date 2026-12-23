import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Creates a tag's content, starting from [initialName], or edits
/// [initial]'s: its name and colour. Completes with the content once the
/// person saves, or with null when they close the sheet.
///
/// Names compare as tags do, against [tagging]: a new tag can't take a name
/// that exists, and an edited one taking another's name says that saving
/// merges the two.
Future<TagContent?> showTagSheet(
  BuildContext context, {
  required Tagging tagging,
  Tag? initial,
  String initialName = '',
}) => showAdaptiveSheet<TagContent>(
  context,
  builder: (context) =>
      _TagSheet(tagging: tagging, initial: initial, initialName: initialName),
);

class const _TagSheet({
  required final Tagging tagging,
  required final Tag? initial,
  required final String initialName,
}) extends StatefulWidget {
  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState() extends State<_TagSheet> {
  late final _name = TextEditingController(
    text: widget.initial?.name ?? widget.initialName,
  );
  late var _color = switch (widget.initial) {
    final initial? => tagColor(initial),
    null => PaletteColor.byName(defaultTagColorName)!,
  };

  @override
  void initState() {
    super.initState();
    // The button and the hint below the name follow it.
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The tag that has the typed name already, other than the one edited.
  Tag? get _namesake => switch (widget.tagging.named(_name.text)) {
    final namesake? when namesake.id != widget.initial?.id => namesake,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final creating = widget.initial == null;
    final namesake = _namesake;
    final blank = tidyTagName(_name.text).isEmpty;
    return SheetScaffold(
      title: creating ? l10n.tagSheetCreateTitle : l10n.tagSheetEditTitle,
      footer: FilledButton(
        onPressed: blank || (creating && namesake != null)
            ? null
            : () => Navigator.of(
                context,
              ).pop((name: _name.text, colorName: _color.name)),
        child: Text(creating ? l10n.tagSheetCreate : l10n.tagSheetSave),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          TextField(
            maxLength: TextLimits.name,
            buildCounter: nearLimitCounter,
            // No keyboard popping up as the sheet opens: the person taps the
            // field when ready.
            controller: _name,
            decoration: requiredDecoration(
              context,
              InputDecoration(
                labelText: l10n.tagSheetNameLabel,
                border: const OutlineInputBorder(),
                helperText: namesake != null && !creating
                    ? l10n.tagSheetNameMerges(namesake.name)
                    : l10n.tagSheetNameHelper,
                helperMaxLines: 2,
                errorText: namesake != null && creating
                    ? l10n.tagSheetNameExists(namesake.name)
                    : null,
              ),
              missing: _name.text.trim().isEmpty,
            ),
          ),
          const SizedBox(height: 24),
          Text(l10n.tagSheetColor, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          PaletteColorPicker(
            selected: _color,
            onChanged: (color) => setState(() => _color = color),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
