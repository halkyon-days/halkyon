import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_check_controller.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';

import '../../support/fake_grammar_gateway.dart';

const _typo = GrammarMatch(
  offset: 8,
  length: 8,
  message: 'Possible spelling mistake found.',
  shortMessage: 'Spelling mistake',
  replacements: ['sentence', 'sentences'],
);

EditorState _editor(List<String> paragraphs) => EditorState(
  document: Document(
    root: pageNode(
      children: [for (final text in paragraphs) paragraphNode(text: text)],
    ),
  ),
);

/// Types [text] at the end of the paragraph at [path].
void _type(EditorState editor, String text, {Path path = const [0]}) {
  final node = editor.getNodeAtPath(path)!;
  unawaited(
    editor.apply(
      editor.transaction..insertText(node, node.delta!.length, text),
    ),
  );
}

void main() {
  late FakeGrammarGateway gateway;

  setUp(
    () => gateway = FakeGrammarGateway(
      found: {
        'A small sentance.': [_typo],
      },
    ),
  );

  test('checks once the writer pauses, never at each key, and underlines '
      'what is found where it is', () {
    fakeAsync((async) {
      final editor = _editor(['A small sentanc']);
      final controller = GrammarCheckController(
        editor,
        gateway,
        language: 'en',
      );

      _type(editor, 'e');
      async.elapse(const Duration(milliseconds: 500));
      _type(editor, '.');
      async.elapse(const Duration(milliseconds: 1400));
      expect(gateway.checked, isEmpty, reason: 'not paused long enough');

      async.elapse(const Duration(milliseconds: 200));

      expect(gateway.checked, [('A small sentance.', 'en')]);
      expect(controller.status, GrammarCheckStatus.issues);
      final span = controller.spans.single;
      expect(span.match, _typo);
      expect(
        span.selection,
        Selection.single(path: [0], startOffset: 8, endOffset: 16),
      );
      controller.dispose();
    });
  });

  test('an edit drops what was found at once; moving the caret does not', () {
    fakeAsync((async) {
      final editor = _editor(['A small sentance.']);
      final controller = GrammarCheckController(editor, gateway);
      unawaited(controller.checkNow());
      async.flushMicrotasks();
      expect(controller.spans, hasLength(1));

      // As a tap moves it: a transaction without operations.
      unawaited(
        editor.apply(
          editor.transaction
            ..afterSelection = Selection.collapsed(
              Position(path: [0], offset: 2),
            ),
        ),
      );
      async.flushMicrotasks();
      expect(controller.spans, hasLength(1));

      _type(editor, ' More');
      async.flushMicrotasks();
      expect(controller.spans, isEmpty);
      expect(controller.status, GrammarCheckStatus.idle);
      controller.dispose();
    });
  });

  test('checks again only the paragraphs whose text changed, and two '
      'alike once', () {
    fakeAsync((async) {
      final editor = _editor(['First one.', 'Second one.', 'First one.']);
      final controller = GrammarCheckController(editor, gateway);
      unawaited(controller.checkNow());
      async.flushMicrotasks();
      expect(gateway.checked.map((each) => each.$1), [
        'First one.',
        'Second one.',
      ]);
      expect(controller.status, GrammarCheckStatus.clean);

      gateway.checked.clear();
      _type(editor, ' Two.', path: [1]);
      async.elapse(const Duration(seconds: 2));

      expect(gateway.checked.map((each) => each.$1), ['Second one. Two.']);
      controller.dispose();
    });
  });

  test('checks as the editor loses the focus, without waiting for the '
      'pause', () {
    fakeAsync((async) {
      final editor = _editor(['A small sentance']);
      final focus = _Focus(focused: true);
      final controller = GrammarCheckController(
        editor,
        gateway,
        focusNode: focus,
      );

      _type(editor, '.');
      async.flushMicrotasks();
      focus.leave();
      async.flushMicrotasks();

      expect(gateway.checked, [('A small sentance.', null)]);
      expect(controller.spans, hasLength(1));
      controller.dispose();
    });
  });

  test('drops an answer about text edited while it was asked, and checks '
      'the text as it is now once more after it', () {
    fakeAsync((async) {
      final slow = _SlowGateway();
      final editor = _editor(['A small sentance.']);
      final controller = GrammarCheckController(editor, slow);
      unawaited(controller.checkNow());
      async.flushMicrotasks();
      expect(slow.asked, ['A small sentance.']);

      _type(editor, ' Yes.');
      async.flushMicrotasks();
      unawaited(controller.checkNow());
      slow.answer([_typo]);
      async.flushMicrotasks();

      expect(controller.spans, isEmpty, reason: 'the answer was dropped');
      expect(slow.asked, ['A small sentance.', 'A small sentance. Yes.']);
      slow.answer(const []);
      async.flushMicrotasks();
      expect(controller.status, GrammarCheckStatus.clean);
      controller.dispose();
    });
  });

  test('says a check failed rather than clean, keeps no failure, and stops '
      "for good at a language the instance doesn't check", () {
    fakeAsync((async) {
      final editor = _editor(['One.']);
      gateway.refusal = GrammarRefusalReason.tooOften;
      final controller = GrammarCheckController(editor, gateway);
      unawaited(controller.checkNow());
      async.flushMicrotasks();
      expect(controller.status, GrammarCheckStatus.failed);

      gateway.refusal = null;
      unawaited(controller.checkNow());
      async.flushMicrotasks();
      expect(controller.status, GrammarCheckStatus.clean);
      expect(gateway.checked, hasLength(2), reason: 'asked again');

      gateway.refusal = GrammarRefusalReason.unknownLanguage;
      _type(editor, ' Two.');
      async.elapse(const Duration(seconds: 2));
      gateway.refusal = null;
      _type(editor, ' Three.');
      async.elapse(const Duration(seconds: 2));

      expect(gateway.checked, hasLength(3), reason: 'stopped');
      controller.dispose();
    });
  });

  test('puts a suggestion where its words are, as one edit', () {
    fakeAsync((async) {
      final editor = _editor(['A small sentance.']);
      final controller = GrammarCheckController(editor, gateway);
      unawaited(controller.checkNow());
      async.flushMicrotasks();

      unawaited(
        controller.applyReplacement(controller.spans.single, 'sentence'),
      );
      async.flushMicrotasks();

      expect(
        editor.getNodeAtPath([0])!.delta!.toPlainText(),
        'A small sentence.',
      );
      expect(controller.spans, isEmpty);
      controller.dispose();
    });
  });
}

/// A focus that is left when told to.
class _Focus({required final bool focused}) extends FocusNode {
  bool _has = focused;

  @override
  bool get hasFocus => _has;

  void leave() {
    _has = false;
    notifyListeners();
  }
}

/// Answers each check only when told to.
class _SlowGateway() implements GrammarGateway {
  final asked = <String>[];
  final _waiting = <Completer<List<GrammarMatch>>>[];

  void answer(List<GrammarMatch> matches) =>
      _waiting.removeAt(0).complete(matches);

  @override
  Future<List<GrammarMatch>> check(String text, {String? language}) {
    asked.add(text);
    final answer = Completer<List<GrammarMatch>>();
    _waiting.add(answer);
    return answer.future;
  }
}
