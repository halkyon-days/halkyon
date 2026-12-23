import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/theme/palette_color.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A field holding one of the palette's colours: it shows the colour with its
/// name, and opens a grid of all twenty to choose from.
class const PaletteColorPicker({
  /// The colour chosen.
  required final PaletteColor selected,

  /// Called with the colour the person chooses.
  required final ValueChanged<PaletteColor> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<PaletteColorPicker> createState() => _PaletteColorPickerState();
}

class _PaletteColorPickerState() extends State<PaletteColorPicker> {
  final _menu = MenuController();
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = HalkyonUiLocalizations.of(context);
    final name = l10n.paletteColorName(widget.selected.name);
    return MenuAnchor(
      controller: _menu,
      onOpen: () => setState(() => _open = true),
      onClose: () => setState(() => _open = false),
      style: MenuStyle(
        padding: const WidgetStatePropertyAll(EdgeInsets.all(12)),
        backgroundColor: WidgetStatePropertyAll(
          theme.colorScheme.surfaceContainer,
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      menuChildren: [
        _Grid(
          selected: widget.selected,
          onChanged: (color) {
            widget.onChanged(color);
            _menu.close();
          },
        ),
      ],
      builder: (context, menu, _) => Semantics(
        button: true,
        label: l10n.colorPickerLabel(name),
        excludeSemantics: true,
        child: InkWell(
          onTap: () => menu.isOpen ? menu.close() : menu.open(),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              // Like an outlined text field: its outline thickens and takes
              // the primary colour while open.
              border: Border.all(
                color: _open
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
                width: _open ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            padding: EdgeInsets.all(_open ? 11 : 12),
            child: Row(
              children: [
                _Dot(color: widget.selected.background, size: 16),
                const SizedBox(width: 12),
                Expanded(child: Text(name, style: theme.textTheme.bodyMedium)),
                Icon(
                  _open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// All twenty colours, the chosen one ringed in the primary colour.
class const _Grid({
  required final PaletteColor selected,
  required final ValueChanged<PaletteColor> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = HalkyonUiLocalizations.of(context);
    return ConstrainedBox(
      // Five colours a row.
      constraints: const BoxConstraints(maxWidth: 232),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final color in PaletteColor.values)
            Semantics(
              label: l10n.paletteColorName(color.name),
              selected: color == selected,
              button: true,
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => onChanged(color),
                radius: 24,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.background,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color == selected
                          ? theme.colorScheme.primary
                          : color.outline,
                      width: color == selected ? 3 : 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class const _Dot({required final Color color, required final double size})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
