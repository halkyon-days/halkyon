import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// The search growing out of an app bar's button (the developer's list of
/// 17 Dec 2026), as Claude's does.
void main() {
  Future<List<String>> show(
    WidgetTester tester, {
    required Size size,
    TextEditingController? controller,
    List<bool>? opened,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final changes = <String>[];
    await tester.pumpWidget(
      testApp(
        Scaffold(
          appBar: SearchAppBar(
            title: const Text('Library'),
            hintText: 'Search studysets',
            searchTooltip: 'Search',
            controller: controller,
            onChanged: changes.add,
            onOpenChanged: opened?.add,
            actions: [
              IconButton(
                tooltip: 'Options',
                icon: const Icon(LucideIcons.ellipsisVertical),
                onPressed: () {},
              ),
            ],
          ),
          body: const Center(child: Text('Body')),
        ),
      ),
    );
    return changes;
  }

  Rect fieldRect(WidgetTester tester) =>
      tester.getRect(find.byType(ListSearchBar));

  testWidgets('on a phone it grows over the title, the other actions '
      'folding away, and the arrow before it closes it, emptied', (
    tester,
  ) async {
    final opened = <bool>[];
    final changes = await show(
      tester,
      size: const Size(400, 800),
      opened: opened,
    );
    expect(find.byType(ListSearchBar), findsNothing);

    await tester.tap(find.byTooltip('Search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final growing = tester.getSize(find.byType(ClipRRect).first).width;
    expect(growing, greaterThan(48));
    expect(growing, lessThan(300), reason: 'still growing');

    await tester.pumpAndSettle();
    expect(find.text('Library'), findsNothing);
    expect(find.byTooltip('Options'), findsNothing);
    // From after the arrow to the bar's end, the field having the keys.
    expect(
      tester.getTopLeft(find.byTooltip('Close search')).dx,
      lessThan(fieldRect(tester).left),
    );
    expect(tester.getSize(find.byType(ClipRRect).first).width, 400 - 56 - 8);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );

    await tester.enterText(find.byType(TextField), 'kanji');
    expect(changes, ['kanji']);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(changes, ['kanji', ''], reason: 'closing empties it');
    expect(opened, [true, false]);
    expect(find.byType(ListSearchBar), findsNothing);
    expect(find.text('Library'), findsOneWidget);
    expect(find.byTooltip('Options'), findsOneWidget);
  });

  testWidgets('on a wider window it grows to 400 beside the title, which '
      'stays, and its × closes it, emptied', (tester) async {
    final changes = await show(tester, size: const Size(1200, 800));
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Library'), findsOneWidget);
    expect(find.byTooltip('Options'), findsOneWidget);
    expect(tester.getSize(find.byType(ClipRRect).first).width, 400);
    expect(find.byTooltip('Close search'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'kanji');
    await tester.pump();
    expect(find.byTooltip('Clear search'), findsNothing, reason: 'one ×');
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(changes, ['kanji', '']);
    expect(find.byType(ListSearchBar), findsNothing);
  });

  testWidgets('Ctrl+K opens it ready to type, Escape closes it, and so does '
      'leaving it empty', (tester) async {
    await show(tester, size: const Size(1200, 800));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(ListSearchBar), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ListSearchBar), findsNothing);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(ListSearchBar), findsNothing, reason: 'left empty');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('left with something typed, it stays open; back closes it '
      'before leaving', (tester) async {
    final changes = await show(tester, size: const Size(400, 800));
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kanji');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(ListSearchBar), findsOneWidget);

    final popped = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(popped, isTrue, reason: 'back taken by the search');
    expect(find.byType(ListSearchBar), findsNothing);
    expect(changes, ['kanji', '']);
  });

  testWidgets('a screen opens it through its state', (tester) async {
    final key = GlobalKey<SearchAppBarState>();
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          appBar: SearchAppBar(
            key: key,
            title: const Text('Explore'),
            hintText: 'Search Explore',
            searchTooltip: 'Search',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    key.currentState!.open();
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
  });

  testWidgets('a search already typed shows open from the start', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'kanji');
    addTearDown(controller.dispose);
    await show(tester, size: const Size(400, 800), controller: controller);
    expect(find.byType(ListSearchBar), findsOneWidget);
    expect(find.text('kanji'), findsOneWidget);
  });

  testWidgets('actions before the search stay where they are: on a wider '
      'window it grows over them, they fading, rather than pushing them '
      "aside (the developer's feedback of 18 Dec 2026)", (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          appBar: SearchAppBar(
            title: const Text('Cards'),
            hintText: 'Search cards',
            searchTooltip: 'Search',
            onChanged: (_) {},
            leadingActions: [
              FilledButton(onPressed: () {}, child: const Text('Study')),
              TextButton(onPressed: () {}, child: const Text('Editor')),
            ],
            actions: [
              IconButton(
                tooltip: 'Options',
                icon: const Icon(LucideIcons.ellipsisVertical),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    final study = tester.getRect(find.text('Study'));
    final options = tester.getRect(find.byTooltip('Options'));
    final button = tester.getRect(find.byTooltip('Search'));
    expect(study.right, lessThan(button.left), reason: 'before it');
    expect(button.right, lessThanOrEqualTo(options.left));

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Study')), study, reason: 'not pushed');
    expect(tester.getRect(find.byTooltip('Options')), options);
    final field = fieldRect(tester);
    expect(field.right, closeTo(button.right, 6));
    expect(field.left, lessThan(study.left), reason: 'over them');
    expect(
      tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.text('Study'),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity,
      0,
    );
    expect(find.text('Study').hitTestable(), findsNothing);
  });
}
