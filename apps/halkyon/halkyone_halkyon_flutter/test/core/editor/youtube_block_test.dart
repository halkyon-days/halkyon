import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_youtube_videos.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeYoutubeVideos videos;

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        dependencies: testDependencies(videos: videos),
        child: MaterialApp(
          theme: halkyonTheme(Brightness.light),
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<EditorState> edit(WidgetTester tester, RichContent content) async {
    await pump(
      tester,
      SizedBox(
        height: 600,
        child: HalkyonContentEditor(
          initialContent: content,
          onChanged: (_) {},
          formatBar: true,
        ),
      ),
    );
    await tester.tap(find.byType(AppFlowyEditor));
    await tester.pump(const Duration(seconds: 1));
    return tester
        .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
        .editorState;
  }

  RichContent video({int? start, String? caption}) => Document(
    root: pageNode(
      children: [
        Node(
          type: youtubeBlockType,
          attributes: {
            youtubeVideoKey: 'dQw4w9WgXcQ',
            youtubeStartKey: ?start,
            youtubeCaptionKey: ?caption,
          },
        ),
      ],
    ),
  ).toRichContent();

  FilledButton save(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'));

  setUp(() => videos = FakeYoutubeVideos());

  testWidgets('a video goes in from its link, saved once one is found, with '
      'where it starts and a caption', (tester) async {
    final editorState = await edit(tester, RichContent.empty());

    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('YouTube video'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YouTube video'));
    await tester.pumpAndSettle();
    expect(save(tester).onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextField, 'YouTube link'),
      'https://example.com/cat',
    );
    await tester.pump();
    expect(find.text('No YouTube video in this link.'), findsOneWidget);
    expect(save(tester).onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextField, 'YouTube link'),
      'https://youtu.be/dQw4w9WgXcQ?t=90',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Caption'), 'Listen');
    await tester.pump();
    expect(find.text('Found the video, starting at 1:30.'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final block = editorState.document.root.children.first;
    expect(block.type, youtubeBlockType);
    expect(block.attributes, {
      youtubeVideoKey: 'dQw4w9WgXcQ',
      youtubeStartKey: 90,
      youtubeCaptionKey: 'Listen',
    });
    expect(videos.played, isEmpty);
  });

  testWidgets('a tap on a video in the editor opens it to change', (
    tester,
  ) async {
    final editorState = await edit(tester, video(caption: 'Listen'));

    await tester.tap(find.byTooltip('Edit video'));
    await tester.pumpAndSettle();
    expect(find.text('https://www.youtube.com/watch?v=dQw4w9WgXcQ'), findsOne);
    await tester.enterText(find.widgetWithText(TextField, 'Caption'), 'Hear');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      editorState.document.root.children.first.attributes[youtubeCaptionKey],
      'Hear',
    );
  });

  testWidgets('shown read-only, nothing loads until a tap, which opens it '
      "outside the app where it can't play inside", (tester) async {
    await pump(tester, HalkyonContentView(content: video(start: 90)));

    expect(find.text('YouTube video'), findsOneWidget);
    expect(find.text('YouTube · from 1:30'), findsOneWidget);
    expect(videos.played, isEmpty);

    await tester.tap(find.byTooltip('Open on YouTube'));
    await tester.pump();

    expect(videos.opened, [(id: 'dQw4w9WgXcQ', start: 90)]);
    expect(videos.played, isEmpty);
  });

  testWidgets('where videos play inside the app, a tap plays it in place', (
    tester,
  ) async {
    videos = FakeYoutubeVideos(playInApp: true);
    await pump(tester, HalkyonContentView(content: video(caption: 'Listen')));

    expect(find.text('Listen'), findsOneWidget);
    await tester.tap(find.byTooltip('Play video'));
    await tester.pump();

    expect(find.text('Playing dQw4w9WgXcQ from 0'), findsOneWidget);
    expect(videos.opened, isEmpty);
  });

  testWidgets("a video whose id can't be read says so", (tester) async {
    await pump(
      tester,
      HalkyonContentView(
        content: Document(
          root: pageNode(
            children: [
              Node(
                type: youtubeBlockType,
                attributes: {youtubeVideoKey: 'nope'},
              ),
            ],
          ),
        ).toRichContent(),
      ),
    );

    expect(find.text("This video's link can't be read."), findsOneWidget);
  });
}
