import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/widgets.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_segments.dart';

/// What the last check of an editor's text concluded, so that "checked,
/// nothing found" differs from "nothing checked" (both have no
/// [GrammarCheckController.spans]).
enum GrammarCheckStatus() {
  /// Nothing to show: nothing checked yet, an edit since, or no text.
  idle,

  /// A check is under way.
  checking,

  /// Every paragraph was checked, and nothing found.
  clean,

  /// Something was found: [GrammarCheckController.spans].
  issues,

  /// A paragraph couldn't be checked (offline, too often, the instance's
  /// LanguageTool away) and nothing was found: not known to be clean.
  failed,
}

/// Something found, where it is in the editor's document: within one node.
final class const GrammarSpan({
  required final Selection selection,
  required final GrammarMatch match,
});

/// Checks one editor's text (ADR 0024): once the writer pauses for
/// [idleDelay] and as the editor loses the focus, never at each key. An edit
/// drops what was found at once, so an underline never points at the wrong
/// word, and checks anew after the next pause. Nothing is written into the
/// document; the overlay draws [spans], and a suggestion taken is an edit
/// like any other ([applyReplacement]).
///
/// A paragraph goes as it changed: one whose text is as it was keeps what
/// was found in it, so typing in one of ten paragraphs checks one. One
/// check runs at a time, and one asked for meanwhile runs once after it.
/// A language the instance doesn't check ends the checking for good.
class GrammarCheckController(
  final EditorState _editorState,
  final GrammarGateway _gateway, {

  /// The language tag the text is in (`de`); none: recognised.
  final String? language,

  /// The editor's focus, to check as it is left.
  final FocusNode? focusNode,

  /// How long the writer pauses before a check.
  final Duration idleDelay = const Duration(milliseconds: 1500),
}) extends ChangeNotifier {
  this {
    _changes = _editorState.transactionStream.listen(_onTransaction);
    focusNode?.addListener(_onFocus);
    _hadFocus = focusNode?.hasFocus ?? false;
  }

  late final StreamSubscription<EditorTransactionValue> _changes;
  Timer? _pause;

  /// Counts the edits: a check that sees it change while it waits for an
  /// answer drops the answer, which is about text no longer there.
  var _edits = 0;
  var _hadFocus = false;
  var _disposed = false;
  var _stopped = false;

  /// What was found in each paragraph's text, as it was checked: the same
  /// text in the same language finds the same, wherever the paragraph now
  /// is. Kept to the document's paragraphs after each check; failures are
  /// never kept, so they are asked again.
  final _found = <String, List<GrammarMatch>>{};

  var _running = false;
  var _again = false;

  List<GrammarSpan> _spans = const [];

  /// What was found, where it is.
  List<GrammarSpan> get spans => _spans;

  GrammarCheckStatus _status = GrammarCheckStatus.idle;

  /// What the last check concluded; idle again after any edit.
  GrammarCheckStatus get status => _status;

  void _onTransaction(EditorTransactionValue value) {
    final (time, transaction, _) = value;
    // Moving the caret is a transaction too, and changes no text.
    if (_disposed ||
        time != TransactionTime.after ||
        transaction.operations.isEmpty) {
      return;
    }
    _edits++;
    if (_spans.isNotEmpty || _status != GrammarCheckStatus.idle) {
      _spans = const [];
      _status = GrammarCheckStatus.idle;
      notifyListeners();
    }
    _pause?.cancel();
    _pause = Timer(idleDelay, () => unawaited(_run()));
  }

  void _onFocus() {
    final has = focusNode?.hasFocus ?? false;
    // Left before the pause was over: checked now.
    if (_hadFocus && !has && !_disposed) {
      _pause?.cancel();
      unawaited(_run());
    }
    _hadFocus = has;
  }

  /// Checks the text as it is now, as the editor opens.
  Future<void> checkNow() => _run();

  Future<void> _run() async {
    if (_disposed || _stopped) {
      return;
    }
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await _check();
      while (_again && !_disposed && !_stopped) {
        _again = false;
        await _check();
      }
    } finally {
      _running = false;
      _again = false;
    }
  }

  Future<void> _check() async {
    final edits = _edits;
    final segments = grammarSegmentsOf(_editorState.document);
    if (segments.isNotEmpty && _status != GrammarCheckStatus.checking) {
      _status = GrammarCheckStatus.checking;
      notifyListeners();
    }
    final spans = <GrammarSpan>[];
    // What this check knows, the next one's to keep: two paragraphs alike
    // cost one check.
    final known = <String, List<GrammarMatch>>{};
    var failed = false;
    for (final segment in segments) {
      var matches = known[segment.text] ?? _found[segment.text];
      if (matches == null) {
        try {
          matches = await _gateway.check(segment.text, language: language);
        } on GrammarRefused catch (refused) {
          if (refused.reason == GrammarRefusalReason.unknownLanguage) {
            _stopped = true;
          }
          failed = true;
          continue;
        } on Object {
          // Best effort: offline or away, this paragraph shows nothing
          // this time.
          failed = true;
          continue;
        }
        if (_disposed || edits != _edits) {
          return;
        }
      }
      known[segment.text] = matches;
      for (final match in matches) {
        if (match.offset < 0 ||
            match.end > segment.text.length ||
            segment.touchesMask(match.offset, match.end)) {
          continue;
        }
        spans.add(
          GrammarSpan(
            selection: Selection.single(
              path: segment.path,
              startOffset: match.offset,
              endOffset: match.end,
            ),
            match: match,
          ),
        );
      }
    }
    if (_disposed || edits != _edits) {
      return;
    }
    _found
      ..clear()
      ..addAll(known);
    _spans = spans;
    _status = switch (segments.isEmpty) {
      true => GrammarCheckStatus.idle,
      false when spans.isNotEmpty => GrammarCheckStatus.issues,
      false when failed => GrammarCheckStatus.failed,
      false => GrammarCheckStatus.clean,
    };
    notifyListeners();
  }

  /// Puts [replacement] where [span] is, as one edit: the editor saves it
  /// as any other, and it is checked again after the pause.
  Future<void> applyReplacement(GrammarSpan span, String replacement) async {
    final node = _editorState.getNodeAtPath(span.selection.start.path);
    if (node == null) {
      return;
    }
    final start = span.selection.startIndex;
    final transaction = _editorState.transaction
      ..replaceText(
        node,
        start,
        span.selection.endIndex - start,
        replacement,
      );
    await _editorState.apply(transaction);
  }

  @override
  void dispose() {
    _disposed = true;
    _pause?.cancel();
    focusNode?.removeListener(_onFocus);
    // Not awaited: a subscription's cancel can wait for its stream to end.
    unawaited(_changes.cancel());
    super.dispose();
  }
}
