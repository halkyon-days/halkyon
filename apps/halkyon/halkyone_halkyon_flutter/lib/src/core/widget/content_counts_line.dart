import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One kind of content and how much of it there is: `count` is null while
/// unknown; `label` words it ("1 flashcard", "52 flashcards"), usually a
/// plural message from the app's localizations.
typedef ContentCount = ({int? count, String Function(int count) label});

/// What something holds, on one line: "3 studysets • 52 flashcards". Counts
/// that are unknown or zero are left out; with none left, [placeholder]
/// shows instead.
class const ContentCountsLine({
  /// The counts, in the order they show.
  required final List<ContentCount> counts,

  /// Shown when nothing is counted; nothing shows while it is empty.
  final String placeholder = '',

  /// Between two counts.
  final String separator = ' • ',
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = [
      for (final (:count, :label) in counts)
        if (count != null && count > 0) label(count),
    ];
    return CutText(
      parts.isEmpty ? placeholder : parts.join(separator),
      maxLines: 1,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
