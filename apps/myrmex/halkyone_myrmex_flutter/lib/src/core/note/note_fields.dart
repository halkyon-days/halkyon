import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:material_ui/material_ui.dart';

/// Writes a note where it sits, in a sheet or a dialog (ADR 0033, D38): an
/// editor as high as its lines, up to [maxLines] and then scrolling, with
/// the format bar while it has the focus, [hint] while it is empty.
class const NoteComposer({
  /// What it opens with; later changes to it are ignored.
  required final RichContent? initial,

  /// Called with the whole note after every change.
  required final ValueChanged<RichContent> onChanged,

  /// What it says while empty.
  required final String hint,
  final bool autofocus = false,
  final FocusNode? focusNode,
  final int maxLines = 6,

  /// The lines it keeps open while it has the focus.
  final int linesWhileWriting = 1,
  super.key,
}) extends StatefulWidget {
  @override
  State<NoteComposer> createState() => _NoteComposerState();
}

class _NoteComposerState() extends State<NoteComposer> {
  static const _lineHeight = 26.0;
  static const _barHeight = 52.0;

  late var _note = widget.initial ?? RichContent.empty();
  FocusNode? _ownFocus;
  var _focused = false;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _ownFocus?.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus != _focused) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  /// The lines the note takes in [width], wrapped: a long line typed into
  /// one that doesn't grow shows its end alone.
  int _linesIn(BuildContext context, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: _note.plainText,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      textDirection: Directionality.of(context),
    )..layout(maxWidth: width);
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    return math.max(1, lines);
  }

  @override
  Widget build(BuildContext context) {
    // Desktops have the editor's own placeholder at the caret.
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height:
            math.min(
                  math.max(
                    _focused ? widget.linesWhileWriting : 1,
                    _linesIn(context, constraints.maxWidth),
                  ),
                  widget.maxLines,
                ) *
                _lineHeight +
            8 +
            (_focused ? _barHeight : 0),
        child: Stack(
          children: [
            RichContentEditor(
              initialContent: _note,
              autofocus: widget.autofocus,
              focusNode: _focus,
              formatBar: true,
              onChanged: (note) {
                setState(() => _note = note);
                widget.onChanged(note);
              },
            ),
            if (_note.isBlank && (mobile || !_focused))
              IgnorePointer(
                child: Text(
                  widget.hint,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A note shown, or [hint] where there is none, which a tap edits in the
/// whole window ([editNote]); its links open with a tap of their own.
/// Without [onChanged], shown alone (a Viewer's, ADR 0052, D12): no tap
/// edits it, and nothing shows where there is none.
class const NoteField({
  required final RichContent? note,
  required final String hint,

  /// What the window says is being written.
  required final String title,
  required final ValueChanged<RichContent>? onChanged,
  super.key,
}) extends StatelessWidget {
  Future<void> _edit(BuildContext context) async {
    final edited = await editNote(context, note, title: title);
    if (edited.isBlank != note.isNone || (!edited.isBlank && edited != note)) {
      onChanged?.call(edited);
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onChanged == null ? null : () => unawaited(_edit(context)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
      child: switch (note) {
        final note? when !note.isBlank => RichContentView(content: note),
        _ when onChanged == null => const SizedBox.shrink(),
        _ => Text(
          hint,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      },
    ),
  );
}

/// [initial] edited in the whole window, over what opened it, with the
/// format bar: as written when left, however it is left, as a description
/// was saved as the field lost the focus.
Future<RichContent> editNote(
  BuildContext context,
  RichContent? initial, {
  required String title,
}) async {
  var note = initial ?? RichContent.empty();
  await Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        appBar: AppBar(leading: const BackButton(), title: Text(title)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: RichContentEditor(
              initialContent: note,
              autofocus: true,
              formatBar: true,
              onChanged: (changed) => note = changed,
            ),
          ),
        ),
      ),
    ),
  );
  return withLinks(note);
}
