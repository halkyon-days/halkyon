import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache, sha256Of;
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// A private studyset's files (ADR 0019, D5): sealed with its tree's key for
/// their row before they are hashed, uploaded and kept.
void main() {
  late FakeAssetGateway rows;
  late FakeFileServerGateway server;
  late FakeAssetSealing sealing;
  late AssetRepository device;
  final image = Uint8List.fromList(utf8.encode('a private picture'));
  final imageHash = sha256Of(image);

  /// A device of the person's on the rows and server shared: its own cache,
  /// [keys] open (the person's, unless another's).
  AssetRepository deviceWith(FakeAssetSealing keys) {
    final repository = AssetRepository(
      rows,
      server,
      MemoryFileCache(),
      keys,
    );
    addTearDown(repository.dispose);
    return repository;
  }

  setUp(() {
    rows = FakeAssetGateway();
    server = FakeFileServerGateway();
    sealing = FakeAssetSealing(keys: {'diary': 'key-diary'});
    device = deviceWith(sealing);
  });

  Future<String> addTo(String? studysetId, [AssetRepository? on]) =>
      (on ?? device).add(
        image,
        fileName: 'secret.png',
        mimeType: 'image/png',
        studysetId: studysetId,
      );

  /// Whether [bytes] hold [part] anywhere.
  bool holds(Uint8List bytes, List<int> part) {
    outer:
    for (var i = 0; i + part.length <= bytes.length; i++) {
      for (var j = 0; j < part.length; j++) {
        if (bytes[i + j] != part[j]) {
          continue outer;
        }
      }
      return true;
    }
    return false;
  }

  test("a private studyset's file never uploads readable: the instance "
      'gets it sealed, said to be, under the hash of what it got', () async {
    final id = await addTo('diary');
    await device.uploadPending();

    final row = rows.rows.single;
    expect(row.id, id);
    expect(row.keyId, 'key-diary');
    expect(row.sha256, isNot(imageHash));
    final uploaded = server.files[row.sha256]!;
    expect(sha256Of(uploaded), row.sha256);
    expect(holds(uploaded, image), isFalse);
    expect(server.encrypted, {row.sha256});
    expect(server.files.containsKey(imageHash), isFalse);
    // The hash of what was sealed is in the row's payload, which the
    // envelope seals, never in a column.
    expect(decodeAssetInfo(row.payload).plainSha256, imageHash);
  });

  test("a readable studyset's file uploads as it is, not said to be "
      'encrypted', () async {
    await addTo('greek');
    await device.uploadPending();

    expect(server.files[imageHash], image);
    expect(server.encrypted, isEmpty);
  });

  test("another of the person's devices downloads the sealed file, checks "
      'its hash, opens it for its row and gets what was added', () async {
    final id = await addTo('diary');
    await device.uploadPending();
    server.rows[id] = rows.rows.single.sha256;

    final file = await deviceWith(sealing).fileOf(id);

    expect(file?.bytes, image);
    expect(file?.fileName, 'secret.png');
  });

  test('a sealed file moved to another row never opens', () async {
    final id = await addTo('diary');
    await device.uploadPending();
    final row = rows.rows.single;
    rows.receiveRemote((
      id: 'asset-moved',
      sha256: row.sha256,
      mimeType: row.mimeType,
      byteSize: row.byteSize,
      payload: row.payload,
    ), keyId: row.keyId);
    server.rows['asset-moved'] = row.sha256;
    server.rows[id] = row.sha256;

    expect(await deviceWith(sealing).fileOf('asset-moved'), isNull);
    expect(await deviceWith(sealing).fileOf(id), isNotNull);
  });

  test("a file sealed with a key not open here (another person's) never "
      'opens', () async {
    final id = await addTo('diary');
    await device.uploadPending();
    server.rows[id] = rows.rows.single.sha256;

    final stranger = deviceWith(
      FakeAssetSealing(keys: {'diary': 'another-key'}),
    );

    expect(await stranger.fileOf(id), isNull);
  });

  test('a file changed on the way is refused by its hash', () async {
    final id = await addTo('diary');
    await device.uploadPending();
    final hash = rows.rows.single.sha256;
    server.rows[id] = hash;
    final changed = Uint8List.fromList(server.files[hash]!)..last ^= 1;
    server.files[hash] = changed;

    expect(await deviceWith(sealing).fileOf(id), isNull);
  });

  test('the same file is one per key: once in a private studyset, again in '
      'a readable one, never shared between them', () async {
    final private = await addTo('diary');
    final again = await addTo('diary');
    final readable = await addTo('greek');

    expect(again, private);
    expect(readable, isNot(private));
    expect(rows.rows.map((row) => row.keyId), ['key-diary', null]);
    expect(await device.idOf(imageHash, studysetId: 'diary'), private);
    expect(await device.idOf(imageHash, studysetId: 'greek'), readable);
  });
}
