import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache, sha256Of;
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_core/core/asset/model/stored_file.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_files.dart';
import 'package:halkyone_halkyon_core/testing.dart';

void main() {
  late FakeAssetGateway rows;
  late FakeFileServerGateway server;
  late MemoryFileCache cache;
  late StreamController<void> triggers;
  late AssetRepository repository;

  /// Whether files may move now: not on mobile data held back (ADR 0042).
  late bool filesAllowed;
  final image = Uint8List.fromList(utf8.encode('an image'));
  final imageHash = sha256Of(image);

  setUp(() {
    rows = FakeAssetGateway();
    server = FakeFileServerGateway();
    cache = MemoryFileCache();
    triggers = StreamController<void>.broadcast();
    filesAllowed = true;
    repository = AssetRepository(
      rows,
      server,
      cache,
      FakeAssetSealing(),
      uploadTriggers: triggers.stream,
      filesAllowed: () => filesAllowed,
    );
  });
  tearDown(() async {
    await repository.dispose();
    await triggers.close();
  });

  Future<String> addImage() => repository.add(
    image,
    fileName: 'cat.png',
    mimeType: 'image/png',
    studysetId: null,
  );

  group('Uploads owed (the reading of 22 Oct)', () {
    test('a file no live row names any more is never uploaded, its mark '
        'cleared', () async {
      final id = await addImage();
      // A rewrite replaced its row, the mark left behind.
      await rows.delete(id);
      expect(cache.pending, {imageHash});

      await repository.uploadPending();

      expect(server.started, isEmpty);
      expect(cache.pending, isEmpty);
    });

    test('deleting a row clears what it owed', () async {
      final id = await addImage();

      await repository.delete(id);

      expect(cache.pending, isEmpty);
      await repository.uploadPending();
      expect(server.started, isEmpty);
    });
  });

  group('Adding', () {
    test('keeps the file on this device, stores its row and waits to upload '
        'it', () async {
      final id = await addImage();

      expect(cache.files, {imageHash: image});
      final row = rows.rows.single;
      expect(row.id, id);
      expect(row.sha256, imageHash);
      expect(row.mimeType, 'image/png');
      expect(row.byteSize, image.length);
      expect(decodeAssetPayload(row.payload), 'cat.png');
      expect(cache.pending, {imageHash});
      expect(server.started, isEmpty);
    });

    test('the same file again is the row it has already', () async {
      final id = await addImage();

      expect(
        await repository.add(
          image,
          fileName: 'other.png',
          mimeType: 'image/png',
          studysetId: null,
        ),
        id,
      );
      expect(rows.rows, hasLength(1));
    });

    test('adding the same file twice at once stores one row', () async {
      final ids = await Future.wait([addImage(), addImage()]);

      expect(ids.toSet(), hasLength(1));
      expect(rows.rows, hasLength(1));
    });

    test(
      'refuses an empty file and one larger than the server takes',
      () async {
        await expectLater(
          repository.add(
            Uint8List(0),
            fileName: 'empty',
            mimeType: 'image/png',
            studysetId: null,
          ),
          throwsArgumentError,
        );
        await expectLater(
          repository.add(
            Uint8List(AssetRepository.maxBytes + 1),
            fileName: 'huge.png',
            mimeType: 'image/png',
            studysetId: null,
          ),
          throwsArgumentError,
        );
        expect(rows.rows, isEmpty);
        expect(cache.files, isEmpty);
      },
    );
  });

  group('Uploading', () {
    test(
      'uploads what waits, and stops waiting once the server keeps it',
      () async {
        await addImage();

        await repository.uploadPending();

        expect(server.files, {imageHash: image});
        expect(cache.pending, isEmpty);
      },
    );

    test('uploads whenever triggered', () async {
      await addImage();

      triggers.add(null);
      await pumpEventQueue();

      expect(server.files, {imageHash: image});
      expect(cache.pending, isEmpty);
    });

    test('waits while files are held back on mobile data, and goes once '
        'they may (ADR 0042)', () async {
      await addImage();
      filesAllowed = false;

      triggers.add(null);
      await pumpEventQueue();
      expect(server.started, isEmpty);
      expect(cache.pending, {imageHash});

      filesAllowed = true;
      triggers.add(null);
      await pumpEventQueue();
      expect(server.files, {imageHash: image});
    });

    test('sends nothing the server has, and stops waiting', () async {
      server.files[imageHash] = image;
      await addImage();
      server.failUploads = true;

      await repository.uploadPending();

      expect(server.started, [imageHash]);
      expect(cache.pending, isEmpty);
    });

    test('keeps waiting when an upload does not arrive', () async {
      await addImage();
      server.failUploads = true;

      await repository.uploadPending();

      expect(server.files, isEmpty);
      expect(cache.pending, {imageHash});
    });

    test('keeps waiting when the server refuses what arrived', () async {
      await addImage();
      server.corruptUploads = Uint8List.fromList([1, 2, 3]);

      await repository.uploadPending();

      expect(server.files, isEmpty);
      expect(cache.pending, {imageHash});
    });

    test(
      'keeps waiting without a connection, and goes on once there is one',
      () async {
        await addImage();
        server.failCalls = Exception('offline');

        await repository.uploadPending();
        expect(cache.pending, {imageHash});

        server.failCalls = null;
        await repository.uploadPending();
        expect(server.files, {imageHash: image});
        expect(cache.pending, isEmpty);
      },
    );

    test('keeps waiting while the server has no room, and asks no '
        'further that round', () async {
      await addImage();
      await repository.add(
        Uint8List.fromList(utf8.encode('another image')),
        fileName: 'dog.png',
        mimeType: 'image/png',
        studysetId: null,
      );
      server.limitBytes = 4;

      await repository.uploadPending();

      expect(server.files, isEmpty);
      expect(cache.pending, hasLength(2));
      expect(server.started, hasLength(1));

      server.limitBytes = 1 << 20;
      await repository.uploadPending();
      expect(cache.pending, isEmpty);
    });

    test('tells how much room the files take, and may take', () async {
      server.files[imageHash] = image;
      server.limitBytes = 100;

      expect(await repository.room(), (
        usedBytes: image.length,
        limitBytes: 100,
      ));

      server.failCalls = Exception('offline');
      expect(await repository.room(), isNull);
    });

    test('stops waiting for a file gone from this device', () async {
      await addImage();
      cache.files.clear();

      await repository.uploadPending();

      expect(server.started, isEmpty);
      expect(cache.pending, isEmpty);
    });
  });

  group('Reading', () {
    /// A row of [image] as another device stores it, uploaded to the server.
    void imageFromElsewhere() {
      rows.receiveRemote((
        id: 'remote-image',
        sha256: imageHash,
        mimeType: 'image/png',
        byteSize: image.length,
        payload: encodeAssetPayload(fileName: 'cat.png'),
      ));
      server.rows['remote-image'] = imageHash;
      server.files[imageHash] = image;
    }

    test('serves a file this device has, with its type and name', () async {
      final id = await addImage();

      expect(
        await repository.fileOf(id),
        StoredFile(
          bytes: image,
          mimeType: 'image/png',
          fileName: 'cat.png',
          path: cache.pathOf(imageHash),
        ),
      );
      expect(server.downloads, isEmpty);
    });

    test('downloads a file this device lacks, and keeps it', () async {
      imageFromElsewhere();

      expect((await repository.fileOf('remote-image'))?.bytes, image);
      expect(cache.files, {imageHash: image});

      await repository.fileOf('remote-image');
      expect(server.downloads, ['remote-image']);
    });

    test('downloads nothing while files are held back on mobile data; one '
        'this device has is served (ADR 0042)', () async {
      imageFromElsewhere();
      filesAllowed = false;

      expect(await repository.fileOf('remote-image'), isNull);
      expect(server.downloads, isEmpty);

      filesAllowed = true;
      expect((await repository.fileOf('remote-image'))?.bytes, image);
      filesAllowed = false;
      expect((await repository.fileOf('remote-image'))?.bytes, image);
    });

    test('downloads a file once when it is asked for twice at once', () async {
      imageFromElsewhere();

      await Future.wait<StoredFile?>([
        repository.fileOf('remote-image'),
        repository.fileOf('remote-image'),
      ]);

      expect(server.downloads, ['remote-image']);
    });

    test('serves nothing, and keeps nothing, when a download has another '
        'content', () async {
      imageFromElsewhere();
      server.files[imageHash] = Uint8List.fromList([1, 2, 3]);

      expect(await repository.fileOf('remote-image'), isNull);
      expect(cache.files, isEmpty);
    });

    test('serves nothing without a row, a file on the server or a '
        'connection', () async {
      expect(await repository.fileOf('missing'), isNull);

      imageFromElsewhere();
      server.failCalls = Exception('offline');
      expect(await repository.fileOf('remote-image'), isNull);

      server
        ..failCalls = null
        ..files.clear();
      expect(await repository.fileOf('remote-image'), isNull);
    });

    test('serves nothing for a row whose hash is no SHA-256', () async {
      rows.receiveRemote((
        id: 'forged',
        sha256: '../../sync.sqlite',
        mimeType: 'image/png',
        byteSize: 1,
        payload: encodeAssetPayload(fileName: 'x.png'),
      ));

      expect(await repository.fileOf('forged'), isNull);
      expect(server.downloads, isEmpty);
    });
  });

  group("Putting back missing files from an archive (the developer's, 21 Nov "
      '2026)', () {
    /// Another device of the person: the same rows, none of the files.
    AssetRepository elsewhere(MemoryFileCache files) => AssetRepository(
      rows,
      server,
      files,
      FakeAssetSealing(keys: const {'private': 'key-1'}),
      uploadTriggers: triggers.stream,
    );

    Future<String> addPrivate(AssetRepository to) => to.add(
      image,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: 'private',
    );

    test("puts back a private studyset's file this device lacks, which it "
        'then serves', () async {
      final here = AssetRepository(
        rows,
        server,
        cache,
        FakeAssetSealing(keys: const {'private': 'key-1'}),
        uploadTriggers: triggers.stream,
      );
      addTearDown(here.dispose);
      final id = await addPrivate(here);
      final files = MemoryFileCache();
      final other = elsewhere(files);
      addTearDown(other.dispose);
      server.failCalls = Exception('never uploaded');
      expect(await other.fileOf(id), isNull);

      expect(
        await other.putBackMissing(MemoryFileSource({imageHash: image})),
        1,
      );

      expect((await other.fileOf(id))?.bytes, image);
    });

    test("puts back a readable row's file and owes the server its upload, "
        'which it never had', () async {
      final id = await addImage();
      final files = MemoryFileCache();
      final other = elsewhere(files);
      addTearDown(other.dispose);

      expect(
        await other.putBackMissing(MemoryFileSource({imageHash: image})),
        1,
      );

      expect((await other.fileOf(id))?.bytes, image);
      expect(files.pending, {imageHash});
    });

    test('keeps nothing no row names', () async {
      final files = MemoryFileCache();
      final other = elsewhere(files);
      addTearDown(other.dispose);

      expect(
        await other.putBackMissing(MemoryFileSource({imageHash: image})),
        0,
      );

      expect(files.files, isEmpty);
      expect(files.pending, isEmpty);
    });

    test('keeps nothing whose content is not what its name says', () async {
      await addImage();
      final files = MemoryFileCache();
      final other = elsewhere(files);
      addTearDown(other.dispose);

      expect(
        await other.putBackMissing(
          MemoryFileSource({
            imageHash: Uint8List.fromList(utf8.encode('another image')),
          }),
        ),
        0,
      );

      expect(files.files, isEmpty);
    });

    test('counts nothing this device has already', () async {
      await addImage();

      expect(
        await repository.putBackMissing(MemoryFileSource({imageHash: image})),
        0,
      );
    });
    test("says what a row's file holds, to find it elsewhere (a PDF on "
        "Jellyfin, the developer's, 27 Nov 2026): a readable one by its "
        'own hash and size, a private one by what was sealed', () async {
      final readable = await addImage();
      expect(await repository.missingFileOf(readable), (
        sha256: imageHash,
        fileName: 'cat.png',
        byteSize: image.length,
        sealed: false,
      ));

      final here = AssetRepository(
        rows,
        server,
        cache,
        FakeAssetSealing(keys: const {'private': 'key-1'}),
        uploadTriggers: triggers.stream,
      );
      addTearDown(here.dispose);
      final private = await addPrivate(here);
      final info = await here.missingFileOf(private);
      expect(info?.sha256, imageHash, reason: 'what was sealed');
      expect(info?.fileName, 'cat.png');
      expect(info?.sealed, isTrue);
      expect(info?.byteSize, (await rows.byId(private))!.byteSize);

      expect(await repository.missingFileOf('none'), isNull);
    });
  });

  group("A suggestion's files (Halkyon's ADR 0065, D17)", () {
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.4 a cheat sheet'));
    final pdfHash = sha256Of(pdf);

    DraftFiles filesOf(Map<String, Object?> index, {required Uint8List bytes}) {
      var fetched = 0;
      return DraftFiles(index, (id) async {
        fetched++;
        if (fetched > 1) {
          throw StateError('fetched twice');
        }
        return bytes;
      });
    }

    Map<String, Object?> indexOf(String hash) => {
      'draft-file': {
        'sha256': hash,
        'mimeType': 'application/pdf',
        'byteSize': pdf.length,
        'payload': {'fileName': 'cheat-sheet.pdf'},
      },
    };

    test('a file the suggestion brings is fetched from it once, checked and '
        "read as the person's own are; theirs still read", () async {
      final own = await addImage();
      final suggested = repository.withForeign(
        filesOf(indexOf(pdfHash), bytes: pdf),
      );
      addTearDown(suggested.dispose);

      final file = await suggested.fileOf('draft-file');
      expect(file?.bytes, pdf);
      expect(file?.fileName, 'cheat-sheet.pdf');
      expect(file?.mimeType, 'application/pdf');
      expect(await suggested.byteSizeOf('draft-file'), pdf.length);
      // Kept by its hash: read again without fetching.
      expect((await suggested.fileOf('draft-file'))?.bytes, pdf);
      expect((await suggested.fileOf(own))?.bytes, image);
      // The person's own repository knows nothing of it, and owes no upload.
      expect(await repository.fileOf('draft-file'), isNull);
      expect(cache.pending, {imageHash});
    });

    test(
      'a file that is not what the suggestion said it is is not read',
      () async {
        final suggested = repository.withForeign(
          filesOf(indexOf(pdfHash), bytes: Uint8List.fromList([1, 2, 3])),
        );
        addTearDown(suggested.dispose);

        expect(await suggested.fileOf('draft-file'), isNull);
        expect(await cache.read(pdfHash), isNull);
      },
    );
  });
}
