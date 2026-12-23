import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart';

void main() {
  late StoredDocument file;

  setUp(() => file = MemoryDocumentShelf().document('instances.json'));

  test('keeps the instance chosen among those known; none before', () async {
    expect(await DocumentInstanceStore(file).read(), isNull);
    final halkyon = Instance.parse('https://halkyon.li')!;
    final local = Instance.parse('http://localhost:8080')!;

    await DocumentInstanceStore(file).write((
      current: local,
      known: [halkyon, local],
    ));

    final kept = (await DocumentInstanceStore(file).read())!;
    expect(kept.current, local);
    expect(kept.known, [halkyon, local]);
  });

  test(
    'counts the current one as known even where the list lacks it',
    () async {
      await file.write(
        '{"current": "https://halkyon.li", "known": ["http://localhost:8080"]}',
      );

      expect((await DocumentInstanceStore(file).read())!.known, [
        Instance.parse('http://localhost:8080'),
        Instance.parse('https://halkyon.li'),
      ]);
    },
  );

  test('reads an unreadable document as no choice made', () async {
    for (final text in ['{', '[]', '{"current": 7, "known": []}']) {
      await file.write(text);
      expect(await DocumentInstanceStore(file).read(), isNull, reason: text);
    }
  });
}
