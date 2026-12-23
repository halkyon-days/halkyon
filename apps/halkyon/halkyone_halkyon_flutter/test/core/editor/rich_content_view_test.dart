import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, RichContent content) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: ListView(children: [HalkyonContentView(content: content)]),
        ),
      ),
    );
    // Flushes the editor's timers.
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('sets furigana above the text it reads, the text on the line', (
    tester,
  ) async {
    await show(
      tester,
      RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  {
                    'insert': '漢字',
                    'attributes': {'ruby': 'かんじ'},
                  },
                  {'insert': 'を読む'},
                ],
              },
            },
          ],
        },
      }),
    );

    final reading = tester.getRect(find.text('かんじ'));
    final text = tester.getRect(find.text('漢字'));
    expect(reading.bottom, lessThanOrEqualTo(text.top + 1));
    expect(reading.center.dx, moreOrLessEquals(text.center.dx, epsilon: 1));
    expect(tester.getSize(find.text('かんじ')).height, lessThan(text.height));

    // Unseen until the pointer is over it, or a long press shows it; its
    // room is kept, so the line doesn't move.
    double shown() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text('かんじ'),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;
    expect(shown(), 0);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('漢字')));
    await tester.pumpAndSettle();
    expect(shown(), 1);
    expect(tester.getRect(find.text('漢字')), text);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(shown(), 0);

    await tester.longPress(find.text('漢字'));
    await tester.pumpAndSettle();
    expect(shown(), 1);
    await tester.longPress(find.text('漢字'));
    await tester.pumpAndSettle();
    expect(shown(), 0);
  });

  testWidgets('a reading over text formatted in parts is drawn once, over '
      'all of it', (tester) async {
    await show(
      tester,
      RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  {
                    'insert': '漢',
                    'attributes': {'ruby': 'かんじ', 'bold': true},
                  },
                  {
                    'insert': '字',
                    'attributes': {'ruby': 'かんじ'},
                  },
                ],
              },
            },
          ],
        },
      }),
    );

    expect(find.text('かんじ'), findsOneWidget);
    expect(find.text('漢字'), findsOneWidget);
  });

  test("text typed right after a reading's text goes without the reading, "
      'as after a link', () {
    // The editor's styles set this up as they are made.
    withRuby(
      (context, node, index, text, before, after) => before,
      editing: true,
    );
    final delta = Delta()
      ..insert('漢字', attributes: {rubyKey: 'かんじ'})
      ..insert('を');

    expect(delta.sliceAttributes(2)?[rubyKey], isNull);
    expect(delta.sliceAttributes(1)?[rubyKey], 'かんじ');
  });
}
