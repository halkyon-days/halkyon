import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/bloc/discussion_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/bloc/discussion_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';

import '../../support/fake_discussion_gateway.dart';

const card = DiscussionTarget(
  kind: DiscussionTargetKind.card,
  item: 'card-1',
  version: 2,
);

/// Rich text holding an image of the person's own files.
RichContent withImage() => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'image',
        'data': {'url': 'asset:1234'},
      },
    ],
  },
});

Matcher refused(DiscussionRefusal reason) => throwsA(
  isA<DiscussionRefusedException>().having(
    (error) => error.reason,
    'reason',
    reason,
  ),
);

void main() {
  group('DiscussionRepository', () {
    test('refuses blank text, a blank title or comment, and images or '
        'sounds, before asking the instance', () async {
      final gateway = FakeDiscussionGateway();
      final repository = DiscussionRepository(gateway);
      addTearDown(repository.dispose);

      await expectLater(
        repository.ask('pub-1', card, 'Why?', RichContent.empty()),
        refused(DiscussionRefusal.empty),
      );
      await expectLater(
        repository.ask('pub-1', card, '  ', RichContent.plain('Why?')),
        refused(DiscussionRefusal.empty),
      );
      await expectLater(
        repository.ask('pub-1', card, 'Why?', withImage()),
        refused(DiscussionRefusal.withFiles),
      );
      await expectLater(
        repository.answer('q0', withImage()),
        refused(DiscussionRefusal.withFiles),
      );
      await expectLater(
        repository.comment('q0', ' '),
        refused(DiscussionRefusal.empty),
      );
      expect(gateway.questions, isEmpty);
    });

    test('says when the person wrote something, so lists read anew', () async {
      final gateway = FakeDiscussionGateway();
      final repository = DiscussionRepository(gateway);
      addTearDown(repository.dispose);
      var changes = 0;
      repository.changes.listen((_) => changes++);

      final id = await repository.ask(
        'pub-1',
        card,
        ' Meaning of は? ',
        RichContent.plain('Why は?'),
      );
      await repository.comment(id, 'Bump.');
      await pumpEventQueue();

      expect(changes, 2);
      expect(gateway.questions[id]!.question.title, 'Meaning of は?');
    });
  });

  group('DiscussionListBloc', () {
    test('reads the questions of a topic, says whether the person may ask, '
        'and finds questions by their titles', () async {
      final gateway = FakeDiscussionGateway()
        ..addQuestion('Meaning of は', topics: {'root', 'grammar'})
        ..addQuestion('Reading of 生', topics: {'root', 'kanji'});
      final repository = DiscussionRepository(gateway);
      final bloc = DiscussionListBloc(
        repository,
        publicId: 'pub-1',
        topic: 'grammar',
      )..add(const DiscussionListEventLoaded());
      addTearDown(() async {
        await bloc.close();
        await repository.dispose();
      });

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionListState>().having(
            (state) => state.status,
            'status',
            DiscussionListStatus.ready,
          ),
        ),
      );
      expect(
        [for (final summary in bloc.state.questions) summary.title],
        [
          'Meaning of は',
        ],
      );
      expect(bloc.state.askRefusal, isNull);

      bloc.add(const DiscussionListEventQueryChanged('生'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionListState>().having(
            (state) => state.questions,
            'questions',
            isEmpty,
          ),
        ),
      );
    });

    test('asks a question and says which, or why it was refused', () async {
      final gateway = FakeDiscussionGateway();
      final repository = DiscussionRepository(gateway);
      final bloc = DiscussionListBloc(repository, publicId: 'pub-1');
      addTearDown(() async {
        await bloc.close();
        await repository.dispose();
      });

      bloc.add(
        DiscussionListEventAsked(card, 'Why?', RichContent.plain('Why は?')),
      );
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionListState>().having(
            (state) => state.asked,
            'asked',
            isNotNull,
          ),
        ),
      );
      expect(gateway.questions[bloc.state.asked]!.target, card);

      gateway.refusal = DiscussionRefusal.noProfile;
      bloc.add(
        DiscussionListEventAsked(card, 'Again?', RichContent.plain('Hm.')),
      );
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionListState>().having(
            (state) => state.refusal,
            'refusal',
            DiscussionRefusal.noProfile,
          ),
        ),
      );
    });

    test('without a studyset, reads the inbox', () async {
      final gateway = FakeDiscussionGateway(author: true)
        ..addQuestion('Meaning of は');
      final repository = DiscussionRepository(gateway);
      final bloc = DiscussionListBloc(repository)
        ..add(const DiscussionListEventLoaded());
      addTearDown(() async {
        await bloc.close();
        await repository.dispose();
      });

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionListState>().having(
            (state) => state.questions.length,
            'questions',
            1,
          ),
        ),
      );
      expect(bloc.state.questions.single.unseen, isTrue);
    });
  });

  group('DiscussionBloc', () {
    DiscussionBloc blocOf(FakeDiscussionGateway gateway, String questionId) {
      final repository = DiscussionRepository(gateway);
      final bloc = DiscussionBloc(repository, questionId: questionId);
      addTearDown(() async {
        await bloc.close();
        await repository.dispose();
      });
      return bloc;
    }

    test('reads the discussion and marks it read', () async {
      final gateway = FakeDiscussionGateway();
      final question = gateway.addQuestion('Meaning of は').question.id;
      final bloc = blocOf(gateway, question)
        ..add(const DiscussionEventLoaded());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionState>().having(
            (state) => state.status,
            'status',
            DiscussionStatus.ready,
          ),
        ),
      );
      await pumpEventQueue();
      expect(bloc.state.discussion!.question.title, 'Meaning of は');
      expect(gateway.seen, [question]);
    });

    test('answers and accepts, reading anew each time; a refusal says '
        'why', () async {
      const bob = PublicPerson(handle: 'bob');
      final gateway = FakeDiscussionGateway(me: bob);
      // Bob asks: the fake's asker by default.
      final question = gateway.addQuestion('Meaning of は').question.id;
      final bloc = blocOf(gateway, question)
        ..add(const DiscussionEventLoaded())
        ..add(DiscussionEventAnswered(RichContent.plain('Topic marker.')));

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionState>().having(
            (state) => state.outcome,
            'outcome',
            DiscussionOutcome.answered,
          ),
        ),
      );
      final answer = bloc.state.discussion!.answers.single;
      expect(answer.mine, isTrue);

      bloc.add(DiscussionEventAccepted(answer.id));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionState>().having(
            (state) => state.discussion?.acceptedAnswerId,
            'accepted',
            answer.id,
          ),
        ),
      );

      gateway.refusal = DiscussionRefusal.tooMany;
      bloc.add(const DiscussionEventCommented('q0', 'More!'));
      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionState>()
              .having(
                (state) => state.outcome,
                'outcome',
                DiscussionOutcome.refused,
              )
              .having(
                (state) => state.refusal,
                'refusal',
                DiscussionRefusal.tooMany,
              ),
        ),
      );
    });

    group('accepting, hiding and deleting show at once', () {
      const bob = PublicPerson(handle: 'bob');
      late FakeDiscussionGateway gateway;
      late DiscussionBloc bloc;
      final answer = DiscussionPost(
        id: 'a1',
        kind: DiscussionPostKind.answer,
        createdAt: DateTime.utc(2026, 10, 16),
        by: const PublicPerson(handle: 'ann'),
        content: RichContent.plain('Topic marker.'),
      );

      Future<void> outcome(DiscussionOutcome outcome) => expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionState>().having(
            (state) => state.outcome,
            'outcome',
            outcome,
          ),
        ),
      );

      setUp(() async {
        gateway = FakeDiscussionGateway(me: bob, author: true);
        final question = gateway
            .addQuestion('Meaning of は', answers: [answer])
            .question
            .id;
        bloc = blocOf(gateway, question)..add(const DiscussionEventLoaded());
        await expectLater(
          bloc.stream,
          emitsThrough(
            isA<DiscussionState>().having(
              (state) => state.status,
              'status',
              DiscussionStatus.ready,
            ),
          ),
        );
      });

      test(
        'accepted before the instance answers, nothing waiting on it',
        () async {
          final hold = gateway.hold = Completer<void>();

          bloc.add(const DiscussionEventAccepted('a1'));
          await pumpEventQueue();
          expect(bloc.state.discussion!.acceptedAnswerId, 'a1');
          expect(bloc.state.busy, isFalse);

          hold.complete();
          await outcome(DiscussionOutcome.accepted);
          expect(bloc.state.discussion!.acceptedAnswerId, 'a1');
        },
      );

      test('the instance out of reach, an answer accepted, a post hidden or '
          'deleted is as it was again, and the person told', () async {
        final hold = gateway.hold = Completer<void>();
        gateway.fail = Exception('offline');

        bloc.add(const DiscussionEventAccepted('a1'));
        await pumpEventQueue();
        expect(bloc.state.discussion!.acceptedAnswerId, 'a1');
        hold.complete();
        await outcome(DiscussionOutcome.failed);
        expect(bloc.state.discussion!.acceptedAnswerId, isNull);

        bloc.add(const DiscussionEventHidden('a1', hidden: true));
        await outcome(DiscussionOutcome.failed);
        expect(bloc.state.discussion!.answers.single.hidden, isFalse);

        bloc.add(const DiscussionEventDeleted('a1'));
        await outcome(DiscussionOutcome.failed);
        expect(bloc.state.discussion!.answers.single.deleted, isFalse);
      });
    });

    test('a discussion gone or not the person’s to see is missing', () async {
      final bloc = blocOf(FakeDiscussionGateway(), 'nothing')
        ..add(const DiscussionEventLoaded());

      await expectLater(
        bloc.stream,
        emitsThrough(
          isA<DiscussionState>().having(
            (state) => state.status,
            'status',
            DiscussionStatus.missing,
          ),
        ),
      );
    });
  });
}
