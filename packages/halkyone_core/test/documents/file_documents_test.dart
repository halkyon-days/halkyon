@TestOn('vm')
library;

import 'dart:io';

import 'package:halkyone_core/file_documents.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'document_shelf_contract.dart';

void main() {
  late Directory root;

  setUp(() async => root = await Directory.systemTemp.createTemp('shelf'));
  tearDown(() => root.delete(recursive: true));

  group('FileDocumentShelf', () {
    documentShelfContract(() async => FileDocumentShelf(root));
  });

  group('FileDocumentShelf keeps the files where the stores kept them', () {
    test(
      "a document is the file of its name, in its shelves' folders",
      () async {
        final shelf = FileDocumentShelf(root);
        await shelf.shelf('ana').document('key_pins.json').write('{}');

        final file = File(p.join(root.path, 'ana', 'key_pins.json'));
        expect(await file.readAsString(), '{}');
      },
    );

    test('so a file written before reads as the document', () async {
      await File(p.join(root.path, 'look.json')).writeAsString('from before');

      expect(
        await FileDocumentShelf(root).document('look.json').read(),
        'from before',
      );
    });

    test('a write cut short before its rename leaves the document as it '
        'was, and the next write goes through', () async {
      final shelf = FileDocumentShelf(root);
      await shelf.document('look.json').write('kept');
      await File(p.join(root.path, 'look.json.new')).writeAsString('half');

      expect(await shelf.document('look.json').read(), 'kept');
      await shelf.document('look.json').write('next');
      expect(await shelf.document('look.json').read(), 'next');
    });

    test('a folder that is no shelf of documents is listed as one', () async {
      // As the folders of people who signed in before: PersonFolders lists
      // them to delete them, whatever they hold.
      await Directory(p.join(root.path, 'ana', 'empty'))
          .create(recursive: true);

      expect(await FileDocumentShelf(root).shelves(), ['ana']);
    });

    test(
      "a document that can't be read is said so, not read as none",
      () async {
        await Directory(p.join(root.path, 'look.json')).create();

        expect(
          FileDocumentShelf(root).document('look.json').read(),
          throwsA(isA<DocumentStorageException>()),
        );
      },
    );
  });
}
