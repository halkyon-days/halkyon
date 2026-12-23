// PDFs synced over the network, against a separately started server (ADR
// 0001, rule 9): a PDF's content in its row, its file a file of the person's,
// its reading a log.
//
// Needs `serverpod start` running; tool/check.sh skips these tests. Run them in
// this package with `flutter test -t requires-server`. Each run makes one new
// person on the development database (`signInNewPerson`).
@Tags(['requires-server'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart';

import 'support/sync_devices.dart';

void main() {
  late AuthSuccess person;
  late Directory folder;
  final devices = <SyncDevice>[];

  setUpAll(() async {
    person = await signInNewPerson();
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('pdf_sync_');
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
    devices.clear();
    await folder.delete(recursive: true);
  });

  Future<SyncDevice> device(String name) async {
    final device = await SyncDevice.open(
      person,
      File('${folder.path}/$name.sqlite'),
      space: person.authUserId,
    );
    devices.add(device);
    return device;
  }

  Future<void> syncBoth(SyncDevice phone, SyncDevice laptop) async {
    await phone.sync();
    await laptop.sync();
    await phone.sync();
  }

  /// A PDF no run has stored before, so its file is uploaded anew.
  Uint8List newPdf() => Uint8List.fromList(
    utf8.encode('%PDF-1.7 ${Random().nextInt(1 << 32)} ${DateTime.now()}'),
  );

  /// A studyset with a PDF, added on [phone] and synced to [laptop]; returns
  /// the PDF's id and bytes.
  Future<(String, Uint8List)> shared(
    SyncDevice phone,
    SyncDevice laptop,
  ) async {
    final studyset = await phone.studysets.create(
      StudysetContent.titled('Japanese'),
    );
    final bytes = newPdf();
    final id = (await phone.pdfs.import(
      studyset,
      bytes: bytes,
      fileName: 'Grammar.pdf',
    ) as PdfImported).id;
    await phone.sync();
    await laptop.sync();
    return (id, bytes);
  }

  test('a PDF added on one device reaches the other, its file once '
      'uploaded', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (id, bytes) = await shared(phone, laptop);

    final there = await laptop.pdfs.byId(id);
    expect(there?.content.title, 'Grammar');

    await phone.assets.uploadPending();
    final file = await laptop.assets.fileOf(there!.content.assetId);
    expect(file?.bytes, bytes);
    expect(file?.mimeType, 'application/pdf');
  });

  test('reading on two devices counts the furthest page of both, and a '
      'fresh start on one reaches the other', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (id, _) = await shared(phone, laptop);

    await phone.pdfs.reached(id, 5);
    await laptop.pdfs.reached(id, 9);
    await syncBoth(phone, laptop);
    for (final device in [phone, laptop]) {
      expect(await device.pdfs.furthestPages(), {id: 9});
    }

    await phone.pdfs.resetReading(id);
    await syncBoth(phone, laptop);

    expect(await laptop.pdfs.furthestPages(), isEmpty);
  });

  test("a deleted PDF's content is blank on the server, and its reading "
      'and its file go', () async {
    final phone = await device('phone');
    final laptop = await device('laptop');
    final (id, _) = await shared(phone, laptop);
    final assetId = (await phone.pdfs.byId(id))!.content.assetId;
    await phone.pdfs.reached(id, 3);
    await syncBoth(phone, laptop);

    await phone.pdfs.delete(id);
    await phone.sync();
    await laptop.sync();

    expect(await laptop.pdfs.byId(id), isNull);
    expect(await laptop.pdfs.furthestPages(), isEmpty);
    // The engine keeps deleted rows until the space is deleted, so their
    // content has to be gone (ADR 0002, rule 2).
    // SELECT "payload" FROM "pdf_source" WHERE "id" = $1
    final sources = await queryServer(
      'SELECT "payload" FROM "pdf_source" WHERE "id" = @id:uuid',
      {'id': id},
    );
    expect(sources, isNotEmpty);
    expect([for (final row in sources) row.single], everyElement(isEmpty));
    // SELECT "payload" FROM "asset" WHERE "id" = $1
    final assets = await queryServer(
      'SELECT "payload" FROM "asset" WHERE "id" = @id:uuid',
      {'id': assetId},
    );
    expect([for (final row in assets) row.single], everyElement(isEmpty));
  });
}
