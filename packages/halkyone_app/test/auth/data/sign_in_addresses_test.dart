import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart';

void main() {
  late DocumentShelf people;

  setUp(() => people = MemoryDocumentShelf());

  test("remembers each person's address on their own shelf", () async {
    final addresses = DocumentSignInAddresses(people);
    expect(await addresses.of('ana'), isNull);

    await addresses.remember('ana', 'ana@example.org');
    await addresses.remember('ben', 'ben@example.org');

    expect(await DocumentSignInAddresses(people).of('ana'), 'ana@example.org');
    expect(await DocumentSignInAddresses(people).of('ben'), 'ben@example.org');
    expect(
      await people.shelf('ana').document('sign_in.json').read(),
      contains('ana@example.org'),
    );
  });

  test("goes with the person's shelf", () async {
    await DocumentSignInAddresses(people).remember('ana', 'ana@example.org');
    await people.deleteShelf('ana');

    expect(await DocumentSignInAddresses(people).of('ana'), isNull);
  });

  test('reads an unreadable document as no address', () async {
    await people.shelf('ana').document('sign_in.json').write('{"email": 7');

    expect(await DocumentSignInAddresses(people).of('ana'), isNull);
  });
}
