import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby_marks.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// Text above (ruby): text set small above text within a line, kept on the
// text's attributes in the document as `rubyKey` (content_blocks.dart): a
// reading (furigana over Japanese, pinyin over Chinese), a pronunciation, a
// translation. Lessons, example sentences and notes carry readings this
// way, word by word. Read-only, it shows under the pointer or after a long
// press, so the text can be read without it first; its room is kept.

/// How large a reading is beside the text it reads.
const _rubyScale = 0.5;

/// Shows the readings below it over their text from the start ([shown]),
/// rather than under the pointer or after a long press alone: the hints
/// sheet's switch (decided 10 Nov 2026).
class const ReadingsShown({
  required final bool shown,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Whether readings below [context] show from the start; not unless a
  /// [ReadingsShown] says so.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReadingsShown>()?.shown ??
      false;

  @override
  bool updateShouldNotify(ReadingsShown oldWidget) => shown != oldWidget.shown;
}

final _kana = RegExp(r'[\u3040-\u30ff]');
final _zhuyin = RegExp(r'[\u3100-\u312f\u31a0-\u31bf]');
final _hangul = RegExp(r'[\u1100-\u11ff\u3130-\u318f\uac00-\ud7af]');

final _latin = RegExp('[a-zA-ZÀ-ɏ]');

/// What the readings in [content] are: furigana where they are kana,
/// zhuyin where they are zhuyin's signs, Korean where they are Hangul,
/// pinyin where they are Latin letters, else any.
RubyKind rubyKindOf(RichContent content) {
  for (final reading in readingsOf(content)) {
    if (_kana.hasMatch(reading)) {
      return RubyKind.furigana;
    }
    if (_zhuyin.hasMatch(reading)) {
      return RubyKind.zhuyin;
    }
    if (_hangul.hasMatch(reading)) {
      return RubyKind.hangul;
    }
    if (_latin.hasMatch(reading)) {
      return RubyKind.pinyin;
    }
  }
  return RubyKind.any;
}

/// What text above is called where content is written in a language that
/// has a name for it: furigana over Japanese, pinyin over Chinese, zhuyin
/// over Taiwan's, Hangul over Korean's Hanja (the developer's, 17 Nov 2026).
enum RubyKind() {
  furigana,
  pinyin,
  zhuyin,
  hangul,
  any;

  /// The kind of the content around [context], the front's language first.
  static RubyKind of(BuildContext context) {
    final (:front, :back) = ContentLanguages.of(context);
    for (final tag in [front, back]) {
      final parts = tag?.toLowerCase().split('-') ?? const <String>[];
      switch (parts.firstOrNull) {
        case 'ja':
          return furigana;
        case 'zh':
          // Taiwan reads in zhuyin, the rest of Chinese in pinyin.
          return parts.contains('tw') ? zhuyin : pinyin;
        case 'ko':
          return hangul;
      }
    }
    return any;
  }
}

/// The format bar's name for text above, in the terms of the language of
/// the content around [context].
String rubyButtonName(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return switch (RubyKind.of(context)) {
    RubyKind.furigana => l10n.formatRubyFurigana,
    RubyKind.pinyin => l10n.formatRubyPinyin,
    RubyKind.zhuyin => l10n.formatRubyZhuyin,
    RubyKind.hangul => l10n.formatRubyHangul,
    RubyKind.any => l10n.formatRuby,
  };
}

/// The icon of readings of [kind]: halkyone_ui's own for each named kind
/// (the developer's, 17 Nov 2026), none for text above in general, which
/// keeps Lucide's languages.
HalkyonIconData? rubyIconOf(RubyKind kind) => switch (kind) {
  RubyKind.furigana => HalkyonIcons.furigana,
  RubyKind.pinyin => HalkyonIcons.pinyin,
  RubyKind.zhuyin => HalkyonIcons.zhuyin,
  RubyKind.hangul => HalkyonIcons.hangul,
  RubyKind.any => null,
};

/// The format bar's button for text above: the icon of the language's
/// readings where it has one (furigana, pinyin, zhuyin, Hangul), Lucide's
/// languages elsewhere (the developer's, 17 Nov 2026).
final rubyFormatAction = FormatAction(
  icon: LucideIcons.languages,
  iconOf: (context) => switch (rubyIconOf(RubyKind.of(context))) {
    final icon? => HalkyonIcon(icon),
    null => null,
  },
  tooltip: rubyButtonName,
  active: (editorState) =>
      editorState.selection != null &&
      editorState.getDeltaAttributeValueInSelection<String>(rubyKey) != null,
  run: editRuby,
);

/// Gives the text selected in [editorState] text above, asked for starting
/// from what it has; empty takes it away. With the caret in text that has
/// text above (or right after it), that whole text is selected and edited,
/// so what is there can be seen and changed without finding its ends.
/// Nothing at a caret elsewhere: text above belongs to the text it is over.
Future<void> editRuby(BuildContext context, EditorState editorState) async {
  var selection = editorState.selection;
  if (selection == null) {
    return;
  }
  if (selection.isCollapsed) {
    final run = _runAround(editorState, selection.start);
    if (run == null) {
      return;
    }
    selection = editorState.selection = run;
  }
  hideHoverReading();
  final current = editorState.getDeltaAttributeValueInSelection<String>(
    rubyKey,
    selection,
  );
  final kind = RubyKind.of(context);
  final reading = await showDialog<String>(
    context: context,
    builder: (dialogContext) =>
        _ReadingDialog(initial: current ?? '', kind: kind),
  );
  editorState.selection = selection;
  if (reading == null) {
    return;
  }
  await editorState.formatDelta(selection, {
    rubyKey: reading.trim().isEmpty ? null : reading.trim(),
  });
}

/// [base], the way marked text is drawn, with readings drawn too: while
/// [editing], the text it reads dotted underneath, as the caret moves
/// through it as text; else the reading set above the text, smaller, the
/// text on the line's baseline.
///
/// A reading belongs to a run of text: pieces formatted apart within it (a
/// bold kanji) share the one reading, drawn once over all of them, each
/// piece in its own style. Typing at a run's end doesn't extend it.
TextSpanDecoratorForAttribute withRuby(
  TextSpanDecoratorForAttribute base, {
  required bool editing,
}) {
  _endRubyWithItsText();
  return (context, node, index, text, before, after) {
    final span = base(context, node, index, text, before, after);
    final reading = text.attributes?[rubyKey];
    if (reading is! String || reading.isEmpty || span is! TextSpan) {
      return span;
    }
    final style = span.style ?? before.style ?? const TextStyle();
    if (editing) {
      return TextSpan(
        text: span.text,
        children: span.children,
        style: style.copyWith(
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: Theme.of(context).colorScheme.primary,
        ),
        recognizer: span.recognizer,
        mouseCursor: span.mouseCursor,
        semanticsLabel: span.semanticsLabel,
        locale: span.locale,
        // What it says shows over the pointer.
        onEnter: (event) => _showHoverReading(context, reading, event.position),
        onExit: (_) => hideHoverReading(),
      );
    }
    final run = _runAt(node.delta, index, reading);
    if (run == null) {
      // Drawn with the run's first piece.
      return const TextSpan();
    }
    final onTap = switch (span.recognizer) {
      final TapGestureRecognizer tap => tap.onTap,
      _ => null,
    };
    final ruby = RubyText(
      base: TextSpan(
        children: [
          for (final (i, piece) in run.indexed)
            TextSpan(
              text: piece.text,
              style: i == 0 ? style : _styled(style, piece.attributes),
            ),
        ],
      ),
      reading: reading,
      style: style,
      hidden: !ReadingsShown.of(context),
    );
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      // A linked word with a reading still opens its link.
      child: onTap == null
          ? ruby
          : MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(onTap: onTap, child: ruby),
            ),
    );
  };
}

/// The text above under the pointer while editing, shown over it.
OverlayEntry? _hoverReading;

void _showHoverReading(BuildContext context, String reading, Offset at) {
  hideHoverReading();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  final box = overlay?.context.findRenderObject();
  if (overlay == null || box is! RenderBox) {
    return;
  }
  final position = box.globalToLocal(at);
  final theme = Theme.of(context);
  overlay.insert(
    _hoverReading = OverlayEntry(
      builder: (overlayContext) => Positioned(
        left: position.dx,
        top: position.dy - 12,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -1),
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.inverseSurface,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  reading,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onInverseSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Takes away the text above shown over the pointer: when the pointer
/// leaves its text, and when the editor goes, which the text doesn't learn.
void hideHoverReading() {
  _hoverReading?.remove();
  _hoverReading = null;
}

/// The text with text above around the caret [at] in [editorState]: the
/// pieces with the same text above as the one the caret is in, else the one
/// it is right after, else right before; null where there is none.
Selection? _runAround(EditorState editorState, Position at) {
  final delta = editorState.getNodeAtPath(at.path)?.delta;
  if (delta == null) {
    return null;
  }
  final pieces = <({int start, int end, String? reading})>[];
  var offset = 0;
  for (final op in delta) {
    pieces.add((
      start: offset,
      end: offset + op.length,
      reading: switch (op.attributes?[rubyKey]) {
        final String reading when reading.isNotEmpty => reading,
        _ => null,
      },
    ));
    offset += op.length;
  }
  int? find(bool Function(({int start, int end, String? reading})) test) {
    final index = pieces.indexWhere(
      (piece) => piece.reading != null && test(piece),
    );
    return index < 0 ? null : index;
  }

  final hit =
      find((piece) => piece.start < at.offset && at.offset < piece.end) ??
      find((piece) => piece.end == at.offset) ??
      find((piece) => piece.start == at.offset);
  if (hit == null) {
    return null;
  }
  final reading = pieces[hit].reading;
  var first = hit;
  while (first > 0 && pieces[first - 1].reading == reading) {
    first--;
  }
  var last = hit;
  while (last < pieces.length - 1 && pieces[last + 1].reading == reading) {
    last++;
  }
  return Selection(
    start: Position(path: at.path, offset: pieces[first].start),
    end: Position(path: at.path, offset: pieces[last].end),
  );
}

/// Lets text typed right after a reading's text go without its reading,
/// as after a link: the editor otherwise gives typed text the attributes
/// of the text before it.
void _endRubyWithItsText() {
  if (!AppFlowyRichTextKeys.partialSliced.contains(rubyKey)) {
    AppFlowyRichTextKeys.partialSliced.add(rubyKey);
  }
}

/// The pieces of text with [reading] that start at [index] in [delta], when
/// the piece there is the first of them; null when one before it has the
/// reading too.
List<TextInsert>? _runAt(Delta? delta, int index, String reading) {
  if (delta == null) {
    return null;
  }
  final run = <TextInsert>[];
  var offset = 0;
  TextInsert? previous;
  for (final op in delta) {
    if (op is! TextInsert) {
      offset += op.length;
      previous = null;
      continue;
    }
    if (offset == index) {
      if (previous?.attributes?[rubyKey] == reading) {
        return null;
      }
      run.add(op);
    } else if (run.isNotEmpty) {
      if (op.attributes?[rubyKey] != reading) {
        break;
      }
      run.add(op);
    }
    offset += op.length;
    previous = op;
  }
  return run.isEmpty ? null : run;
}

/// [style] with the formatting [attributes] give a piece of text: bold,
/// italic, underlined or struck through.
TextStyle _styled(TextStyle style, Attributes? attributes) => style.copyWith(
  fontWeight: attributes?[AppFlowyRichTextKeys.bold] == true
      ? FontWeight.bold
      : null,
  fontStyle: attributes?[AppFlowyRichTextKeys.italic] == true
      ? FontStyle.italic
      : null,
  decoration: TextDecoration.combine([
    if (attributes?[AppFlowyRichTextKeys.underline] == true)
      TextDecoration.underline,
    if (attributes?[AppFlowyRichTextKeys.strikethrough] == true)
      TextDecoration.lineThrough,
  ]),
);

/// [base] with its [reading] set above it, smaller and centred, the text
/// on the baseline of the line around it, [style] the line's. Neither
/// follows the system's text scale, as the editor's own text doesn't.
/// [hidden], the reading shows only under the pointer or once a long press
/// shows it (another hides it), its room kept so the lines don't move.
class const RubyText({
  required final InlineSpan base,
  required final String reading,
  required final TextStyle style,
  final bool hidden = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<RubyText> createState() => _RubyTextState();
}

class _RubyTextState() extends State<RubyText> {
  var _hovered = false;
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final reading = Text(
      widget.reading,
      textScaler: TextScaler.noScaling,
      style: style.copyWith(
        fontSize: (style.fontSize ?? 16) * _rubyScale,
        height: 1.1,
        fontWeight: FontWeight.normal,
        decoration: TextDecoration.none,
      ),
    );
    // Laid out from the bottom: the text comes first, so the box takes its
    // baseline, and the line's text stays level with it.
    final ruby = Column(
      mainAxisSize: MainAxisSize.min,
      verticalDirection: VerticalDirection.up,
      children: [
        Text.rich(widget.base, style: style, textScaler: TextScaler.noScaling),
        if (widget.hidden)
          AnimatedOpacity(
            opacity: _hovered || _pressed ? 1 : 0,
            duration: const Duration(milliseconds: 120),
            child: reading,
          )
        else
          reading,
      ],
    );
    return Semantics(
      label: '${widget.base.toPlainText()} (${widget.reading})',
      excludeSemantics: true,
      child: !widget.hidden
          ? ruby
          : MouseRegion(
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                onLongPress: () => setState(() => _pressed = !_pressed),
                child: ruby,
              ),
            ),
    );
  }
}

/// Asks for text above, starting from [initial], named as [kind] calls it:
/// completes with it, empty to take it away, or with null when cancelled.
class const _ReadingDialog({
  required final String initial,
  required final RubyKind kind,
}) extends StatefulWidget {
  @override
  State<_ReadingDialog> createState() => _ReadingDialogState();
}

class _ReadingDialogState() extends State<_ReadingDialog> {
  late final _reading = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _reading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, label, hint) = switch (widget.kind) {
      RubyKind.furigana => (
        l10n.rubyTitleFurigana,
        l10n.rubyReading,
        l10n.rubyReadingHint,
      ),
      RubyKind.pinyin => (
        l10n.rubyTitlePinyin,
        l10n.rubyTitlePinyin,
        l10n.rubyHintPinyin,
      ),
      RubyKind.zhuyin => (
        l10n.rubyTitleZhuyin,
        l10n.rubyTitleZhuyin,
        l10n.rubyHintZhuyin,
      ),
      RubyKind.hangul => (
        l10n.rubyTitleHangul,
        l10n.rubyReading,
        l10n.rubyHintHangul,
      ),
      RubyKind.any => (l10n.rubyTitle, l10n.rubyText, l10n.rubyHint),
    };
    return AlertDialog(
      title: Text(title),
      content: TextField(
        maxLength: TextLimits.secondary,
        buildCounter: nearLimitCounter,
        controller: _reading,
        autofocus: true,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (reading) => Navigator.of(context).pop(reading),
      ),
      actions: [
        if (widget.initial.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(l10n.rubyRemove),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_reading.text),
          child: Text(l10n.rubySave),
        ),
      ],
    );
  }
}
