import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart' show MemoryFileCache;
import 'package:halkyone_core/halkyone_core.dart' show MemoryDocumentShelf;
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';

import '../../support/fake_jellyfin.dart';
import '../../support/sample_episode.dart';

/// Books read from Jellyfin (Halkyon's ADR 0048, D4, D10): downloaded into
/// the device's cache alone, asked about on mobile data above 20 MB, their
/// page kept per server and book.
void main() {
  const mib = 1024 * 1024;
  final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 Genki'));
  const genki = JellyfinItem(
    id: 'book-pdf',
    name: 'Genki I',
    kind: JellyfinItemKind.book,
    format: 'pdf',
    size: 48 * mib,
  );

  late FakeJellyfinGateway gateway;
  late MemoryFileCache cache;
  late MemoryDocumentShelf shelf;
  late bool metered;
  late JellyfinBooks books;

  JellyfinBooks open() => JellyfinBooks(
    JellyfinRepository(
      (_) => gateway,
      signedInJellyfin(),
      deviceName: 'Test',
      appVersion: '1',
    ),
    cache,
    shelf.document('jellyfin_books.json'),
    metered: () => metered,
  );

  setUp(() {
    gateway = FakeJellyfinGateway()..files['book-pdf'] = pdf;
    cache = MemoryFileCache();
    shelf = MemoryDocumentShelf();
    metered = false;
    books = open();
  });

  Future<bool> neverAsked(int bytes) =>
      throw StateError('Asked about $bytes bytes');

  test('downloads a book once into the cache, kept by its SHA-256, and '
      'reads it from there next time, also in a new session', () async {
    final first = await books.fileOf(genki, askOnMobileData: neverAsked);

    expect(first, pdf);
    final hash = sha256.convert(pdf).toString();
    expect(await cache.read(hash), pdf);
    expect(await books.hashOf(genki), hash);
    expect(await cache.pendingUploads(), isEmpty);

    final again = await open().fileOf(genki, askOnMobileData: neverAsked);
    expect(again, pdf);
    expect(gateway.downloaded, ['book-pdf']);
  });

  test('downloads again where the system cleared the cache', () async {
    await books.fileOf(genki, askOnMobileData: neverAsked);
    cache = MemoryFileCache();

    expect(await open().fileOf(genki, askOnMobileData: neverAsked), pdf);
    expect(gateway.downloaded, ['book-pdf', 'book-pdf']);
  });

  test('asks first on a metered network for a book over 20 MB, and '
      'downloads nothing when declined', () async {
    metered = true;
    final asked = <int>[];

    final declined = await books.fileOf(
      genki,
      askOnMobileData: (bytes) async {
        asked.add(bytes);
        return false;
      },
    );

    expect(declined, isNull);
    expect(asked, [48 * mib]);
    expect(await books.hashOf(genki), isNull);

    final allowed = await books.fileOf(
      genki,
      askOnMobileData: (bytes) async => true,
    );
    expect(allowed, pdf);
  });

  test('asks nothing for a small book on mobile data, nor for a large one '
      'off it, nor for one the cache holds', () async {
    metered = true;
    const small = JellyfinItem(
      id: 'book-pdf',
      name: 'Genki I',
      kind: JellyfinItemKind.book,
      format: 'pdf',
      size: 20 * mib,
    );
    expect(await books.fileOf(small, askOnMobileData: neverAsked), pdf);

    metered = false;
    cache = MemoryFileCache();
    books = open();
    expect(await books.fileOf(genki, askOnMobileData: neverAsked), pdf);

    metered = true;
    expect(await books.fileOf(genki, askOnMobileData: neverAsked), pdf);
  });

  test('a book whose size the server keeps to itself is asked about by the '
      "download's own length", () async {
    metered = true;
    gateway.files['book-pdf'] = Uint8List(21 * mib)
      ..setAll(0, utf8.encode('%PDF-'));
    final asked = <int>[];

    await books.fileOf(
      const JellyfinItem(
        id: 'book-pdf',
        name: 'Genki I',
        kind: JellyfinItemKind.book,
        format: 'pdf',
      ),
      askOnMobileData: (bytes) async {
        asked.add(bytes);
        return false;
      },
    );

    expect(asked, [21 * mib]);
  });

  test('an account that may not download is told so', () async {
    gateway.files.remove('book-pdf');

    await expectLater(
      books.fileOf(genki, askOnMobileData: neverAsked),
      throwsA(
        isA<JellyfinException>().having(
          (error) => error.problem,
          'problem',
          JellyfinProblem.downloadForbidden,
        ),
      ),
    );
  });

  test('keeps the page reached per server and book, on the device', () async {
    expect(await books.pageOf(genki), isNull);

    await books.reached(genki, 42);

    expect(await open().pageOf(genki), 42);
    expect(
      await open().pageOf(
        const JellyfinItem(
          id: 'book-other',
          name: 'Other',
          kind: JellyfinItemKind.book,
        ),
      ),
      isNull,
    );
  });

  test('knows the books begun on this device, the last read first; one '
      'never read, or left on its first page, is none', () async {
    JellyfinItem book(String id) =>
        JellyfinItem(id: id, name: id, kind: JellyfinItemKind.book);
    final shelf = [book('a'), book('b'), book('c'), book('d')];
    final start = DateTime.utc(2026, 11, 24);
    await withClock(
      Clock.fixed(start),
      () => books.reached(shelf[0], 12),
    );
    await withClock(
      Clock.fixed(start.add(const Duration(hours: 1))),
      () => books.reached(shelf[1], 3),
    );
    await books.reached(shelf[2], 1);

    expect((await books.begun(shelf)).map((book) => book.id), ['b', 'a']);
    expect((await open().begun(shelf)).map((book) => book.id), ['b', 'a']);
  });
}
