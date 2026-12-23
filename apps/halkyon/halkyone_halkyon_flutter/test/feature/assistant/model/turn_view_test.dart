import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/turn_view.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

// A kept turn as its conversation shows it: what was asked, the lookups,
// the answer; read from the messages alone, as they are kept.

void main() {
  const front = AssistantPart(kind: AssistantPartKind.front, text: '食べて');

  test('reads the question and what went along back', () {
    final view = TurnView.of([
      questionMessage('Why て?', const [front]),
      LlmMessage.assistant(const [LlmText('Because.')]),
    ]);

    expect(
      view,
      const TurnView(question: 'Why て?', sent: [front], answer: 'Because.'),
    );
  });

  test('shows each lookup with what it found, and every text the model '
      'wrote', () {
    final view = TurnView.of([
      questionMessage('Which verbs are irregular?', const []),
      LlmMessage.assistant(const [
        LlmText('Let me look.'),
        LlmToolCall(id: 't1', name: 'find_cards', input: {'query': 'する'}),
      ]),
      LlmMessage.user(const [
        LlmToolResult(callId: 't1', content: '[{"id":"a"},{"id":"b"}]'),
      ]),
      LlmMessage.assistant(const [LlmText('する and 来る.')]),
    ]);

    expect(view.lookups, const [
      AssistantLookup(kind: LookupKind.cards, query: 'する', found: 2),
    ]);
    expect(view.answer, 'Let me look.\n\nする and 来る.');
    expect(view.stoppedEarly, isFalse);
  });

  test('says when a turn ended on lookups, without an answer', () {
    final view = TurnView.of([
      questionMessage('Everything?', const []),
      LlmMessage.assistant(const [
        LlmToolCall(id: 't1', name: 'list_studysets', input: {}),
      ]),
      LlmMessage.user(const [
        LlmToolResult(callId: 't1', content: 'Stopped.', isError: true),
      ]),
    ]);

    expect(view.answer, isEmpty);
    expect(view.stoppedEarly, isTrue);
  });

  test('a question on its way shows as asked, nothing answered yet', () {
    expect(
      TurnView.of([questionMessage('Hm?', const [])]),
      const TurnView(question: 'Hm?', answer: ''),
    );
  });
}
