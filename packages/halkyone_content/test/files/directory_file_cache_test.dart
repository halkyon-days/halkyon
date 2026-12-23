import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory folder;
  late DirectoryFileCache cache;
  final hash = 'a' * 64;
  final other = 'b' * 64;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('files');
    cache = DirectoryFileCache(Directory(p.join(folder.path, 'files')));
  });
  tearDown(() => folder.delete(recursive: true));

  test('keeps a file by its hash, and has none it was not given', () async {
    expect(await cache.read(hash), isNull);

    await cache.write(hash, Uint8List.fromList([1, 2, 3]));

    expect(await cache.read(hash), [1, 2, 3]);
    expect(File(cache.pathOf(hash)).readAsBytesSync(), [1, 2, 3]);
    expect(
      Directory(p.join(folder.path, 'files')).listSync().map((e) => e.path),
      [cache.pathOf(hash)],
      reason: 'nothing half-written is left beside it',
    );
  });

  test('keeps the file it has when given it again', () async {
    await cache.write(hash, Uint8List.fromList([1]));
    await cache.write(hash, Uint8List.fromList([2]));

    expect(await cache.read(hash), [1]);
  });

  test('notes which files wait to be uploaded', () async {
    expect(await cache.pendingUploads(), isEmpty);

    await cache.markPending(hash);
    await cache.markPending(other);
    await cache.clearPending(hash);
    await cache.clearPending('c' * 64);

    expect(await cache.pendingUploads(), {other});
  });

  test('refuses anything but a SHA-256 in a path', () async {
    for (final forged in ['../sync.sqlite', 'A' * 64, '${'a' * 63}/', '']) {
      expect(() => cache.pathOf(forged), throwsArgumentError);
      await expectLater(cache.markPending(forged), throwsArgumentError);
      await expectLater(
        cache.write(forged, Uint8List.fromList([1])),
        throwsArgumentError,
      );
    }
  });
}
