import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_extras.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/memory_device_settings_store.dart';
import 'card_widgets_test.dart' show paragraph;

/// The hints sheet's buttons in its title row, left of × (the developer's
/// decision of 17 Nov 2026).
void main() {
  String? copied;

  setUp(() => copied = null);

  /// A hint with furigana over it, from JMdict's examples.
  List<RichContent> withReadings() => DictionaryWord.fromEntry(
    ref: (source: 'jmdict', id: '1358280'),
    headword: '食べる',
    reading: 'たべる',
    labels: const [],
    entry:
        '{"senses":[{"glosses":["to eat"],"examples":['
        '{"text":"食べ","ja":"果物を食べた。","en":"I ate fruit.",'
        '"ruby":[[0,2,"くだもの"],[3,4,"た"]]}]}]}',
  ).card.hints;

  /// Opens the sheet of [hints] in a desktop's window.
  Future<MemoryDeviceSettingsStore> openHints(
    WidgetTester tester,
    List<RichContent> hints,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final store = MemoryDeviceSettingsStore();
    await tester.pumpWidget(
      BlocProvider(
        create: (context) => DeviceSettingsBloc(store, const DeviceSettings()),
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(body: HintsButton(hints: hints)),
        ),
      ),
    );
    await tester.tap(find.byType(HintsButton));
    await tester.pumpAndSettle();
    return store;
  }

  /// The close button's top and left edge.
  Offset close(WidgetTester tester) =>
      tester.getTopLeft(find.byTooltip('Close'));

  /// Expects [finder] in the title row, left of ×.
  void inTitleRow(WidgetTester tester, Finder finder) {
    final rect = tester.getRect(finder);
    final x = tester.getRect(find.byTooltip('Close'));
    expect(rect.center.dy, moreOrLessEquals(x.center.dy, epsilon: 1));
    expect(rect.right, lessThanOrEqualTo(x.left));
    expect(
      find.byTooltip('Copy hint').evaluate().isEmpty ||
          tester.getRect(find.byTooltip('Copy hint')).right >= x.left - 8,
      isTrue,
      reason: 'Copy right beside ×, not in the middle (17 Nov 2026)',
    );
    expect(
      rect.bottom,
      lessThan(tester.getTopLeft(find.byType(HalkyonContentView).first).dy),
      reason: 'above the hint, not in a row of its own',
    );
  }

  final toggle = find.ancestor(
    of: find.byWidgetPredicate(
      (widget) => widget is HalkyonIcon && widget.icon == HalkyonIcons.furigana,
    ),
    matching: find.byType(IconButton),
  );

  testWidgets('the readings toggle and Copy sit in the title row, left of ×, '
      'and act on the hint shown', (tester) async {
    final store = await openHints(tester, [
      ...withReadings(),
      paragraph('a verb'),
    ]);
    inTitleRow(tester, toggle);
    inTitleRow(tester, find.byTooltip('Copy hint'));
    expect(
      tester.getTopLeft(toggle).dx,
      lessThan(tester.getTopLeft(find.byTooltip('Copy hint')).dx),
      reason: 'the toggle, then Copy, then ×',
    );
    expect(close(tester).dx, greaterThan(500));

    RubyText ruby(String reading) => tester.widget<RubyText>(
      find.byWidgetPredicate(
        (widget) => widget is RubyText && widget.reading == reading,
      ),
    );
    expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
    expect(ruby('くだもの').hidden, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(toggle).isSelected, isFalse);
    expect(ruby('くだもの').hidden, isTrue);
    expect(store.writes.last.hintReadings, isFalse);

    await tester.tap(find.byTooltip('Copy hint'));
    await tester.pump();
    expect(copied, '果物を食べた。\nI ate fruit.');
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // The next hint has no readings: no toggle, Copy copying it.
    await tester.tap(find.byTooltip('Next hint'));
    await tester.pumpAndSettle();
    expect(toggle, findsNothing);
    expect(find.byIcon(LucideIcons.languages), findsNothing);
    inTitleRow(tester, find.byTooltip('Copy hint'));
    await tester.tap(find.byTooltip('Copy hint'));
    await tester.pump();
    expect(copied, 'a verb');
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // And back: the toggle again, as the device keeps it.
    await tester.tap(find.byTooltip('Previous hint'));
    await tester.pumpAndSettle();
    inTitleRow(tester, toggle);
    expect(tester.widget<IconButton>(toggle).isSelected, isFalse);
  });

  testWidgets('one hint: its title alone, the buttons still beside ×', (
    tester,
  ) async {
    await openHints(tester, [paragraph('a verb')]);
    expect(find.text('Hint'), findsOneWidget);
    expect(find.byKey(hintsCountKey), findsNothing);
    inTitleRow(tester, find.byTooltip('Copy hint'));
    await tester.tap(find.byTooltip('Copy hint'));
    await tester.pump();
    expect(copied, 'a verb');
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
