import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';

import '../../support/fake_jellyfin.dart';
import '../../support/sample_episode.dart';

/// A PDF this device lacks, looked for on the person's Jellyfin by its
/// file's name and size (the developer's, 27 Nov 2026).
void main() {
  JellyfinItem book(String id, String fileName, int? size) => JellyfinItem(
    id: id,
    name: id,
    kind: JellyfinItemKind.book,
    format: 'pdf',
    size: size,
    fileName: fileName,
  );

  JellyfinRepository serving(
    List<JellyfinItem> books, {
    bool signedIn = true,
  }) => JellyfinRepository(
    (device) => FakeJellyfinGateway(tree: {'books': books}),
    signedIn ? signedInJellyfin() : MemoryJellyfinStore(),
    deviceName: 'Test',
    appVersion: '1',
  );

  test('a readable file is found by its name, whatever its case, and its '
      'exact size', () async {
    final jellyfin = serving([
      book('other-size', 'Genki.pdf', 1001),
      book('same', 'GENKI.PDF', 1000),
    ]);

    expect(
      (await jellyfin.bookHolding(
        fileName: 'Genki.pdf',
        byteSize: 1000,
        sealed: false,
      ))?.id,
      'same',
    );
  });

  test("a sealed row's file is a little larger than what it holds: a book "
      'up to the allowance smaller is it, a larger one never', () async {
    const sealedSize = 10000;
    Future<String?> found(int size) async => (await serving([
      book('b', 'a.pdf', size),
    ]).bookHolding(fileName: 'a.pdf', byteSize: sealedSize, sealed: true))?.id;

    expect(await found(sealedSize - 40), 'b');
    expect(await found(sealedSize - JellyfinRepository.sealedOverhead), 'b');
    expect(
      await found(sealedSize - JellyfinRepository.sealedOverhead - 1),
      isNull,
    );
    expect(await found(sealedSize + 1), isNull);
  });

  test('a book whose size the server keeps to itself goes by its name; '
      'signed out, nothing is asked', () async {
    expect(
      (await serving([book('b', 'a.pdf', null)]).bookHolding(
        fileName: 'a.pdf',
        byteSize: 5,
        sealed: false,
      ))?.id,
      'b',
    );
    expect(
      await serving([book('b', 'a.pdf', 5)], signedIn: false).bookHolding(
        fileName: 'a.pdf',
        byteSize: 5,
        sealed: false,
      ),
      isNull,
    );
  });
}
