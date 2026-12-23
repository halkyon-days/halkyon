import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/device_archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

/// An archive read from its file on the device (the developer's, 5 Dec
/// 2026: a library of 910 MB, read whole, took 11.5 GB): what it holds is
/// what reading its bytes gives, but its files are read from the zip one at
/// a time, each held to its hash.
void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('archive_file');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  Uint8List bytes(int length, int seed) {
    final random = Random(seed);
    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256)),
    );
  }

  String hashOf(List<int> content) => sha256.convert(content).toString();

  ExportFile json(String path, Object? value) =>
      (path: path, bytes: Uint8List.fromList(utf8.encode(jsonEncode(value))));

  /// A studyset's archive under [prefix] (a library's folder, or none),
  /// with [files] by their hashes.
  List<ExportFile> studyset(
    String prefix,
    String id,
    Map<String, Uint8List> files,
  ) => [
    json('${prefix}archive.json', {'format': 1}),
    json('${prefix}studyset.json', {
      'id': id,
      'payload': {'title': 'Set $id'},
    }),
    json('${prefix}files.json', {
      for (final hash in files.keys)
        hash: {'sha256': hash, 'mimeType': 'application/pdf'},
    }),
    for (final MapEntry(:key, :value) in files.entries)
      (path: '${prefix}files/$key', bytes: value),
  ];

  String write(Uint8List zip) {
    final file = File('${folder.path}/archive.zip')..writeAsBytesSync(zip);
    return file.path;
  }

  Future<void> sameAsFromBytes(
    List<ImportArchive> fromFile,
    List<ImportArchive> fromBytes,
  ) async {
    expect(fromFile, hasLength(fromBytes.length));
    for (var i = 0; i < fromFile.length; i++) {
      expect(fromFile[i].items, fromBytes[i].items);
      expect(
        fromFile[i].files.hashes.toSet(),
        fromBytes[i].files.hashes.toSet(),
      );
      for (final hash in fromBytes[i].files.hashes) {
        expect(
          await fromFile[i].files.read(hash),
          await fromBytes[i].files.read(hash),
        );
      }
    }
  }

  test("a studyset's archive: its entries read, its files read as asked, "
      'the same as from its bytes', () async {
    final pdf = bytes(300000, 1);
    final image = bytes(1000, 2);
    final zip = zipExport(
      studyset('', 'a', {hashOf(pdf): pdf, hashOf(image): image}),
    );
    final fromFile = readArchivesFromFile(write(zip));
    expect(fromFile.single.files, isA<ZipFileSource>());
    await sameAsFromBytes(fromFile, readArchives(zip));
  });

  test("a library's: each folder's archive with its own files", () async {
    final one = bytes(5000, 3);
    final two = bytes(7000, 4);
    final zip = zipExport([
      json('library.json', {
        'format': 1,
        'studysets': ['one', 'two'],
      }),
      ...studyset('one/', 'a', {hashOf(one): one}),
      ...studyset('two/', 'b', {hashOf(two): two}),
    ]);
    final archives = readArchivesFromFile(write(zip));
    expect(
      [for (final a in archives) a.files.hashes.toList()],
      [
        [hashOf(one)],
        [hashOf(two)],
      ],
    );
    await sameAsFromBytes(archives, readArchives(zip));
  });

  test(
    'files stored as they are, uncompressed, read as deflated ones are',
    () async {
      final pdf = bytes(20000, 5);
      final archive = Archive();
      for (final file in studyset('', 'a', {hashOf(pdf): pdf})) {
        archive.add(
          ArchiveFile.bytes(file.path, file.bytes)
            ..compression = CompressionType.none,
        );
      }
      final zip = ZipEncoder().encodeBytes(archive);
      await sameAsFromBytes(
        readArchivesFromFile(write(zip)),
        readArchives(zip),
      );
    },
  );

  test(
    "a file that isn't what its hash says is refused as it is read",
    () async {
      final pdf = bytes(1000, 6);
      final wrong = hashOf([1, 2, 3]);
      final archives = readArchivesFromFile(
        write(zipExport(studyset('', 'a', {wrong: pdf}))),
      );
      await expectLater(
        archives.single.files.read(wrong),
        throwsA(isA<StateError>()),
      );
    },
  );

  test("what isn't a zip, or isn't there, is no archive", () {
    final notZip = File('${folder.path}/note.zip')
      ..writeAsStringSync('not a zip');
    for (final path in [notZip.path, '${folder.path}/missing.zip']) {
      expect(
        () => readArchivesFromFile(path),
        throwsA(
          isA<ArchiveUnreadable>().having(
            (e) => e.problem,
            'problem',
            ArchiveProblem.notAnArchive,
          ),
        ),
        reason: path,
      );
    }
  });
}
