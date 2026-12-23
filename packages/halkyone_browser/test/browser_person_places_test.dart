import 'dart:typed_data';

import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

import 'person_places_contract.dart';

/// A person's place in the browser (ADR 0046, D11), on a shelf in memory:
/// the same rules hold on IndexedDB's (`indexed_db_person_places_test.dart`).
void main() {
  personPlacesContract(() async => MemoryDocumentShelf());

  test(
    'their files are kept for the session alone, and have no path',
    () async {
      final places = BrowserPersonPlaces(
        MemoryDocumentShelf(),
        RecordedDatabases(),
      );
      final place = await places.openOnly('person-1');
      final hash = 'a' * 64;

      await place.files().write(hash, Uint8List.fromList([1, 2, 3]));

      expect(await place.files().read(hash), [1, 2, 3]);
      expect(
        await (await places.openOnly('person-1')).files().read(hash),
        isNull,
        reason: 'a place opened anew starts without files',
      );
      expect(() => place.files().pathOf(hash), throwsUnsupportedError);
    },
  );

  test('a hash that is no SHA-256 is refused', () {
    final files = SessionFileCache();

    expect(
      () => files.write('../x', Uint8List(1)),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('uploads wait until cleared', () async {
    final files = SessionFileCache();
    final hash = 'b' * 64;

    await files.markPending(hash);
    expect(await files.pendingUploads(), {hash});
    await files.clearPending(hash);
    expect(await files.pendingUploads(), isEmpty);
  });
}
