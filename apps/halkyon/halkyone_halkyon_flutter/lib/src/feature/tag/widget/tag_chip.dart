import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A tag as a chip, filled with its colour and labelled in the colour's
/// foreground: the theme's text colours are unreadable on half the palette.
/// Without [onPressed] it only shows the tag.
class const TagChip({
  /// The tag shown.
  required final Tag tag,

  /// What tapping the chip does.
  final VoidCallback? onPressed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = tagColor(tag);
    if (onPressed case final onPressed?) {
      return ActionChip(
        label: Text(tag.name),
        backgroundColor: color.background,
        side: BorderSide.none,
        labelStyle: TextStyle(color: color.foreground),
        onPressed: onPressed,
      );
    }
    return Chip(
      label: Text(tag.name),
      backgroundColor: color.background,
      side: BorderSide.none,
      labelStyle: TextStyle(color: color.foreground),
    );
  }
}

/// A chip toggling a tag: filled with its colour while selected, and
/// outlined in it otherwise, so a long list still reads as these tags.
class const SelectableTagChip({
  /// The tag toggled.
  required final Tag tag,

  /// Whether it is selected.
  required final bool selected,

  /// Whether only some of what it is for have it: a dash before its name.
  final bool some = false,

  /// Called when it is toggled; null disables it.
  required final ValueChanged<bool>? onSelected,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = tagColor(tag);
    return FilterChip(
      avatar: some
          ? Icon(LucideIcons.minus, size: 16, color: color.background)
          : null,
      label: Text(tag.name),
      selected: selected,
      onSelected: onSelected,
      // The fill says it is selected; a check mark as well would crowd
      // short names.
      showCheckmark: false,
      selectedColor: color.background,
      side: selected ? null : BorderSide(color: color.background),
      labelStyle: TextStyle(
        color: selected
            ? color.foreground
            : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// A tag as a small label, for lists where a chip would be too big.
class const TagLabel({required final Tag tag, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = tagColor(tag);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 120),
        child: CutText(
          tag.name,
          maxLines: 1,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: color.foreground),
        ),
      ),
    );
  }
}

/// How faint a tag shows where it is listed while cards being studied leave
/// it out (the tags made for Jellyfin, when the settings hide them).
const hiddenTagOpacity = 0.45;

/// [tag]'s colour; the default one for a colour only a newer app version
/// knows.
PaletteColor tagColor(Tag tag) =>
    PaletteColor.byName(tag.colorName) ??
    PaletteColor.byName(defaultTagColorName)!;
