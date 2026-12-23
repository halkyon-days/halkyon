import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/pdf_list_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_deletions.dart';

Uint8List pdf(String text) => Uint8List.fromList(utf8.encode('%PDF-1.7 $text'));

void main() {
  late AssetRepository assets;
  late PdfSourceRepository pdfs;
  late PdfDeletions deletions;
  late CardRepository cards;
  late NoteRepository notes;
  late PdfListBloc bloc;

  setUp(() {
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    deletions = PdfDeletions(pdfs, undoWindow: const Duration(hours: 1));
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
  });
  tearDown(() async {
    await bloc.close();
    await deletions.dispose();
    await pdfs.dispose();
    await cards.dispose();
    await notes.dispose();
    await assets.dispose();
  });

  void start() => bloc = PdfListBloc(
    pdfs,
    deletions,
    cards,
    notes,
    assets,
    'japanese',
  )..add(const PdfListEventStarted());

  Future<PdfListState> until(bool Function(PdfListState) test) =>
      test(bloc.state)
      ? Future.value(bloc.state)
      : bloc.stream.firstWhere(test);

  Future<String> add(String name, [String text = '']) async =>
      (await pdfs.import(
        'japanese',
        bytes: pdf(text.isEmpty ? name : text),
        fileName: '$name.pdf',
      ) as PdfImported).id;

  test("lists the studyset's PDFs with their cards, notes, size and how far "
      'they are read', () async {
    final grammar = await add('Grammar', 'a longer grammar file');
    await add('Kana');
    await pdfs.reached(grammar, 7);
    await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('は'),
        back: RichContent.plain('topic'),
        source: (pdfId: grammar, page: 3),
      ),
    );
    await notes.create(
      'japanese',
      NoteContent(
        body: RichContent.plain('p. 3'),
        source: (pdfId: grammar, page: 3),
      ),
    );

    start();
    final state = await until(
      (s) => s.rows.any(
        (row) =>
            row.cards == 1 &&
            row.notes == 1 &&
            row.byteSize != null &&
            row.furthestPage != null,
      ),
    );

    // In the person's own order by default: as added, until reordered.
    expect(
      [for (final row in state.rows) row.source.content.title],
      [
        'Grammar',
        'Kana',
      ],
    );
    final row = state.rows.first;
    expect(row.cards, 1);
    expect(row.notes, 1);
    expect(row.furthestPage, 7);
    expect(row.byteSize, pdf('a longer grammar file').length);
  });

  test('sorts by name, age or size, as chosen', () async {
    await add('b', 'b');
    await add('a', 'a much larger file');
    await add('c', 'c');
    start();
    await until(
      (s) => s.rows.length == 3 && s.rows.every((r) => r.byteSize != null),
    );

    List<String> titles() => [
      for (final row in bloc.state.rows) row.source.content.title,
    ];
    bloc.add(const PdfListEventSorted(PdfSort.name));
    await until((s) => s.sort == PdfSort.name);
    expect(titles(), ['a', 'b', 'c']);
    bloc.add(const PdfListEventSorted(PdfSort.oldest));
    await until((s) => s.sort == PdfSort.oldest);
    expect(titles(), ['b', 'a', 'c']);
    bloc.add(const PdfListEventSorted(PdfSort.largest));
    await until((s) => s.sort == PdfSort.largest);
    expect(titles().first, 'a');
    bloc.add(const PdfListEventSorted(PdfSort.newest));
    await until((s) => s.sort == PdfSort.newest);
    expect(titles(), ['c', 'a', 'b']);
  });

  test("moves a PDF in the person's own order, which the other orders "
      'leave be', () async {
    await add('b', 'b');
    await add('a', 'a');
    final c = await add('c', 'c');
    start();
    await until((s) => s.rows.length == 3);
    List<String> titles() => [
      for (final row in bloc.state.rows) row.source.content.title,
    ];

    bloc.add(PdfListEventMoveRequested(c, 0));
    await until((s) => s.rows.first.source.id == c);
    expect(titles(), ['c', 'b', 'a']);

    bloc.add(const PdfListEventSorted(PdfSort.oldest));
    await until((s) => s.sort == PdfSort.oldest);
    expect(titles(), ['b', 'a', 'c']);
  });

  test('leaves out a PDF whose deletion can still be undone', () async {
    final kana = await add('Kana');
    start();
    await until((s) => s.rows.length == 1);

    deletions.delete(kana);
    await until((s) => s.rows.isEmpty);
    deletions.undo(kana);
    await until((s) => s.rows.length == 1);
  });

  group('importing', () {
    test(
      'says what came of it, a duplicate offered to be added anyway',
      () async {
        await add('Grammar', 'grammar');
        start();
        await until((s) => s.rows.length == 1);

        bloc.add(
          PdfListEventImportRequested(bytes: pdf('grammar'), fileName: 'g.pdf'),
        );
        final duplicate = await until((s) => s.importOutcome != null);
        expect(duplicate.importOutcome!.result, isA<PdfAlreadyThere>());
        expect(duplicate.importOutcome!.title, 'g');

        bloc.add(const PdfListEventImportedAgain());
        final again = await until(
          (s) => s.importOutcome?.result is PdfImported && s.rows.length == 2,
        );
        expect(again.importing, isFalse);
      },
    );

    test('refuses what is no PDF', () async {
      start();
      await until((s) => s.loaded);

      bloc.add(
        PdfListEventImportRequested(
          bytes: Uint8List.fromList(utf8.encode('text')),
          fileName: 'notes.pdf',
        ),
      );

      final state = await until((s) => s.importOutcome != null);
      expect(state.importOutcome!.result, const PdfRefused(PdfRefusal.notPdf));
      expect(state.rows, isEmpty);
    });
  });

  test('renames, sets a deadline, marks as read and starts afresh', () async {
    final kana = await add('Kana');
    await pdfs.setPageCount(kana, 40);
    start();
    await until((s) => s.rows.length == 1);

    bloc.add(PdfListEventRenamed(kana, 'Hiragana'));
    await until((s) => s.rows.single.source.content.title == 'Hiragana');
    bloc.add(PdfListEventFinished(kana));
    await until((s) => s.rows.single.furthestPage == 40);
    bloc.add(PdfListEventReadingReset(kana));
    await until((s) => s.rows.single.furthestPage == null);
  });
}
