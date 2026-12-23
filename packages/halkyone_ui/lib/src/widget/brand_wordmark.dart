import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// "Halkyon" over the app's [product] word ("Taygete", "Enhydra"), in
/// Halkyon's font, cobalt and copper as the logo has them; or, for an app
/// with a name of its own ([alone]: Halkyon, Myrmex; Halkyon Days' ADR
/// 0045), that name alone in the app's own colour. The logo's own typeface
/// (ITC Avant Garde) isn't free to ship with an app. Screen readers don't
/// hear it: the screen showing it names the app its own way.
class const BrandWordmark({
  /// The app's own word below the brand's.
  required final String product,

  /// Whether [product] is the app's whole name, shown alone in the app's
  /// colour (the theme's primary) without "Halkyon" above it.
  final bool alone = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonUiLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final word = theme.textTheme.displaySmall?.copyWith(
      fontWeight: FontWeight.w800,
      height: 1.05,
      letterSpacing: -0.5,
    );
    if (alone) {
      return ExcludeSemantics(
        // Centred however wide it is laid out, as the two words are by
        // their column.
        child: Text(
          product,
          textAlign: TextAlign.center,
          style: word?.copyWith(color: scheme.primary),
        ),
      );
    }
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.brand, style: word?.copyWith(color: scheme.primary)),
          Text(product, style: word?.copyWith(color: scheme.tertiary)),
        ],
      ),
    );
  }
}
