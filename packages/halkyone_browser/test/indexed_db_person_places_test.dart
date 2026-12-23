@TestOn('browser')
library;

import 'package:halkyone_core/indexed_db_documents.dart';
import 'package:test/test.dart';

import 'person_places_contract.dart';

/// The rules of a person's place, on the browser's own IndexedDB shelf
/// (ADR 0046, D11).
void main() {
  var opened = 0;
  // A database of its own for each test, so none sees another's places.
  String freshName() =>
      'places-test-${DateTime.now().microsecondsSinceEpoch}-${opened++}';

  group('on IndexedDB', () {
    personPlacesContract(() => IndexedDbDocumentShelf.open(freshName()));
  });
}
