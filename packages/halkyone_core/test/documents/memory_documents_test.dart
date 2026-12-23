import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

import 'document_shelf_contract.dart';

void main() {
  group('MemoryDocumentShelf', () {
    documentShelfContract(() async => MemoryDocumentShelf());
  });
}
