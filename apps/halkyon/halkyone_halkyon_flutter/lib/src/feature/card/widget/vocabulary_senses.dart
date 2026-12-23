import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/card/model/jmdict_tags.dart';
import 'package:material_ui/material_ui.dart';

/// A word's senses in [style], as dictionaries such as Jisho set them out:
/// each its label, its glosses, and its grammar notes after them (what
/// kind of word, how it is used: "Noun, used as a suffix"), small, grey
/// and slanted, their meaning on hover or a long press; several numbered.
/// A single sense stands in the middle where [centred], as an answer does.
class const VocabularySensesView({
  required final List<VocabularySense> senses,
  required final TextStyle? style,
  final bool centred = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shown = sensesWithGlosses(senses);
    final tagStyle = senseTagStyle(context, style);
    final numbered = shown.length > 1;
    Widget sense(int index, VocabularySense sense) {
      final label = sense.label?.trim() ?? '';
      final tags = sense.tags;
      // One flowing text (decided 2026-11-01): a Wrap of its parts put a
      // note on a line of its own whenever the glosses took two.
      final content = Text.rich(
        TextSpan(
          style: style,
          children: [
            if (label.isNotEmpty) TextSpan(text: '($label) ', style: tagStyle),
            TextSpan(text: glossesOf(sense)),
            for (final (i, code) in tags.indexed) ...[
              const TextSpan(text: ' '),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Tooltip(
                  message: jmdictTag(code).full,
                  // Glued to its own tag, so a line never starts with a comma.
                  child: Text(
                    i == tags.length - 1
                        ? jmdictTag(code).abbr
                        : '${jmdictTag(code).abbr},',
                    style: tagStyle,
                  ),
                ),
              ),
            ],
          ],
        ),
        textAlign: numbered || !centred ? TextAlign.start : TextAlign.center,
      );
      if (!numbered) {
        return content;
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              '${index + 1}.',
              style: style?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(child: content),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, each) in shown.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: i == shown.length - 1 ? 0 : 8),
            child: sense(i, each),
          ),
      ],
    );
  }
}

/// [senses] for a row of a list, cut short where it runs over: each sense
/// on a line of its own, numbered when several, as Jisho lists them
/// (decided 2026-10-13), its glosses, then its grammar notes small, grey
/// and slanted.
TextSpan vocabularySensesSpan(
  BuildContext context,
  List<VocabularySense> senses, {
  required TextStyle? style,
}) {
  final shown = sensesWithGlosses(senses);
  final tagStyle = senseTagStyle(context, style);
  final markerStyle = style?.copyWith(
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );
  return TextSpan(
    style: style,
    children: [
      for (final (i, sense) in shown.indexed) ...[
        if (i > 0) const TextSpan(text: '\n'),
        if (shown.length > 1) TextSpan(text: '${i + 1}. ', style: markerStyle),
        if (sense.label?.trim() case final label? when label.isNotEmpty)
          TextSpan(text: '($label) ', style: tagStyle),
        TextSpan(text: glossesOf(sense)),
        if (sense.tags.isNotEmpty)
          TextSpan(
            text:
                ' ${[for (final code in sense.tags) jmdictTag(code).abbr].join(', ')}',
            style: tagStyle,
          ),
      ],
    ],
  );
}

/// The senses with anything to show.
List<VocabularySense> sensesWithGlosses(List<VocabularySense> senses) => [
  for (final sense in senses)
    if (sense.glosses.any((gloss) => gloss.trim().isNotEmpty)) sense,
];

/// A sense's glosses, one after another.
String glossesOf(VocabularySense sense) => [
  for (final gloss in sense.glosses)
    if (gloss.trim().isNotEmpty) gloss.trim(),
].join('; ');

/// How a sense's grammar notes and label are set beside text in [style]:
/// smaller, slanted, grey.
TextStyle senseTagStyle(BuildContext context, TextStyle? style) =>
    (style ?? const TextStyle()).copyWith(
      fontSize: (style?.fontSize ?? 14) * 0.85,
      fontStyle: FontStyle.italic,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
