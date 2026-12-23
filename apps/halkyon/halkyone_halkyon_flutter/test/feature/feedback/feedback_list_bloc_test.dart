import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/feedback_list_bloc.dart';

/// The author's inbox shows what they do at once: a thread read, a
/// decision taken; accepting a suggestion waits, as it changes content.
void main() {
  late FakeFeedbackWriteGateway written;
  late FakeFeedbackServerGateway server;
  late FeedbackListBloc bloc;

  final report = FeedbackThread(
    threadId: 'thread-1',
    publicId: 'pub-1',
    studysetTitle: 'Japanese',
    location: 'halkyon.eu/@alice/japanese',
    kind: FeedbackKind.report,
    writer: const PublicPerson(handle: 'bob'),
    target: const FeedbackTarget(
      kind: FeedbackTargetKind.card,
      item: 'card-1',
      version: 2,
    ),
    createdAt: DateTime.utc(2026, 10, 9),
    category: ReportCategory.typo,
    body: '猫 is misspelt.',
    forMe: true,
    unseen: true,
  );

  FeedbackThread shown() => bloc.state.byId('thread-1')!;

  setUp(() async {
    written = FakeFeedbackWriteGateway();
    server = FakeFeedbackServerGateway(threads: [report]);
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    addTearDown(assets.dispose);
    bloc = FeedbackListBloc(
      FeedbackRepository(
        written,
        server,
        CardRepository(FakeCardGateway()),
        NoteRepository(FakeNoteGateway()),
        LearningPathRepository(FakeLearningPathGateway()),
        assets,
        FakeFeedbackEnvelopes(),
      ),
    )..add(const FeedbackListEventLoaded());
    addTearDown(bloc.close);
    await expectLater(
      bloc.stream,
      emitsThrough(
        isA<FeedbackListState>().having(
          (state) => state.status,
          'status',
          FeedbackListStatus.ready,
        ),
      ),
    );
  });

  test('a thread opened is read at once; where the instance fails to '
      'record it, nobody is told', () async {
    final hold = server.holdSeen = Completer<void>();
    server.fail = Exception('offline');

    bloc.add(FeedbackListEventOpened(report));
    await pumpEventQueue();
    expect(shown().unseen, isFalse);

    hold.complete();
    await pumpEventQueue();
    expect(bloc.state.outcome, isNull);
  });

  test('a thread closed shows closed before the decision is written; one '
      "that isn't written is open again, and the person told", () async {
    final hold = written.holdDecisions = Completer<void>();

    bloc.add(FeedbackListEventDecided(report, FeedbackDecision.closed));
    await pumpEventQueue();
    expect(shown().status, FeedbackStatus.closed);
    expect(written.decisions, isEmpty);
    hold.complete();
    await pumpEventQueue();
    expect(written.decisions.single.decision, FeedbackDecision.closed);

    written
      ..holdDecisions = null
      ..failDecisions = Exception('disk full');
    bloc.add(FeedbackListEventDecided(report, FeedbackDecision.hidden));
    await expectLater(
      bloc.stream,
      emitsThrough(
        isA<FeedbackListState>().having(
          (state) => state.outcome,
          'outcome',
          FeedbackOutcome.failed,
        ),
      ),
    );
    expect(shown().hidden, isFalse);
  });
}
