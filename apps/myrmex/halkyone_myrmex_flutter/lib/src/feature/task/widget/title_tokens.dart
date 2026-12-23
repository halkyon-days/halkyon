import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/location_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_parser.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_words.dart';
import 'package:material_ui/material_ui.dart';

/// What a task's title says (ADR 0033, D15), read as quick add reads it:
/// the [text] typed, its tokens [kept] as text left as they are.
ParsedTask parseTitle(
  BuildContext context,
  MyrmexState state,
  String text, {
  List<QuickAddRange> kept = const [],
}) => parseQuickAdd(
  text,
  now: clock.now(),
  words: QuickAddWords.forLanguage(
    Localizations.localeOf(context).languageCode,
  ),
  projects: titleProjects(AppLocalizations.of(context), state),
  labels: titleLabels(state),
  locations: titlePlaces(state),
  ignored: kept,
);

/// The projects by the names `#` takes, the Inbox by its name in the
/// app's language and in English.
List<NamedId> titleProjects(AppLocalizations l10n, MyrmexState state) => [
  for (final project in state.projects)
    if (project.inbox) ...[
      (id: project.id, name: l10n.shellTabInbox),
      if (l10n.shellTabInbox != 'Inbox') (id: project.id, name: 'Inbox'),
    ] else if (project.content case final content?)
      (id: project.id, name: content.name),
];

List<NamedId> titleLabels(MyrmexState state) => [
  for (final label in state.labels)
    if (label.content case final content?) (id: label.id, name: content.name),
];

/// The recent places by the names `+` takes (D32), each by its place.
List<NamedId> titlePlaces(MyrmexState state) => [
  for (final place in recentsOf(state)) (id: place.key, name: place.name),
];

/// The title's controller, its [tokens] highlighted, also while the
/// keyboard still composes them: Android's keyboards (Gboard with
/// suggestions, Japanese ones) compose the word typed until a space, and a
/// plain composing span had hidden its highlight until then.
class TitleController() extends TextEditingController {
  List<QuickAddToken> tokens = const [];

  /// The text [tokens] were read from.
  String tokensText = '';
  Color? highlight;
  Color? onHighlight;

  /// The tokens kept as text, each by where it is (D29), following the
  /// text's edits.
  List<QuickAddRange> kept = const [];

  @override
  set value(TextEditingValue newValue) {
    if (newValue.text != text) {
      kept = shiftKept(kept, text, newValue.text);
    }
    super.value = newValue;
  }

  /// Keeps [token] as text.
  void keep(QuickAddToken token) {
    kept = [...kept, (start: token.start, end: token.end)];
    notifyListeners();
  }

  /// A tap in the title on a token keeps it as text, there alone (D29):
  /// for a field's `onTap`, once the tap has placed the cursor.
  void keepTapped() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final offset = selection.baseOffset;
      for (final token in tokens) {
        if (offset > token.start && offset < token.end) {
          keep(token);
          return;
        }
      }
    });
  }

  /// Backspace right after a token keeps it as text instead of deleting
  /// its last character, as Todoist's (D29); the next one deletes. A
  /// label goes whole instead (the developer's, 16 Nov 2026): kept as
  /// text, the Backspaces after it read each shorter word as a label
  /// again, to be made.
  late final TextInputFormatter backspaceKeeps =
      TextInputFormatter.withFunction(backspaced);

  /// [old] where [next] is a Backspace right after a token (one character
  /// deleted just before a collapsed caret at a token's end), the token
  /// then kept as text, or [old] without it where it is a label; else
  /// [next].
  TextEditingValue backspaced(TextEditingValue old, TextEditingValue next) {
    final caret = old.selection;
    if (old.text != tokensText || !caret.isValid || !caret.isCollapsed) {
      return next;
    }
    final at = caret.baseOffset;
    if (at < 1 ||
        !next.selection.isCollapsed ||
        next.selection.baseOffset != at - 1 ||
        next.text != old.text.replaceRange(at - 1, at, '')) {
      return next;
    }
    for (final token in tokens) {
      if (token.end == at && token.kind == QuickAddKind.label) {
        return TextEditingValue(
          text: old.text.replaceRange(token.start, at, ''),
          selection: TextSelection.collapsed(offset: token.start),
        );
      }
      if (token.end == at) {
        keep(token);
        return old;
      }
    }
    return next;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final shown = [
      for (final token in tokens)
        if (token.end <= text.length) token,
    ];
    final composing =
        withComposing &&
            value.isComposingRangeValid &&
            !value.composing.isCollapsed
        ? value.composing
        : null;
    if (shown.isEmpty && composing == null) {
      return TextSpan(style: style, text: text);
    }
    final marked = TextStyle(
      backgroundColor: highlight,
      color: onHighlight,
    );
    const underlined = TextStyle(decoration: TextDecoration.underline);
    // Split where a token or the composing range starts or ends.
    final cuts = <int>{
      0,
      text.length,
      for (final token in shown) ...[token.start, token.end],
      if (composing != null) ...[composing.start, composing.end],
    }.toList()..sort();
    final children = <TextSpan>[];
    for (var i = 0; i + 1 < cuts.length; i++) {
      final from = cuts[i];
      final to = cuts[i + 1];
      final inToken = shown.any(
        (token) => token.start <= from && to <= token.end,
      );
      final inComposing =
          composing != null && composing.start <= from && to <= composing.end;
      children.add(
        TextSpan(
          text: text.substring(from, to),
          style: switch ((inToken, inComposing)) {
            (true, true) => marked.merge(underlined),
            (true, false) => marked,
            (false, true) => underlined,
            (false, false) => null,
          },
        ),
      );
    }
    return TextSpan(style: style, children: children);
  }
}
