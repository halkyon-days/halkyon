import 'dart:async';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

/// What every [DocumentShelf] does, whatever keeps its documents: each
/// implementation's test runs it with a new, empty shelf from [open].
void documentShelfContract(Future<DocumentShelf> Function() open) {
  late DocumentShelf shelf;

  setUp(() async => shelf = await open());

  group('a document', () {
    test('never written reads as none', () async {
      expect(await shelf.document('look.json').read(), isNull);
    });

    test('reads back what was written, whole', () async {
      const text = '{"appearance":"dark","language":"ja","note":"日本語 ✓"}';
      await shelf.document('look.json').write(text);

      expect(await shelf.document('look.json').read(), text);
    });

    test('written again holds the new text alone', () async {
      final document = shelf.document('look.json');
      await document.write('a much longer text than the next one');
      await document.write('short');

      expect(await document.read(), 'short');
    });

    test('deleted reads as none, and deleting none is no error', () async {
      final document = shelf.document('look.json');
      await document.write('kept');
      await document.delete();
      await document.delete();

      expect(await document.read(), isNull);
    });

    test('written many times at once ends with the last write, each read '
        'seeing one write whole', () async {
      final document = shelf.document('pending.json');
      final texts = [for (var i = 0; i < 20; i++) 'write $i ' * (i + 1)];
      final reads = <String?>[];

      await Future.wait([
        for (final text in texts) ...[
          document.write(text),
          document.read().then(reads.add),
        ],
      ]);

      expect(await document.read(), texts.last);
      expect(reads, everyElement(anyOf(isNull, isIn(texts))));
    });

    test('is the same document however often it is asked for', () async {
      await shelf.document('look.json').write('one');

      expect(await shelf.document('look.json').read(), 'one');
    });
  });

  group('shelves', () {
    test('keep their documents apart from the same names elsewhere', () async {
      await shelf.document('sign_in.json').write('root');
      await shelf.shelf('ana').document('sign_in.json').write('ana');
      await shelf.shelf('ben').document('sign_in.json').write('ben');

      expect(await shelf.document('sign_in.json').read(), 'root');
      expect(await shelf.shelf('ana').document('sign_in.json').read(), 'ana');
      expect(await shelf.shelf('ben').document('sign_in.json').read(), 'ben');
    });

    test('nest', () async {
      await shelf.shelf('ana').shelf('calendars').document('p1.ics').write('x');

      expect(
        await shelf.shelf('ana').shelf('calendars').document('p1.ics').read(),
        'x',
      );
      expect(await shelf.shelf('ana').document('p1.ics').read(), isNull);
    });

    test('are listed once they hold a document', () async {
      expect(await shelf.shelves(), isEmpty);

      await shelf.document('look.json').write('not a shelf');
      await shelf.shelf('ana').document('sign_in.json').write('a');
      await shelf.shelf('ben').shelf('calendars').document('p.ics').write('b');

      expect(await shelf.shelves(), unorderedEquals(['ana', 'ben']));
      expect(await shelf.shelf('ben').shelves(), ['calendars']);
    });

    test('go whole when deleted, everything else staying', () async {
      await shelf.document('look.json').write('device');
      await shelf.shelf('ana').document('sign_in.json').write('a');
      await shelf.shelf('ana').shelf('calendars').document('p.ics').write('c');
      await shelf.shelf('anabel').document('sign_in.json').write('b');

      await shelf.deleteShelf('ana');
      await shelf.deleteShelf('nobody');

      expect(await shelf.shelves(), ['anabel']);
      expect(await shelf.shelf('ana').document('sign_in.json').read(), isNull);
      expect(
        await shelf.shelf('ana').shelf('calendars').document('p.ics').read(),
        isNull,
      );
      expect(await shelf.shelf('anabel').document('sign_in.json').read(), 'b');
      expect(await shelf.document('look.json').read(), 'device');
    });

    test('can be written to again after being deleted', () async {
      await shelf.shelf('ana').document('sign_in.json').write('before');
      await shelf.deleteShelf('ana');
      await shelf.shelf('ana').document('sign_in.json').write('after');

      expect(await shelf.shelf('ana').document('sign_in.json').read(), 'after');
    });
  });

  group('names', () {
    // One step of a path, so a name never reaches outside its shelf; and
    // never ending in .new, which the files keep a write in before it is
    // renamed into place.
    for (final name in ['', '.', '..', 'a/b', r'a\b', 'look.json.new']) {
      test('"$name" is refused for a document and a shelf', () {
        expect(() => shelf.document(name), throwsArgumentError);
        expect(() => shelf.shelf(name), throwsArgumentError);
        expect(() => shelf.deleteShelf(name), throwsArgumentError);
      });
    }

    test('may hold dots and characters a project id is encoded with', () async {
      final name = '${Uri.encodeComponent('id with/slash?')}.ics';
      await shelf.document(name).write('ok');

      expect(await shelf.document(name).read(), 'ok');
    });
  });
}
