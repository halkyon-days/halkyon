import 'package:material_ui/material_ui.dart';

/// How long what people type into an app's fields may be, by what it is:
/// enough for any real one, short enough to show without breaking a row. A
/// field stops there ([TextField.maxLength]) and counts only near the end
/// ([nearLimitCounter]). Text can still be longer where it came from
/// elsewhere (an older app, an import, another person), so every place that
/// shows it cuts it short as well. A server keeps its own limits where it
/// checks what is sent; an app's fields for those take the server's.
abstract final class TextLimits() {
  /// A name shown in a menu, on a chip or a button: a profile, a tag, a
  /// button's label.
  static const name = 40;

  /// A short line beside a title or above a word: a secondary title, a
  /// reading set above characters.
  static const secondary = 60;

  /// The title of something holding content: a collection, a note, a
  /// document, a video's caption; who holds a licence.
  static const title = 120;

  /// One answer or item: a meaning, an option, a category, a task, an
  /// answer typed.
  static const phrase = 200;

  /// What is searched for.
  static const search = 200;

  /// A part of a citation: its authors, title, publisher, and so on.
  static const reference = 500;

  /// A message to someone: a report's note, a reply, a question asked.
  static const message = 2000;

  /// A web address: a link, a search engine's, an instance's.
  static const address = 2000;

  /// An email address: as long as mail allows one (RFC 5321).
  static const emailAddress = 254;

  /// A longer text typed as one field: a passage with gaps, a formula.
  static const passage = 5000;

  /// Code written as one block: a file's worth.
  static const code = 20000;

  /// The share of a limit from which a field counts its characters.
  static const countFrom = 0.8;
}

/// A text field's counter ([TextField.buildCounter]) that shows only once
/// the text is near its limit, "38 / 40", in the error colour at the limit:
/// a counter under every title would only be noise.
Widget? nearLimitCounter(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) {
  if (maxLength == null || currentLength < maxLength * TextLimits.countFrom) {
    return null;
  }
  final theme = Theme.of(context);
  return Text(
    '$currentLength / $maxLength',
    style: theme.textTheme.bodySmall?.copyWith(
      color: currentLength >= maxLength
          ? theme.colorScheme.error
          : theme.colorScheme.onSurfaceVariant,
    ),
  );
}
