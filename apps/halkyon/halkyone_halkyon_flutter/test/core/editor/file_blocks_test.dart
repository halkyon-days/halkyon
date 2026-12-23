import 'dart:convert';
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache, sha256Of;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/stored_file_image.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/file_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_sound_player.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeCardGateway cardGateway;
  late CardRepository cards;
  late FakeAssetGateway assetGateway;
  late MemoryFileCache files;
  late AssetRepository assets;
  late FakeSoundPlayer sounds;

  setUp(() {
    cardGateway = FakeCardGateway();
    cards = CardRepository(cardGateway);
    assetGateway = FakeAssetGateway();
    files = MemoryFileCache();
    assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      files,
      FakeAssetSealing(),
    );
    sounds = FakeSoundPlayer();
  });
  tearDown(() async {
    await cards.dispose();
    await assets.dispose();
  });

  /// Rich content of [blocks].
  RichContent content(List<Node> blocks) =>
      Document(root: pageNode(children: blocks)).toRichContent();

  /// Studies a card whose front is [front].
  Future<void> study(WidgetTester tester, RichContent front) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await cards.create(
      'japanese',
      CardContent(front: front, back: RichContent.plain('back')),
    );
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        cardGateway: cardGateway,
        assetGateway: assetGateway,
        assetFiles: files,
        sounds: sounds,
      ),
      location: RoutePaths.study('japanese'),
    );
  }

  Future<String> add(String text, String mimeType) => assets.add(
    Uint8List.fromList(utf8.encode(text)),
    fileName: 'file',
    mimeType: mimeType,
    studysetId: null,
  );

  testWidgets("shows an image from the person's files", (tester) async {
    final image = await add('an image', 'image/png');

    await study(tester, content([fileImageNode(image)]));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is StoredFileImage &&
            (widget.image as StoredFileImage).assetId == image,
      ),
      findsOneWidget,
    );
  });

  testWidgets('says so for an image not on this device yet', (tester) async {
    assetGateway.receiveRemote((
      id: 'elsewhere',
      sha256: sha256Of([1]),
      mimeType: 'image/png',
      byteSize: 1,
      payload: encodeAssetPayload(fileName: 'cat.png'),
    ));

    await study(tester, content([fileImageNode('elsewhere')]));
    await tester.pump();

    expect(
      find.textContaining("This image isn't on this device yet"),
      findsOneWidget,
    );
  });

  testWidgets("says so for an image whose file is here but can't be read", (
    tester,
  ) async {
    final image = await add('no image at all', 'image/png');

    await study(tester, content([fileImageNode(image)]));
    // Decoding runs in the engine, beyond the test's fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();

    expect(find.textContaining("This image can't be shown"), findsOneWidget);
    expect(find.textContaining("isn't on this device"), findsNothing);
  });

  testWidgets('fetches no image from the web', (tester) async {
    await study(
      tester,
      content([imageNode(url: 'https://tracker.example/pixel.png')]),
    );

    expect(find.text("Files from the web aren't shown."), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('plays a sound, and stops it', (tester) async {
    final sound = await add('neko', 'audio/mpeg');

    await study(tester, content([audioNode(sound)]));
    await tester.tap(find.text('Play sound'));
    await tester.pumpAndSettle();

    expect(sounds.played, [files.pathOf(sha256Of(utf8.encode('neko')))]);
    expect(find.text('Stop sound'), findsOneWidget);

    await tester.tap(find.text('Stop sound'));
    await tester.pumpAndSettle();

    expect(sounds.current, isNull);
    expect(find.text('Play sound'), findsOneWidget);
  });

  testWidgets('says so for a sound not on this device yet', (tester) async {
    await study(tester, content([audioNode('elsewhere')]));
    await tester.tap(find.text('Play sound'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining("This sound isn't on this device yet"),
      findsOneWidget,
    );
    expect(sounds.played, isEmpty);
  });

  testWidgets("says so for a sound whose file is here but won't play", (
    tester,
  ) async {
    final sound = await add('neko', 'audio/mpeg');
    sounds.failPlay = Exception('Format not supported');

    await study(tester, content([audioNode(sound)]));
    await tester.tap(find.text('Play sound'));
    await tester.pumpAndSettle();

    expect(find.textContaining("This sound can't be played"), findsOneWidget);
    // Trying again wouldn't change the file.
    expect(find.text('Try again'), findsNothing);
  });
}
