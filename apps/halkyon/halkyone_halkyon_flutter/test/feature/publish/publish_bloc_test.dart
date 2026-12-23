import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/bloc/publish_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/release_material.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/unsettled_item.dart';

import '../../support/fake_publish_gateway.dart';
import '../../support/memory_published_store.dart';

RichContent text(String text) => RichContent.plain(text);

CardContent card(String front, String back) =>
    CardContent(front: text(front), back: text(back));

void main() {
  late FakePublishGateway publishing;
  late FakeCardGateway cardGateway;
  late CardRepository cards;
  late List<String> calls;

  /// What the sync before publishing brings, when set.
  Future<void> Function()? onSync;
  late NoteRepository notes;
  late PdfSourceRepository pdfs;

  setUp(() {
    publishing = FakePublishGateway();
    cardGateway = FakeCardGateway();
    cards = CardRepository(cardGateway);
    calls = [];
    onSync = null;
    notes = NoteRepository(FakeNoteGateway());
    pdfs = fakePdfSources(
      FakePdfSourceGateway(),
      AssetRepository(
        FakeAssetGateway(),
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
      ),
    );
  });

  tearDown(() async {
    await pdfs.dispose();
  });

  PublishBloc bloc() => PublishBloc(
    PublishRepository(publishing, MemoryPublishedStore()),
    PublicProfileRepository(
      FakePublicProfileGateway(
        profile: const PublicProfile(
          handle: 'ada',
          address: 'ada@halkyon.eu',
        ),
      ),
    ),
    cards,
    notes,
    LearningPathRepository(FakeLearningPathGateway()),
    pdfs,
    studysetId: 'japanese',
    sync: () async {
      calls.add('sync');
      await onSync?.call();
    },
  );

  /// Publishes through a started [bloc] and returns where it ends.
  Future<PublishStateReady> publish(PublishBloc bloc) async {
    bloc.add(const PublishEventStarted());
    await bloc.stream.firstWhere((state) => state is PublishStateReady);
    bloc.add(
      const PublishEventRequested(
        slug: 'japanese',
        notes: 'First lessons.',
        subtree: ['japanese'],
        tagNames: null,
      ),
    );
    return await bloc.stream.firstWhere(
      (state) => state is PublishStateReady && !state.publishing,
    ) as PublishStateReady;
  }

  /// A card in Japanese, edited on another device on [parents]' heads to
  /// [content].
  Future<String> editedElsewhere(
    CardContent mine,
    CardContent theirs,
  ) async {
    final id = await cards.create('japanese', card('猫', 'cat'));
    final created = (await cards.cardsOf('japanese')).single;
    await cards.save(created, mine);
    cardGateway.receiveRemoteRevision(
      id: 'rev-elsewhere',
      cardId: id,
      parents: created.heads,
      payload: encodeCardPayload(theirs),
    );
    return id;
  }

  test('reads the publication with the profile', () async {
    final publisher = bloc()..add(const PublishEventStarted());

    final ready = await publisher.stream.firstWhere(
      (state) => state is PublishStateReady,
    ) as PublishStateReady;

    expect(ready.publication, isNull);
    expect(ready.profile!.handle, 'ada');
    await publisher.close();
  });

  test('the material is confirmed: nothing ticked at first but what the '
      'latest release held, and what is not ticked stays out, as does '
      'what the sync brings unseen (ADR 0044, D9)', () async {
    final particles = (await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    )).noteId;
    final verbs = (await notes.create(
      'kanji',
      NoteContent(title: 'Verbs', body: RichContent.empty()),
    )).noteId;
    final book = await pdfs.add(
      'japanese',
      const PdfSourceContent(
        title: 'A book',
        fileName: 'book.pdf',
        assetId: 'asset',
      ),
    );
    final readMe = await pdfs.add(
      'kanji',
      const PdfSourceContent(
        title: 'Read me',
        fileName: 'read-me.md',
        assetId: 'other',
        kind: FileKind.markdown,
      ),
    );
    publishing.released['japanese'] = {book};
    final publisher = bloc()..add(const PublishEventStarted());
    await publisher.stream.firstWhere((state) => state is PublishStateReady);

    publisher.add(
      const PublishEventMaterialAsked(subtree: ['japanese', 'kanji']),
    );
    final asked = await publisher.stream.firstWhere(
      (state) => state is PublishStateReady && state.material != null,
    ) as PublishStateReady;
    final choice = asked.material!;
    expect(choice.items, [
      MaterialItem(
        id: particles,
        kind: MaterialKind.note,
        title: 'Particles',
        studysetId: 'japanese',
      ),
      MaterialItem(
        id: book,
        kind: MaterialKind.pdf,
        title: 'A book',
        studysetId: 'japanese',
      ),
      MaterialItem(
        id: verbs,
        kind: MaterialKind.note,
        title: 'Verbs',
        studysetId: 'kanji',
      ),
      MaterialItem(
        id: readMe,
        kind: MaterialKind.file,
        title: 'Read me',
        studysetId: 'kanji',
      ),
    ]);
    expect(choice.ticked, {book});

    publisher.add(PublishEventMaterialChosen(choice.toggled(verbs)));
    await publisher.stream.firstWhere(
      (state) =>
          state is PublishStateReady &&
          (state.material?.ticked.contains(verbs) ?? false),
    );
    late String unseen;
    onSync = () async => unseen = (await notes.create(
      'japanese',
      NoteContent(title: 'From the other device', body: RichContent.empty()),
    )).noteId;
    publisher.add(
      const PublishEventRequested(
        slug: 'japanese',
        notes: '',
        subtree: ['japanese', 'kanji'],
        tagNames: null,
      ),
    );
    final ready = await publisher.stream.firstWhere(
      (state) => state is PublishStateReady && state.outcome != null,
    ) as PublishStateReady;

    expect(ready.outcome, PublishOutcome.published);
    expect(publishing.publishes.single.leftOut.toSet(), {
      particles,
      readMe,
      unseen,
    });
    // Asked again for the next release.
    expect(ready.material, isNull);
    await publisher.close();
  });

  test('syncs before publishing: the instance builds the release from what '
      'it holds', () async {
    final publisher = bloc();

    final ready = await publish(publisher);

    expect(ready.outcome, PublishOutcome.published);
    expect(ready.publication!.latest!.version, 1);
    expect(calls, ['sync']);
    expect(publishing.publishes.single.notes, 'First lessons.');
    await publisher.close();
  });

  test('changes from two devices that merge are saved merged, and '
      'publishing tries again', () async {
    final id = await editedElsewhere(card('ねこ', 'cat'), card('猫', 'a cat'));
    publishing.refusals.add(
      PublishRefused(PublishProblem.conflicts, items: [id]),
    );
    final publisher = bloc();

    final ready = await publish(publisher);

    expect(ready.outcome, PublishOutcome.published);
    expect(publishing.publishes, hasLength(2));
    expect(cardGateway.written.last.parents, hasLength(2));
    expect((await cards.cardsOf('japanese')).single.heads, hasLength(1));
    expect(calls, ['sync', 'sync']);
    await publisher.close();
  });

  test('changes that differ on the same side are left to the person, '
      'named', () async {
    final id = await editedElsewhere(card('猫', 'a cat'), card('猫', 'the cat'));
    final written = cardGateway.written.length;
    publishing.refusals.add(
      PublishRefused(PublishProblem.conflicts, items: [id]),
    );
    final publisher = bloc();

    final ready = await publish(publisher);

    expect(ready.problem, PublishProblem.conflicts);
    expect(ready.unsettled, [
      UnsettledItem(
        kind: UnsettledKind.card,
        id: id,
        studysetId: 'japanese',
        title: '猫',
      ),
    ]);
    expect(publishing.publishes, hasLength(1));
    expect(cardGateway.written, hasLength(written));
    await publisher.close();
  });

  test('a refusal says why; an instance out of reach, that nothing was '
      'published', () async {
    publishing.refusals.add(PublishRefused(PublishProblem.nothingChanged));
    final publisher = bloc();

    expect((await publish(publisher)).problem, PublishProblem.nothingChanged);

    publishing.fail = Exception('offline');
    publisher.add(
      const PublishEventRequested(
        slug: 'japanese',
        notes: '',
        subtree: [],
        tagNames: null,
      ),
    );
    final failed = await publisher.stream.firstWhere(
      (state) => state is PublishStateReady && !state.publishing,
    ) as PublishStateReady;
    expect(failed.outcome, PublishOutcome.failed);
    expect(failed.publication, isNull);
    await publisher.close();
  });

  group('A name from a title', () {
    test('is lower-case letters and digits with hyphens between', () {
      expect(slugFrom('Japanese'), 'japanese');
      expect(slugFrom('  N5 — Kanji & Kana! '), 'n5-kanji-kana');
      expect(slugFrom('Japanisch für Anfänger'), 'japanisch-fuer-anfaenger');
      expect(slugFrom('Café crème'), 'cafe-creme');
    });

    test('is empty for a title without Latin letters or digits', () {
      expect(slugFrom('日本語'), '');
    });

    test('is at most 50 characters, never ending in a hyphen', () {
      final slug = slugFrom('${'a' * 49} b');
      expect(slug, 'a' * 49);
    });
  });
}
