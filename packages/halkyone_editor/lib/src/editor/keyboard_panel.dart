import 'package:material_ui/material_ui.dart';

/// An entry of a [KeyboardPanel]: its icon, its name, and what choosing it
/// does.
typedef PanelEntry = ({IconData icon, String name, VoidCallback onChosen});

/// A part of a [KeyboardPanel]: its entries, under their heading where
/// there is one.
typedef PanelSection = ({String? heading, List<PanelEntry> entries});

/// What a phone's format bar opens in the keyboard's place, at its height,
/// as Notion's (Halkyon's ADR 0076, the developer's of 18 Dec 2026): its
/// [sections]' entries two a row, scrolling where they are more than fit.
class const KeyboardPanel({
  required final List<PanelSection> sections,
  required final double height,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ExcludeFocus(
      child: Material(
        color: colors.surfaceContainer,
        child: SizedBox(
          height: height,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              top: 4,
              bottom: 8 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, section) in sections.indexed) ...[
                    if (index > 0 && section.heading == null)
                      Divider(height: 9, color: colors.outlineVariant),
                    if (section.heading case final heading?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Text(
                          heading,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    Wrap(
                      children: [
                        for (final entry in section.entries)
                          SizedBox(
                            width: constraints.maxWidth / 2,
                            child: _Entry(entry: entry),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Entry({required final PanelEntry entry}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: entry.onChosen,
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(entry.icon, size: 20, color: theme.colorScheme.onSurface),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
