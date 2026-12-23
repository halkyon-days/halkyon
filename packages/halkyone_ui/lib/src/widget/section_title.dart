import 'package:halkyone_ui/src/widget/explained_title.dart';
import 'package:halkyone_ui/src/widget/help_button.dart';
import 'package:material_ui/material_ui.dart';

/// What a `SectionTitle`'s question mark explains: a setting by its `name`,
/// or, without one, the section itself (on a [SectionTitle]).
typedef SectionHelp = ({String? name, String text});

/// A section's heading on a card of settings, small and in the muted
/// colour of every such heading, with one question mark at its end where
/// there is [help], explaining each of the section's settings under its
/// name in one dialog (the developer's, 27 Nov 2026: question marks beside
/// names of every length stood all over the place). For a section's or a
/// setting's title explained alone, [ExplainedTitle].
class const SectionTitle(
  final String title, {
  final List<SectionHelp> help = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    if (help.isEmpty) {
      return text;
    }
    return Row(
      children: [
        Expanded(child: text),
        HelpButton(
          '',
          title: title,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, (:name, :text)) in help.indexed) ...[
                if (index > 0) const SizedBox(height: 16),
                if (name != null) ...[
                  Text(name, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                ],
                Text(text),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
