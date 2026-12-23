import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:test/test.dart';

void main() {
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('release-repository-');
  });
  tearDown(() => folder.delete(recursive: true));

  const someone = (name: 'Someone', email: 'someone@example.org');

  test('reads a release of thousands of files back, as large as a '
      "language's vocabulary, without waiting on git for ever", () async {
    // git answers each object as it reads its name: once its answers fill
    // the pipe, it reads no more names until they are read, so they must
    // be read while the names are still being written.
    final repository = ReleaseRepository(Directory('${folder.path}/r.git'));
    Uint8List cardOf(int index) => utf8.encode(
      jsonEncode({'id': 'card-$index', 'payload': 'x' * 900}),
    );
    await repository.release(
      files: {
        for (var index = 0; index < 3000; index++)
          'cards/card-$index.json': () async => cardOf(index),
      },
      version: 1,
      message: 'v1',
      author: someone,
      committer: someone,
      at: DateTime.utc(2026, 10, 16),
    );

    final read = await repository
        .readJson(1)
        .timeout(const Duration(seconds: 30));

    expect(read, hasLength(3000));
    expect(read['cards/card-42.json'], utf8.decode(cardOf(42)));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
