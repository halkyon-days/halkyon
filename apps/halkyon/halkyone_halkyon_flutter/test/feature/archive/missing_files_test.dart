import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart' show FakeFilePicker;
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';
import 'archive_test.dart' show japanese, zip;

/// The Library's Add missing files, in its Import sheet (the developer's, 21
/// and 27 Nov 2026): the
/// files a device added and never uploaded, back from the archives they
/// came from, by their SHA-256.
void main() {
  final image = Uint8List.fromList(utf8.encode('an image'));
  final imageHash = sha256.convert(image).toString();

  late FakeFilePicker files;
  late FakeAssetGateway assets;

  setUp(() {
    files = FakeFilePicker();
    assets = FakeAssetGateway()
      ..receiveRemote((
        id: 'image',
        sha256: imageHash,
        mimeType: 'image/png',
        byteSize: image.length,
        payload: encodeAssetPayload(fileName: 'cat.png'),
      ));
  });

  Future<void> addMissingFrom(
    WidgetTester tester,
    Map<String, Object> archive,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    files.next = (name: 'japanese.zip', bytes: zip(archive));
    await pumpApp(
      tester,
      testDependencies(files: files, assetGateway: assets),
      location: RoutePaths.library,
    );
    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add missing files'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('takes the files missing here from an archive picked, and says '
      'how many', (tester) async {
    await addMissingFrom(tester, {...japanese(), 'files/$imageHash': image});

    expect(find.text('Added 1 missing file.'), findsOneWidget);
  });

  testWidgets('says so where the archive holds none of them', (tester) async {
    await addMissingFrom(tester, japanese());

    expect(
      find.text('The archive holds none of the files missing here.'),
      findsOneWidget,
    );
  });

  testWidgets('says so where the file is no archive', (tester) async {
    await addMissingFrom(tester, {'something.txt': 'else'});

    expect(find.text("This archive can't be read."), findsOneWidget);
  });
}
