import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

/// A sealer that marks what it sealed with its name, and opens only that:
/// enough to see [SealedDocument] seal and open, and refuse.
class MarkingSealer() implements TextSealer {
  bool forgotten = false;

  @override
  Future<String> seal(String name, String text) async => 'sealed:$name:$text';

  @override
  Future<String?> open(String name, String sealed) async =>
      !forgotten && sealed.startsWith('sealed:$name:')
      ? sealed.substring('sealed:$name:'.length)
      : null;

  @override
  Future<void> forget() async => forgotten = true;
}

/// A document kept sealed (ADR 0046, D14): what *Keep me signed in* keeps.
void main() {
  late MemoryDocumentShelf shelf;
  late MarkingSealer sealer;

  setUp(() {
    shelf = MemoryDocumentShelf();
    sealer = MarkingSealer();
  });

  test('keeps its text sealed, under its name, and opens it', () async {
    final document = SealedDocument(
      shelf.document('session.sealed'),
      'session',
      sealer,
    );

    await document.write('{"token":"t"}');

    expect(
      await shelf.document('session.sealed').read(),
      'sealed:session:{"token":"t"}',
    );
    expect(await document.read(), '{"token":"t"}');
  });

  test("a text sealed under another name doesn't open: none takes another's "
      'place', () async {
    await SealedDocument(
      shelf.document('keys.sealed'),
      'keys:ana',
      sealer,
    ).write('ana');
    await shelf
        .document('keys-bo.sealed')
        .write((await shelf.document('keys.sealed').read())!);

    expect(
      await SealedDocument(
        shelf.document('keys-bo.sealed'),
        'keys:bo',
        sealer,
      ).read(),
      isNull,
    );
  });

  test("what doesn't open reads as nothing, and none is no error", () async {
    final document = SealedDocument(shelf.document('s'), 'session', sealer);

    expect(await document.read(), isNull);
    await shelf.document('s').write('not sealed');
    expect(await document.read(), isNull);
  });

  test('deleting deletes the sealed text', () async {
    final document = SealedDocument(shelf.document('s'), 'session', sealer);
    await document.write('x');

    await document.delete();

    expect(await shelf.document('s').read(), isNull);
  });
}
