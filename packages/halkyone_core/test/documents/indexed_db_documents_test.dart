@TestOn('browser')
library;

import 'package:halkyone_core/indexed_db_documents.dart';
import 'package:test/test.dart';

import 'document_shelf_contract.dart';

void main() {
  var opened = 0;
  // A database of its own for each test, so none sees another's documents.
  String freshName() =>
      'shelf-test-${DateTime.now().microsecondsSinceEpoch}-${opened++}';

  group('IndexedDbDocumentShelf', () {
    documentShelfContract(() => IndexedDbDocumentShelf.open(freshName()));
  });

  group('IndexedDbDocumentShelf', () {
    test('keeps its documents for the next time it is opened', () async {
      final name = freshName();
      final first = await IndexedDbDocumentShelf.open(name);
      await first.shelf('ana').document('key_pins.json').write('{"pins":{}}');

      final again = await IndexedDbDocumentShelf.open(name);
      expect(
        await again.shelf('ana').document('key_pins.json').read(),
        '{"pins":{}}',
      );
      expect(await again.shelves(), ['ana']);
    });

    test("keeps each database's documents apart", () async {
      final one = await IndexedDbDocumentShelf.open(freshName());
      final other = await IndexedDbDocumentShelf.open(freshName());
      await one.document('look.json').write('one');

      expect(await other.document('look.json').read(), isNull);
    });
  });
}
