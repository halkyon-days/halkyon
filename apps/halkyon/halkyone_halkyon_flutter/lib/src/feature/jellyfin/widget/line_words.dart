import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/furigana.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/pinyin_ruby.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/bloc/watch_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:material_ui/material_ui.dart';

/// The words of the line [line], each tappable, the kanji's readings above
/// them; the line as text while it isn't cut yet. A line broken for showing
/// over a picture is one here, wrapping where the width ends (Japanese and
/// Chinese join as they are, others with a space).
///
/// Any stretch of its characters can be chosen by hand too (decided
/// 2026-10-13: by characters, so also part of a word the cut took longer,
/// 今日 out of 今日は): dragged across with a mouse, from the word or
/// stretch chosen to a character Shift+clicked, or on a touch screen held
/// on a character and dragged on. It is looked up as one word.
class const LineWords({
  required final int line,
  required final double fontSize,
  final WrapAlignment alignment = WrapAlignment.center,
  super.key,
}) extends StatefulWidget {
  @override
  State<LineWords> createState() => _LineWordsState();
}

/// A part of the line as it shows, from `from` in the line so shown.
typedef _Shown = ({int index, SentencePart part, int from});

class _LineWordsState() extends State<LineWords> {
  /// The stretch being dragged across, from the character it started on
  /// to the one under the pointer; null while none is.
  (int, int)? _dragging;

  /// The parts as last built, and the line they make.
  List<_Shown> _shown = const [];
  String _text = '';

  /// The character of the line under [global], if any.
  int? _characterAt(Offset global) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      global,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      if (target is _RenderCharacterRun) {
        return target.characterAt(global);
      }
    }
    return null;
  }

  /// The stretch from [a] to [b], whichever comes first, as offsets.
  (int, int) _between(int a, int b) => (math.min(a, b), math.max(a, b));

  void _choose((int, int) characters) {
    final (from, to) = characters;
    // To the end of the last character: past a pair of surrogates too.
    final end = to < _text.length && _isLead(_text.codeUnitAt(to))
        ? to + 2
        : to + 1;
    context.read<WatchCubit>().selectStretch(
      widget.line,
      from,
      end,
      _text.substring(from, end),
    );
  }

  void _start(Offset global) {
    if (_characterAt(global) case final at?) {
      setState(() => _dragging = (at, at));
    }
  }

  void _move(Offset global) {
    final dragging = _dragging;
    if (dragging == null) {
      return;
    }
    if (_characterAt(global) case final at? when at != dragging.$2) {
      setState(() => _dragging = (dragging.$1, at));
    }
  }

  void _end() {
    if (_dragging case (final from, final to)) {
      _choose(_between(from, to));
    }
    setState(() => _dragging = null);
  }

  /// A click with Shift held: from the word or stretch chosen in this line
  /// (or the character itself) to the character clicked.
  void _shiftClick(PointerUpEvent event) {
    if (event.kind != PointerDeviceKind.mouse ||
        !HardwareKeyboard.instance.isShiftPressed ||
        _dragging != null) {
      return;
    }
    final at = _characterAt(event.position);
    if (at == null) {
      return;
    }
    final state = context.read<WatchCubit>().state;
    final anchor = switch ((state.stretch, state.selected)) {
      (final stretch?, _) when stretch.line == widget.line => stretch.start,
      (_, (:final line, :final part)) when line == widget.line =>
        _shown.where((shown) => shown.index == part).firstOrNull?.from ?? at,
      _ => at,
    };
    _choose(_between(anchor, at));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WatchCubit>().state;
    final line = widget.line;
    final parts =
        state.parts[line] ??
        [SentencePart(text: state.lines[line].text, start: 0)];
    final joiner = switch (StudysetLanguageScope.of(
      context,
    ).front?.split('-').first) {
      'ja' || 'zh' => '',
      _ => ' ',
    };
    var at = 0;
    _shown = [
      for (final (index, part) in parts.indexed)
        () {
          final shown = !part.isWord && part.text.contains('\n')
              ? SentencePart(
                  text: part.text.replaceAll('\n', joiner),
                  start: part.start,
                )
              : part;
          final from = at;
          at += shown.text.length;
          return (index: index, part: shown, from: from);
        }(),
    ];
    _text = [for (final shown in _shown) shown.part.text].join();
    // A stretch found as a word reads as that word while chosen: 今日 out
    // of 今日は as きょう, not as こんにち.
    final drawn = switch ((state.stretch, state.stretchPart, _dragging)) {
      (final stretch?, final found?, null)
          when stretch.line == line && found.isWord =>
        _cut(_shown, stretch, found),
      _ => _shown,
    };
    // What shows as chosen: the stretch being dragged, else the one
    // chosen in this line.
    final chosen = switch ((_dragging, state.stretch)) {
      ((final a, final b), _) => () {
        final (from, to) = _between(a, b);
        return (from, to + 1);
      }(),
      (_, final stretch?) when stretch.line == line => (
        stretch.start,
        stretch.end,
      ),
      _ => null,
    };
    final words = Wrap(
      alignment: widget.alignment,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        for (final (:index, :part, :from) in drawn)
          if (part.text.isNotEmpty)
            _Word(
              part: part,
              from: from,
              fontSize: widget.fontSize,
              known: part.entries.any(
                (entry) => state.known.contains(entry.ref),
              ),
              selected:
                  state.selected == (line: line, part: index) && part.isWord,
              chosen: switch (chosen) {
                (final start, final end)
                    when start < from + part.text.length && end > from =>
                  (start - from, end - from),
                _ => null,
              },
              onTap: part.isWord && index >= 0
                  ? () {
                      // Shift+click chooses a stretch instead.
                      if (!HardwareKeyboard.instance.isShiftPressed) {
                        context.read<WatchCubit>().select(line, index);
                      }
                    }
                  : null,
            ),
      ],
    );
    return Listener(
      onPointerUp: _shiftClick,
      // Touch: held on a character, then dragged on.
      child: GestureDetector(
        supportedDevices: const {
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
        },
        onLongPressStart: (details) {
          _start(details.globalPosition);
          if (_dragging != null) {
            unawaited(HapticFeedback.selectionClick());
          }
        },
        onLongPressMoveUpdate: (details) => _move(details.globalPosition),
        onLongPressEnd: (_) => _end(),
        onLongPressCancel: () => setState(() => _dragging = null),
        // A mouse: dragged across.
        child: GestureDetector(
          supportedDevices: const {PointerDeviceKind.mouse},
          // From the character the button went down on.
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (details) => _start(details.globalPosition),
          onPanUpdate: (details) => _move(details.globalPosition),
          onPanEnd: (_) => _end(),
          onPanCancel: () => setState(() => _dragging = null),
          child: words,
        ),
      ),
    );
  }
}

/// [shown] with the [stretch] chosen, [found] as a word, as one part of
/// its own (not to be tapped: its index is -1), and what it cuts through
/// as text before and after it.
List<_Shown> _cut(
  List<_Shown> shown,
  WatchStretch stretch,
  SentencePart found,
) {
  final cut = <_Shown>[];
  var placed = false;
  for (final each in shown) {
    final from = each.from;
    final to = from + each.part.text.length;
    if (to <= stretch.start || from >= stretch.end) {
      cut.add(each);
      continue;
    }
    if (from < stretch.start) {
      cut.add((
        index: -1,
        part: SentencePart(
          text: each.part.text.substring(0, stretch.start - from),
          start: each.part.start,
        ),
        from: from,
      ));
    }
    if (!placed) {
      placed = true;
      cut.add((
        index: -1,
        part: SentencePart(
          text: stretch.text,
          start: stretch.start,
          entries: found.entries,
          steps: found.steps,
        ),
        from: stretch.start,
      ));
    }
    if (to > stretch.end) {
      cut.add((
        index: -1,
        part: SentencePart(
          text: each.part.text.substring(stretch.end - from),
          start: each.part.start + stretch.end - from,
        ),
        from: stretch.end,
      ));
    }
  }
  return cut;
}

/// Whether [unit] starts a pair of surrogates.
bool _isLead(int unit) => unit >= 0xD800 && unit <= 0xDBFF;

/// A word of a line: its kanji with their readings above, tappable, marked
/// when the studyset holds it ([known]) or it is chosen ([selected]); or
/// the text between words. Its characters within a stretch chosen by hand
/// ([chosen], from and to within it) are marked one by one.
class const _Word({
  required final SentencePart part,
  required final int from,
  required final double fontSize,
  required final bool known,
  required final bool selected,
  required final (int, int)? chosen,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = part.entries.firstOrNull;
    final pieces = switch (entry) {
      null => [(text: part.text, reading: null)],
      // Pinyin over each character; furigana over each run of kanji.
      _ when entry.language.startsWith('zh') => pinyinRuby(
        part.text,
        entry.reading,
      ),
      _ => furigana(part.text, entry.headword, entry.reading),
    };
    final text = TextStyle(fontSize: fontSize, height: 1.2);
    final reading = TextStyle(
      fontSize: fontSize * 0.45,
      height: 1.1,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final marked = theme.colorScheme.primaryContainer;
    var at = 0;
    final word = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final piece in pieces)
          () {
            final start = at;
            at += piece.text.length;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(piece.reading ?? '', style: reading),
                _CharacterRun(
                  start: from + start,
                  child: Text.rich(
                    TextSpan(
                      children: _marked(piece.text, start, chosen, marked),
                    ),
                    style: text,
                  ),
                ),
              ],
            );
          }(),
      ],
    );
    if (onTap == null) {
      return word;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Material(
        color: selected
            ? theme.colorScheme.primaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 2,
                  color: known
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                ),
              ),
            ),
            child: word,
          ),
        ),
      ),
    );
  }

  /// [text], from [start] in the word, as spans: what lies within [chosen]
  /// on [colour], the rest as it is.
  static List<TextSpan> _marked(
    String text,
    int start,
    (int, int)? chosen,
    Color colour,
  ) {
    if (chosen == null) {
      return [TextSpan(text: text)];
    }
    final (from, to) = chosen;
    final inFrom = (from - start).clamp(0, text.length);
    final inTo = (to - start).clamp(0, text.length);
    return [
      if (inFrom > 0) TextSpan(text: text.substring(0, inFrom)),
      if (inTo > inFrom)
        TextSpan(
          text: text.substring(inFrom, inTo),
          style: TextStyle(backgroundColor: colour),
        ),
      if (inTo < text.length) TextSpan(text: text.substring(inTo)),
    ];
  }
}

/// Characters of a line from [start] in it, whose paragraph (the [child])
/// says which of them lies under the pointer.
class const _CharacterRun({required final int start, required super.child})
    extends SingleChildRenderObjectWidget {
  @override
  _RenderCharacterRun createRenderObject(BuildContext context) =>
      _RenderCharacterRun(start);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCharacterRun renderObject,
  ) => renderObject.start = start;
}

class _RenderCharacterRun(var int start) extends RenderProxyBox {
  /// The character of the line at [global], within this run: the one
  /// whose box holds it, or the nearest across.
  int? characterAt(Offset global) {
    final paragraph = child;
    if (paragraph is! RenderParagraph) {
      return null;
    }
    final local = paragraph.globalToLocal(global);
    final text = paragraph.text.toPlainText();
    int? nearest;
    var distance = double.infinity;
    for (var offset = 0; offset < text.length; offset++) {
      if (_isTrail(text.codeUnitAt(offset))) {
        continue;
      }
      final length = _isLead(text.codeUnitAt(offset)) ? 2 : 1;
      for (final box in paragraph.getBoxesForSelection(
        TextSelection(baseOffset: offset, extentOffset: offset + length),
      )) {
        final away = local.dx < box.left
            ? box.left - local.dx
            : local.dx > box.right
            ? local.dx - box.right
            : 0.0;
        if (away < distance) {
          distance = away;
          nearest = offset;
        }
      }
    }
    return nearest == null ? null : start + nearest;
  }
}

/// Whether [unit] ends a pair of surrogates.
bool _isTrail(int unit) => unit >= 0xDC00 && unit <= 0xDFFF;
