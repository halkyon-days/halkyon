import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/published_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/book_uses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';

import '../../support/fake_explore_gateway.dart';
import '../../support/fake_jellyfin.dart';
import '../../support/sample_episode.dart';

/// Which books are in use (Halkyon's ADR 0048, D6): a book downloaded on
/// this device matched by its file's SHA-256 against the person's own
/// files, readable and sealed alike, and nothing for one not downloaded
/// here (Q1: the hash alone).
void main() {
  final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 Genki'));
  const genki = JellyfinItem(
    id: 'book-pdf',
    name: 'Genki I',
    kind: JellyfinItemKind.book,
    format: 'pdf',
  );
  const other = JellyfinItem(
    id: 'book-other',
    name: 'Other',
    kind: JellyfinItemKind.book,
    format: 'pdf',
  );

  late FakeStudysetGateway studysetGateway;
  late AssetRepository assets;
  late PdfSourceRepository pdfs;
  late JellyfinBooks books;
  late BookUses uses;
  late FakeExploreGateway explore;

  void studyset(String id, String title) => studysetGateway.receiveRemoteChange(
    id,
    encodeStudysetPayload(
      StudysetContent(title: title, description: RichContent.empty()),
    ),
  );

  setUp(() {
    studysetGateway = FakeStudysetGateway();
    studyset('japanese', 'Japanese');
    studyset('private', 'Private notes');
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(keys: {'private': 'key-1'}),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    final gateway = FakeJellyfinGateway()
      ..files['book-pdf'] = pdf
      ..files['book-other'] = Uint8List.fromList(utf8.encode('%PDF- other'));
    books = JellyfinBooks(
      JellyfinRepository(
        (_) => gateway,
        signedInJellyfin(),
        deviceName: 'Test',
        appVersion: '1',
      ),
      MemoryFileCache(),
      MemoryDocumentShelf().document('jellyfin_books.json'),
    );
    explore = FakeExploreGateway();
    uses = BookUses(
      books,
      assets,
      pdfs,
      StudysetRepository(studysetGateway),
      PublishedFiles(explore),
    );
  });
  tearDown(() async {
    await pdfs.dispose();
    await assets.dispose();
  });

  Future<bool> never(int bytes) async => false;

  test('a book downloaded here is in the studysets whose files hold it, '
      'a readable one by its hash', () async {
    await books.fileOf(genki, askOnMobileData: never);
    await pdfs.import('japanese', bytes: pdf, fileName: 'Genki I.pdf');

    final found = await uses.of([genki, other]);

    expect(found, {
      'book-pdf': const BookUse(studysets: ['Japanese']),
    });
  });

  test("a private studyset's sealed file is matched by the hash of what "
      'it seals, on the device alone', () async {
    await books.fileOf(genki, askOnMobileData: never);
    await pdfs.import('private', bytes: pdf, fileName: 'Genki I.pdf');

    expect((await uses.of([genki]))['book-pdf']?.studysets, [
      'Private notes',
    ]);
  });

  test('a book never downloaded here is in no studyset, even where one '
      'holds the same file', () async {
    await pdfs.import('japanese', bytes: pdf, fileName: 'Genki I.pdf');

    expect(await uses.of([genki]), isEmpty);
  });

  test('a PDF deleted, or of a studyset deleted, counts for nothing', () async {
    await books.fileOf(genki, askOnMobileData: never);
    final imported = await pdfs.import(
      'japanese',
      bytes: pdf,
      fileName: 'Genki I.pdf',
    );
    await pdfs.delete((imported as PdfImported).id);

    expect(await uses.of([genki]), isEmpty);
  });

  group('on Explore (D9)', () {
    String hashOf(Uint8List bytes) => sha256.convert(bytes).toString();

    test('a book downloaded here is on Explore where a latest release holds '
        'its file, the instance asked by five characters of its hash '
        'alone', () async {
      final hash = hashOf(pdf);
      explore.onExplore.addAll([
        PublishedFileOnExplore(
          sha256: hash,
          publicId: 'pub-1',
          title: 'Genki, chapter by chapter',
          version: 3,
        ),
        // Another file sharing the five characters is no match.
        PublishedFileOnExplore(
          sha256: '${hash.substring(0, 5)}${'0' * 59}',
          publicId: 'pub-2',
          title: 'Something else',
          version: 1,
        ),
      ]);
      await books.fileOf(genki, askOnMobileData: never);

      final found = await uses.of([genki, other]);

      expect(
        found['book-pdf'],
        const BookUse(
          onExplore: [
            'Genki, chapter by chapter',
          ],
        ),
      );
      expect(explore.prefixesAsked, [hash.substring(0, 5)]);
    });

    test('nothing is asked of the instance for a book never downloaded '
        'here', () async {
      expect(await uses.of([genki]), isEmpty);
      expect(explore.prefixesAsked, isEmpty);
    });

    test('an instance out of reach leaves the studysets marked', () async {
      explore.fail = const InstanceUnreachable();
      await books.fileOf(genki, askOnMobileData: never);
      await pdfs.import('japanese', bytes: pdf, fileName: 'Genki I.pdf');

      expect(
        (await uses.of([genki]))['book-pdf'],
        const BookUse(
          studysets: [
            'Japanese',
          ],
        ),
      );
    });
  });
}
