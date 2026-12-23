import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_lookups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_prompt.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/turn_view.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

import '../../../support/fake_assistant_files.dart';
import '../../../support/fake_conversation_gateway.dart';

// Asking an assistant in a conversation (ADR 0021, D7, D47, D51, D52): the
// conversation so far goes with every question, the model's lookups are
// answered on the device within the scope, at most eight rounds of them,
// and a turn is kept, sealed, only once answered; nowhere where the device
// can't seal it.

const _claude = OfferedAssistant(
  id: 'claude',
  name: 'Claude',
  protocol: 'anthropic',
  host: 'api.anthropic.com',
  model: 'claude-sonnet',
);

/// An assistant that reads images (D12).
const _seeing = OfferedAssistant(
  id: 'seeing',
  name: 'Seeing',
  protocol: 'openai',
  host: 'api.openai.com',
  model: 'gpt',
  images: true,
);

const _usage = LlmUsage(inputTokens: 100, outputTokens: 20);

/// The model answering [text], streamed in two pieces.
List<LlmEvent> _says(String text) => [
  LlmTextDelta(text.substring(0, text.length ~/ 2)),
  LlmTextDelta(text.substring(text.length ~/ 2)),
  LlmFinished(
    message: LlmMessage.assistant([LlmText(text)]),
    stop: LlmStop.end,
    usage: _usage,
  ),
];

/// The model calling [calls].
List<LlmEvent> _looksUp(List<LlmToolCall> calls) => [
  LlmFinished(
    message: LlmMessage.assistant(calls),
    stop: LlmStop.toolCalls,
    usage: _usage,
  ),
];

const _findIrregular = LlmToolCall(
  id: 'call-1',
  name: 'find_cards',
  input: {'query': 'irregular'},
);

Card _card(String id, String front, String hint) => Card(
  id: id,
  position: 'a0',
  content: CardContent(
    front: RichContent.plain(front),
    back: RichContent.plain('…'),
    hints: [RichContent.plain(hint)],
  ),
  heads: const {},
);

final _verbs = Studyset(
  id: 'verbs',
  content: StudysetContent(title: 'Verbs', description: RichContent.empty()),
);

/// A gateway whose answer comes only as the test sends it.
class _SlowGateway() extends FakeAssistantGateway {
  final answer = StreamController<LlmEvent>();

  @override
  Stream<LlmEvent> ask(String assistant, LlmRequest request) {
    asked.add((assistant, request));
    return answer.stream;
  }
}

void main() {
  late FakeAssistantGateway gateway;
  late FakeConversationGateway kept;
  late ConversationRepository conversations;
  var lookups = AssistantLookups(
    studysets: () async => [_verbs],
    cardsOf: (_) async => [
      _card('c-suru', 'する', 'irregular'),
      _card('c-kuru', '来る', 'irregular'),
    ],
    notesOf: (_) async => const [],
    pdfsOf: (_) async => const [],
    files: FakeAssistantFiles(),
  );

  setUp(() {
    gateway = FakeAssistantGateway();
    kept = FakeConversationGateway();
    conversations = ConversationRepository(kept);
  });
  tearDown(() => conversations.dispose());

  ConversationCubit cubit({
    AssistantScope scope = const AssistantScope(),
    String? conversationId,
    AssistantChoice? choice = const GrantedAssistant(_claude),
    AssistantGateway? asking,
    AssistantTask task = AssistantTask.ask,
    String? title,
    LlmEffort? effort,
  }) => ConversationCubit(
    assistants: AssistantRepository(asking ?? gateway),
    lookups: lookups,
    conversations: conversations,
    choice: choice,
    assistant: const AssistantRef(id: 'claude'),
    scope: scope,
    conversationId: conversationId,
    task: task,
    title: title,
    effort: effort,
    answerIn: 'en',
  );

  /// The states [cubit] goes through while [act] runs.
  Future<List<ConversationState>> statesWhile(
    ConversationCubit cubit,
    Future<void> Function() act,
  ) async {
    final states = <ConversationState>[];
    final listening = cubit.stream.listen(states.add);
    await act();
    await Future<void>.delayed(Duration.zero);
    await listening.cancel();
    return states;
  }

  test('answers a question as it comes, then keeps the turn in a '
      'conversation of its own (D51)', () async {
    final conversation = cubit();
    await conversation.open();
    gateway.answers.add(_says('Because it joins.'));

    final states = await statesWhile(
      conversation,
      () => conversation.ask('Why て-form?', const []),
    );

    expect(
      [
        for (final state in states)
          if (state.asking case final asking?) asking.text,
      ],
      ['', 'Because ', 'Because it joins.'],
    );
    final last = states.last;
    expect(last.asking, isNull);
    expect(last.id, 'conversation-001');
    expect(TurnView.of(last.turns.single.messages).answer, 'Because it joins.');

    final (assistant, request) = gateway.asked.single;
    expect(assistant, 'claude');
    expect(
      request.maxOutputTokens,
      LlmEffort.defaultOutputCeiling,
      reason: "the model's own effort thinks within the default ceiling",
    );
    expect(request.effort, isNull);
    expect(request.tools, isEmpty, reason: 'only what is ticked goes (D50)');
    expect(request.system, contains('nothing to look up'));

    final saved = (await conversations.all()).single;
    expect(saved.title, 'Why て-form?');
    expect(saved.assistant, const AssistantRef(id: 'claude'));
    final turn = (await conversations.turnsOf(saved.id)).single;
    expect(turn.usage, _usage);
    expect(turn.messages.last.text, 'Because it joins.');
    await conversation.close();
  });

  test('asks every question at the effort the person chose, with its '
      'ceiling (D63)', () async {
    const thinking = OfferedAssistant(
      id: 'claude',
      name: 'Claude',
      protocol: 'anthropic',
      host: 'api.anthropic.com',
      model: 'claude-opus',
      effort: LlmEffort.low,
      efforts: [LlmEffort.low, LlmEffort.medium, LlmEffort.high],
    );
    final conversation = cubit(
      choice: const GrantedAssistant(thinking),
      effort: LlmEffort.high,
    );
    await conversation.open();
    gateway.answers
      ..add(_says('Because it joins.'))
      ..add(_says('Yes.'));

    await conversation.ask('Why て-form?', const []);
    await conversation.ask('Always?', const []);

    for (final (_, request) in gateway.asked) {
      expect(request.effort, LlmEffort.high);
      expect(request.maxOutputTokens, LlmEffort.high.outputCeiling);
    }
    expect(gateway.asked, hasLength(2));
    await conversation.close();
  });

  test("without an effort chosen, it asks at the assistant's, within its "
      'ceiling', () async {
    const thinking = OfferedAssistant(
      id: 'claude',
      name: 'Claude',
      protocol: 'anthropic',
      host: 'api.anthropic.com',
      model: 'claude-opus',
      effort: LlmEffort.low,
      efforts: [LlmEffort.low, LlmEffort.medium],
    );
    final conversation = cubit(choice: const GrantedAssistant(thinking));
    await conversation.open();
    gateway.answers.add(_says('Because it joins.'));

    await conversation.ask('Why て-form?', const []);

    final (_, request) = gateway.asked.single;
    expect(request.effort, isNull, reason: 'the instance applies its own');
    expect(request.maxOutputTokens, LlmEffort.low.outputCeiling);
    await conversation.close();
  });

  test('sends the conversation so far with a follow-up, and keeps it in the '
      'same conversation', () async {
    final conversation = cubit();
    await conversation.open();
    gateway.answers
      ..add(_says('One.'))
      ..add(_says('Two.'));

    await conversation.ask('First?', const []);
    await conversation.ask('And then?', const []);

    final follow = gateway.asked.last.$2.messages;
    expect(
      [for (final message in follow) message.role],
      [
        LlmRole.user,
        LlmRole.assistant,
        LlmRole.user,
      ],
    );
    expect(follow[1].text, 'One.');
    expect(conversation.state.turns, hasLength(2));
    expect(await conversations.all(), hasLength(1));
    expect(await conversations.turnsOf('conversation-001'), hasLength(2));
    await conversation.close();
  });

  test('sends the parts ticked with the question', () async {
    final conversation = cubit();
    await conversation.open();
    gateway.answers.add(_says('It is する.'));

    await conversation.ask('What is this?', const [
      AssistantPart(kind: AssistantPartKind.front, text: 'する'),
    ]);

    final view = TurnView.of(conversation.state.turns.single.messages);
    expect(view.question, 'What is this?');
    expect(view.sent, const [
      AssistantPart(kind: AssistantPartKind.front, text: 'する'),
    ]);
    await conversation.close();
  });

  test('answers the lookups within the scope, the results sent back, each '
      'shown in the turn (D7)', () async {
    final conversation = cubit(
      scope: const AssistantScope(
        reach: AssistantReach.studyset,
        studysetId: 'verbs',
      ),
    );
    await conversation.open();
    gateway.answers
      ..add(_looksUp([_findIrregular]))
      ..add(_says('する and 来る.'));

    await conversation.ask('Which verbs are irregular?', const []);

    final (_, first) = gateway.asked.first;
    expect(
      [for (final tool in first.tools) tool.name],
      [
        'list_studysets',
        'find_cards',
        'find_notes',
        'read_note',
        'find_pdfs',
        'read_pdf_page',
      ],
    );
    expect(first.system, contains('the studyset “Verbs”'));
    final (_, second) = gateway.asked.last;
    final result = second.messages.last.parts.single as LlmToolResult;
    expect(result.callId, 'call-1');
    expect(result.content, contains('c-suru'));

    final turn = conversation.state.turns.single;
    expect(TurnView.of(turn.messages).lookups, const [
      AssistantLookup(kind: LookupKind.cards, query: 'irregular', found: 2),
    ]);
    expect(
      turn.usage,
      const LlmUsage(inputTokens: 200, outputTokens: 40),
      reason: 'both requests counted',
    );
    await conversation.close();
  });

  test('a lookup that fails is an error the model reads', () async {
    final working = lookups;
    lookups = AssistantLookups(
      studysets: () async => [_verbs],
      cardsOf: (_) async => throw const FormatException('unreadable'),
      notesOf: (_) async => const [],
      pdfsOf: (_) async => const [],
      files: FakeAssistantFiles(),
    );
    addTearDown(() => lookups = working);
    final conversation = cubit(
      scope: const AssistantScope(reach: AssistantReach.library),
    );
    await conversation.open();
    gateway.answers
      ..add(_looksUp([_findIrregular]))
      ..add(_says('I could not look.'));

    await conversation.ask('Which?', const []);

    final result =
        gateway.asked.last.$2.messages.last.parts.single as LlmToolResult;
    expect(result.isError, isTrue);
    expect(conversation.state.turns, hasLength(1));
    await conversation.close();
  });

  test('stops looking up after eight rounds: the ninth is told to answer, '
      'the tenth ends the turn', () async {
    final conversation = cubit(
      scope: const AssistantScope(reach: AssistantReach.library),
    );
    await conversation.open();
    for (var round = 0; round < 12; round++) {
      gateway.answers.add(
        _looksUp([
          LlmToolCall(
            id: 'call-$round',
            name: 'find_cards',
            input: const {'query': 'irregular'},
          ),
        ]),
      );
    }

    await conversation.ask('Everything?', const []);

    expect(gateway.asked, hasLength(10));
    LlmToolResult resultOf(int request) =>
        gateway.asked[request].$2.messages.last.parts.single as LlmToolResult;
    expect(resultOf(8).isError, isFalse, reason: 'the eighth round answered');
    expect(resultOf(9).isError, isTrue);
    expect(resultOf(9).content, contains('answer with what you found'));

    final turn = conversation.state.turns.single;
    expect(TurnView.of(turn.messages).stoppedEarly, isTrue);
    expect(
      turn.messages.last.parts.single,
      isA<LlmToolResult>().having((result) => result.isError, 'isError', true),
      reason: 'every call answered, so a follow-up is still well formed',
    );
    expect(await conversations.turnsOf('conversation-001'), hasLength(1));
    await conversation.close();
  });

  test(
    "answers on a device that can't seal, but keeps nothing (D52)",
    () async {
      kept.sealing = false;
      final conversation = cubit();
      await conversation.open();
      expect(conversation.state.keeps, isFalse);
      gateway.answers
        ..add(_says('One.'))
        ..add(_says('Two.'));

      await conversation.ask('First?', const []);
      await conversation.ask('And then?', const []);

      expect(conversation.state.turns, hasLength(2));
      expect(conversation.state.id, isNull);
      expect(gateway.asked.last.$2.messages, hasLength(3));
      expect(kept.written, isEmpty);
      await conversation.close();
    },
  );

  test('a question that fails keeps nothing and can be asked again', () async {
    final conversation = cubit();
    await conversation.open();
    gateway.failing = const AssistantFailed(AssistantProblem.limitReached);

    await conversation.ask('Why?', const []);

    final unanswered = conversation.state.unanswered!;
    expect(unanswered.failure?.problem, AssistantProblem.limitReached);
    expect(conversation.state.turns, isEmpty);
    expect(kept.written, isEmpty);

    gateway
      ..failing = null
      ..answers.add(_says('Because.'));
    await conversation.retry();

    expect(conversation.state.unanswered, isNull);
    expect(
      TurnView.of(conversation.state.turns.single.messages).question,
      'Why?',
    );
    expect(await conversations.all(), hasLength(1));
    await conversation.close();
  });

  test('a question stopped keeps nothing and can be asked again', () async {
    final slow = _SlowGateway();
    final conversation = cubit(asking: slow);
    await conversation.open();

    final asking = conversation.ask('Why?', const []);
    await Future<void>.delayed(Duration.zero);
    slow.answer.add(const LlmTextDelta('Becau'));
    await Future<void>.delayed(Duration.zero);
    expect(conversation.state.asking?.text, 'Becau');

    await conversation.stop();
    await asking;

    expect(conversation.state.asking, isNull);
    expect(conversation.state.unanswered?.failure, isNull);
    expect(conversation.state.turns, isEmpty);
    expect(kept.written, isEmpty);
    expect(slow.answer.hasListener, isFalse);
    await conversation.close();
  });

  test('closing stops the answer on its way', () async {
    final slow = _SlowGateway();
    final conversation = cubit(asking: slow);
    await conversation.open();

    unawaited(conversation.ask('Why?', const []));
    await Future<void>.delayed(Duration.zero);
    expect(slow.answer.hasListener, isTrue);

    await conversation.close();

    expect(slow.answer.hasListener, isFalse);
    expect(kept.written, isEmpty);
  });

  test('continues a kept conversation, its turns sent along', () async {
    final id = await conversations.start(
      question: 'First?',
      assistant: const AssistantRef(id: 'claude'),
      scope: const AssistantScope(),
    );
    await conversations.keep(id, [
      LlmMessage.user(const [LlmText('First?')]),
      LlmMessage.assistant(const [LlmText('One.')]),
    ], _usage);
    final conversation = cubit(conversationId: id);
    expect(conversation.state.reading, isTrue);

    await conversation.open();

    expect(conversation.state.reading, isFalse);
    expect(conversation.state.turns, hasLength(1));
    gateway.answers.add(_says('Two.'));
    await conversation.ask('And then?', const []);
    expect(gateway.asked.single.$2.messages, hasLength(3));
    expect(await conversations.all(), hasLength(1));
    expect(await conversations.turnsOf(id), hasLength(2));
    await conversation.close();
  });

  test('asks nothing without an assistant to ask, as for a conversation '
      'whose assistant has gone', () async {
    final conversation = cubit(choice: null);
    await conversation.open();

    await conversation.ask('Still there?', const []);

    expect(gateway.asked, isEmpty);
    expect(conversation.state.asking, isNull);
    await conversation.close();
  });

  test('a question of parts alone is titled by the first', () async {
    final conversation = cubit();
    await conversation.open();
    gateway.answers.add(_says('A verb.'));

    await conversation.ask('', const [
      AssistantPart(kind: AssistantPartKind.front, text: 'する'),
    ]);

    expect((await conversations.all()).single.title, 'する');
    await conversation.close();
  });

  test('a conversation for a task tells the model so with every question, '
      'and is kept with it and the title it was given (D53)', () async {
    final conversation = cubit(task: AssistantTask.explain, title: '日');
    await conversation.open();
    gateway.answers
      ..add(_says('It is the sun.'))
      ..add(_says('Also a day.'));

    await conversation.ask('Why is this the answer?', const [
      AssistantPart(kind: AssistantPartKind.front, text: '日'),
    ]);
    await conversation.ask('And the other meaning?', const []);

    for (final (_, request) in gateway.asked) {
      expect(request.system, contains('got this card wrong'));
    }
    final kept = (await conversations.all()).single;
    expect(kept.title, '日');
    expect(kept.task, AssistantTask.explain);
    await conversation.close();
  });

  test(
    "checking tells the model the studyset's language and the app's",
    () async {
      lookups = AssistantLookups(
        studysets: () async => [
          Studyset(
            id: 'ja',
            content: StudysetContent(
              title: 'Japanese',
              description: RichContent.empty(),
              frontLanguage: 'ja',
              backLanguage: 'en',
            ),
          ),
          Studyset(
            id: 'verbs',
            parentId: 'ja',
            content: StudysetContent(
              title: 'Verbs',
              description: RichContent.empty(),
            ),
          ),
        ],
        cardsOf: (_) async => const [],
        notesOf: (_) async => const [],
        pdfsOf: (_) async => const [],
        files: FakeAssistantFiles(),
      );
      final conversation = cubit(
        task: AssistantTask.check,
        scope: const AssistantScope(studysetId: 'verbs'),
      );
      await conversation.open();
      gateway.answers.add(_says('Nothing is wrong.'));

      await conversation.ask('私は学生です。', const []);

      final system = gateway.asked.single.$2.system;
      expect(system, contains('the language tagged ja'));
      expect(system, contains('Answer in the language tagged en'));
      expect((await conversations.all()).single.title, '私は学生です。');
      await conversation.close();
    },
  );
  group('images (D12)', () {
    final files = FakeAssistantFiles()
      ..images['img-1'] = LlmImage(
        mediaType: 'image/png',
        bytes: Uint8List.fromList([1, 2, 3]),
      )
      ..pages['p-genki'] = {2: 'A table of verbs.'};
    final pictured = AssistantLookups(
      studysets: () async => [_verbs],
      cardsOf: (_) async => const [],
      notesOf: (_) async => const [],
      pdfsOf: (_) async => [
        const PdfSource(
          id: 'p-genki',
          studysetId: 'verbs',
          content: PdfSourceContent(
            title: 'Genki I',
            fileName: 'genki.pdf',
            assetId: 'asset-genki',
            pageCount: 12,
          ),
        ),
      ],
      files: files,
    );
    const library = AssistantScope(reach: AssistantReach.library);
    const viewPage = LlmToolCall(
      id: 'call-page',
      name: 'view_pdf_page',
      input: {'id': 'p-genki', 'page': 2},
    );
    const asked = AskedImage(
      kind: LookupKind.pageImage,
      title: 'Genki I',
      number: 2,
      pdfId: 'p-genki',
    );
    const chosenImage = AssistantPart(
      kind: AssistantPartKind.image,
      text: 'img-1',
      number: 1,
    );

    setUp(() {
      final working = lookups;
      lookups = pictured;
      addTearDown(() => lookups = working);
    });

    List<LlmImage> imagesIn(List<LlmMessage> messages) => [
      for (final message in messages) ...message.parts.whereType<LlmImage>(),
    ];

    /// Asks [conversation] [question], answering the image the model asks
    /// to see with [answer] once it is asked; the image asked about.
    Future<AskedImage?> askApproving(
      ConversationCubit conversation,
      String question,
      void Function() answer,
    ) async {
      AskedImage? approving;
      final listening = conversation.stream.listen((state) {
        if (state.asking?.approving case final image? when approving == null) {
          approving = image;
          answer();
        }
      });
      await conversation.ask(question, const []);
      await listening.cancel();
      return approving;
    }

    test('an image chosen goes along to an assistant reading images, and '
        'is kept as a mark, so a follow-up goes without it', () async {
      final conversation = cubit(choice: const GrantedAssistant(_seeing));
      await conversation.open();
      gateway.answers
        ..add(_says('A cat.'))
        ..add(_says('Grey.'));

      await conversation.ask('What is it?', const [chosenImage]);

      final question = gateway.asked.single.$2.messages.single;
      expect(imagesIn([question]).single.bytes, [1, 2, 3]);
      expect(imagesIn(conversation.state.turns.single.messages), isEmpty);
      final saved = (await conversations.all()).single;
      expect(
        imagesIn((await conversations.turnsOf(saved.id)).single.messages),
        isEmpty,
      );

      await conversation.ask('Which colour?', const []);
      expect(imagesIn(gateway.asked.last.$2.messages), isEmpty);
      expect(
        TurnView.of(conversation.state.turns.first.messages).sent,
        [
          const AssistantPart(
            kind: AssistantPartKind.image,
            text: '',
            number: 1,
          ),
        ],
      );
      await conversation.close();
    });

    test('an image chosen never goes to an assistant not reading them, nor '
        'is it said to', () async {
      final conversation = cubit();
      await conversation.open();
      gateway.answers.add(_says('Hello.'));

      await conversation.ask('Hi', const [chosenImage]);

      final question = gateway.asked.single.$2.messages.single;
      expect(imagesIn([question]), isEmpty);
      expect(question.text, isNot(contains('image')));

      // Alone, it is no question at all.
      await conversation.ask('', const [chosenImage]);
      expect(gateway.asked, hasLength(1));
      await conversation.close();
    });

    test('an image chosen that cannot be had is said to be missing', () async {
      final conversation = cubit(choice: const GrantedAssistant(_seeing));
      await conversation.open();
      gateway.answers.add(_says('I see nothing.'));

      await conversation.ask('What is it?', const [
        AssistantPart(kind: AssistantPartKind.image, text: 'gone', number: 1),
      ]);

      final question = gateway.asked.single.$2.messages.single;
      expect(imagesIn([question]), isEmpty);
      expect(question.text, contains(imageNotHad));
      await conversation.close();
    });

    test(
      'what shows images is offered only to an assistant reading them',
      () async {
        for (final (choice, offered) in [
          (const GrantedAssistant(_seeing), true),
          (const GrantedAssistant(_claude), false),
        ]) {
          final conversation = cubit(scope: library, choice: choice);
          await conversation.open();
          gateway.answers.add(_says('Yes.'));
          await conversation.ask('Any figures?', const []);
          expect(
            [for (final tool in gateway.asked.last.$2.tools) tool.name],
            offered
                ? contains('view_pdf_page')
                : isNot(contains('view_pdf_page')),
          );
          await conversation.close();
        }
      },
    );

    test('a page the model asks to see goes once the person approves it, '
        'after the results', () async {
      final conversation = cubit(
        scope: library,
        choice: const GrantedAssistant(_seeing),
      );
      await conversation.open();
      gateway.answers
        ..add(_looksUp([viewPage]))
        ..add(_says('The table lists godan verbs.'));

      final approving = await askApproving(
        conversation,
        'What does page 2 show?',
        () => conversation.approveImage(approved: true),
      );

      expect(approving, asked);
      final shown = gateway.asked.last.$2.messages.last.parts;
      expect(shown, hasLength(3));
      expect((shown[0] as LlmToolResult).isError, isFalse);
      expect((shown[1] as LlmText).text, asked.label);
      expect((shown[2] as LlmImage).mediaType, 'image/png');
      expect(files.drawn, ['p-genki:2']);
      final turn = conversation.state.turns.single;
      expect(imagesIn(turn.messages), isEmpty);
      expect(
        TurnView.of(turn.messages).lookups,
        [const AssistantLookup(kind: LookupKind.pageImage, found: 1)],
      );
      await conversation.close();
    });

    test('refused, the model is told so and sees nothing', () async {
      files.drawn.clear();
      final conversation = cubit(
        scope: library,
        choice: const GrantedAssistant(_seeing),
      );
      await conversation.open();
      gateway.answers
        ..add(_looksUp([viewPage]))
        ..add(_says('Without it, I cannot say.'));

      await askApproving(
        conversation,
        'What does page 2 show?',
        () => conversation.approveImage(approved: false),
      );

      final results = gateway.asked.last.$2.messages.last.parts;
      final result = results.single as LlmToolResult;
      expect(result.isError, isTrue);
      expect(result.content, contains('chose not to show it'));
      expect(imagesIn(gateway.asked.last.$2.messages), isEmpty);
      expect(files.drawn, isEmpty);
      await conversation.close();
    });

    test('stopped while asked, the question goes no further', () async {
      final conversation = cubit(
        scope: library,
        choice: const GrantedAssistant(_seeing),
      );
      await conversation.open();
      gateway.answers
        ..add(_looksUp([viewPage]))
        ..add(_says('Never asked.'));

      await askApproving(
        conversation,
        'What does page 2 show?',
        () => unawaited(conversation.stop()),
      );

      expect(gateway.asked, hasLength(1));
      expect(conversation.state.asking, isNull);
      expect(conversation.state.unanswered?.failure, isNull);
      expect(conversation.state.turns, isEmpty);
      await conversation.close();
    });

    test('an image out of reach is never asked about', () async {
      final conversation = cubit(
        scope: const AssistantScope(
          reach: AssistantReach.studyset,
          studysetId: 'elsewhere',
        ),
        choice: const GrantedAssistant(_seeing),
      );
      await conversation.open();
      gateway.answers
        ..add(_looksUp([viewPage]))
        ..add(_says('Nothing there.'));

      final approving = await askApproving(
        conversation,
        'What does page 2 show?',
        () => fail('asked to approve an image out of reach'),
      );

      expect(approving, isNull);
      final result =
          gateway.asked.last.$2.messages.last.parts.single as LlmToolResult;
      expect(result.isError, isTrue);
      await conversation.close();
    });
  });
}
