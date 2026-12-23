import 'package:material_ui/material_ui.dart';

/// The versions of the fields devices changed differently (ADR 0003), one
/// below the other, each with its field's name and a button keeping it:
/// what the card, note and step editors show of a conflict, below their own
/// words for it. Each editor names its fields (`nameOf`) and shows its
/// kinds of value (`show`).
class const ConflictVersions<F>({
  /// The fields still to settle, in order, each with its versions.
  required final Map<F, List<Object?>> versions,
  required final String Function(F field) nameOf,
  required final Widget Function(Object? version) show,

  /// Keeps a version of a field, as the button under it asks.
  required final void Function(F field, Object? version) onKept,
  required final String keepLabel,

  /// Whether each version is outlined (on the editor's own background)
  /// rather than set on the surface (inside a coloured panel).
  final bool outlined = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: field, value: fieldVersions)
            in versions.entries)
          for (final version in fieldVersions)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: outlined ? null : theme.colorScheme.surface,
                  border: outlined
                      ? Border.all(color: theme.colorScheme.outline)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(nameOf(field), style: theme.textTheme.labelLarge),
                      show(version),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => onKept(field, version),
                          child: Text(keepLabel),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
