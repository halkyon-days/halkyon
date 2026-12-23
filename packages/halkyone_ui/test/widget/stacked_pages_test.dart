import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// From medium windows on, beside the rail or the sidebar, pages stack as
/// Vaia's do (the developer's, 18 and 19 Dec 2026): a page rises from
/// below; in the tabs' panel it settles as a card a little below the top,
/// the page beneath narrowing to peek out above it, seen only; a screen
/// over the tabs in a frame keeps the frame's tint where it is, its panel
/// alone rising. Phones keep their platform's.
void main() {
  // How often each page was made, to tell it kept its state, and which
  // were tapped.
  late Map<String, int> made;

  /// The window [width] wide, the tabs' panel beside a rail holding a
  /// navigator whose first page is "Beneath"; [paneless], that page alone
  /// in the app's navigator, as a screen over the tabs.
  Future<void> show(
    WidgetTester tester,
    double width, {
    bool paneless = false,
  }) async {
    made = {};
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tint = ScreenTint();
    addTearDown(tint.dispose);
    await tester.pumpWidget(
      _Counter(
        made: made,
        child: testApp(
          paneless
              ? const _Counted('Beneath')
              : TintFrame(
                  tint: tint,
                  rail: const SizedBox(width: 80),
                  child: Builder(
                    builder: (context) => Navigator(
                      onGenerateRoute: (_) => const StackedPage<void>(
                        child: _Counted('Beneath'),
                      ).createRoute(context),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  NavigatorState navigator(WidgetTester tester) =>
      tester.state<NavigatorState>(find.byType(Navigator).last);

  void push(WidgetTester tester, String label) {
    final context = tester.element(find.byType(Navigator).last);
    navigator(tester).push(
      StackedPage<void>(child: _Counted(label)).createRoute(context),
    );
  }

  Rect rectOf(WidgetTester tester, String label) =>
      tester.getRect(find.byKey(ValueKey(label), skipOffstage: false));

  Rect panel(WidgetTester tester) =>
      tester.getRect(find.byKey(TintFrame.bodyKey));

  testWidgets('another page of the same key, as a path naming another '
      'project gives, shows in place of the one open', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> open(String project) async {
      await tester.pumpWidget(
        testApp(
          Navigator(
            pages: [
              const StackedPage<void>(
                key: ValueKey('/browse'),
                child: Text('Browse'),
              ),
              StackedPage<void>(
                key: const ValueKey('/browse/projects/:id'),
                child: Text(project),
              ),
            ],
            onDidRemovePage: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open('Garden');
    expect(find.text('Garden'), findsOneWidget);

    await open('Kitchen');

    expect(find.text('Kitchen'), findsOneWidget);
    expect(find.text('Garden', skipOffstage: false), findsNothing);
  });

  testWidgets('wide, a page rises from below and settles as a card below '
      "the panel's top, the page beneath narrowing to peek out above it, "
      'seen only, both keeping their state; back lets it down', (
    tester,
  ) async {
    await show(tester, 1200);
    final whole = panel(tester);
    expect(rectOf(tester, 'Beneath'), whole);

    push(tester, 'Above');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rectOf(tester, 'Above').top, greaterThan(whole.top + 12));
    expect(rectOf(tester, 'Above').width, whole.width, reason: 'no zoom');
    await tester.pumpAndSettle();

    expect(
      rectOf(tester, 'Above'),
      Rect.fromLTRB(whole.left, whole.top + 12, whole.right, whole.bottom),
    );
    final beneath = rectOf(tester, 'Beneath');
    expect(beneath.left, whole.left + 12, reason: 'narrower');
    expect(beneath.right, whole.right - 12);
    expect(beneath.top, whole.top, reason: 'peeking out above the card');
    expect(
      find.text('Beneath', skipOffstage: false),
      findsOneWidget,
      reason: 'still painted',
    );
    expect(find.text('Beneath'), findsNothing, reason: 'but seen only');
    expect(find.bySemanticsLabel('Above'), findsOneWidget);
    expect(find.bySemanticsLabel('Beneath'), findsNothing);
    expect(made['Above'], 1, reason: 'the page settled kept its state');

    navigator(tester).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(rectOf(tester, 'Above').top, greaterThan(whole.top + 12));
    await tester.pumpAndSettle();
    expect(find.text('Above'), findsNothing);
    expect(rectOf(tester, 'Beneath'), whole);
    expect(find.text('Beneath'), findsOneWidget, reason: 'onstage again');
    expect(made['Beneath'], 1, reason: 'the page beneath kept its state');
  });

  testWidgets('however deep the stack, one edge peeks out above the card', (
    tester,
  ) async {
    await show(tester, 1200);
    final whole = panel(tester);
    push(tester, 'Above');
    await tester.pumpAndSettle();
    push(tester, 'Top');
    await tester.pumpAndSettle();
    final above = rectOf(tester, 'Above');
    final beneath = rectOf(tester, 'Beneath');
    expect(
      [above.left, above.top, above.right],
      [beneath.left, beneath.top, beneath.right],
      reason: 'the page below the top one hidden by it',
    );
    expect(rectOf(tester, 'Top').top, whole.top + 12);
  });

  testWidgets("the tabs' panel paints none of its own, each page a card, "
      "and a tap on the page peeking out above one is nobody's", (
    tester,
  ) async {
    await show(tester, 1200);
    expect(
      tester.widget<Container>(find.byKey(TintFrame.bodyKey)).decoration,
      isNull,
    );
    push(tester, 'Above');
    await tester.pumpAndSettle();
    await tester.tapAt(panel(tester).topCenter.translate(0, 6));
    await tester.pumpAndSettle();
    expect(made['tapped Beneath'], isNull);
  });

  // A card's border was drawn over its page filled, hiding it (the
  // developer's, 19 Dec 2026: the rail alone showed).
  testWidgets("a card's border, drawn over its page, leaves it seen", (
    tester,
  ) async {
    await show(tester, 1200);
    push(tester, 'Above');
    await tester.pumpAndSettle();
    for (final label in ['Beneath', 'Above']) {
      final over = find.ancestor(
        of: find.byKey(ValueKey(label), skipOffstage: false),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.position == DecorationPosition.foreground,
        ),
      );
      expect(over, findsWidgets);
      for (final box in tester.widgetList<DecoratedBox>(over)) {
        final decoration = box.decoration;
        expect(
          decoration is ShapeDecoration
              ? decoration.color
              : (decoration as BoxDecoration).color,
          isNull,
          reason: label,
        );
      }
    }
  });

  testWidgets('over the tabs, a page rises whole from below', (tester) async {
    await show(tester, 1200, paneless: true);
    navigator(tester).push(
      MaterialPageRoute<void>(builder: (context) => const _Counted('Above')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rectOf(tester, 'Above').top, greaterThan(0));
    await tester.pumpAndSettle();
    expect(rectOf(tester, 'Above'), const Rect.fromLTWH(0, 0, 1200, 800));
  });

  testWidgets("over the tabs, a framed screen's tint stays where it is, "
      'fading in, and its panel alone rises, a sheet laid on top', (
    tester,
  ) async {
    await show(tester, 1200, paneless: true);
    navigator(tester).push(
      MaterialPageRoute<void>(
        builder: (context) => const FramedScreen(child: _Counted('Above')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getRect(find.byType(TintFrame)),
      const Rect.fromLTWH(0, 0, 1200, 800),
      reason: 'the frame stays',
    );
    final tint = tester.widget<FadeTransition>(
      find
          .descendant(
            of: find.byType(TintFrame),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(tint.opacity.value, inExclusiveRange(0, 1), reason: 'fading in');
    final rising = rectOf(tester, 'Above');
    await tester.pumpAndSettle();
    final settled = rectOf(tester, 'Above');
    expect(rising.top, greaterThan(settled.top), reason: 'the panel rises');
    expect(
      settled.top,
      tester.getRect(find.byKey(TintFrame.bodyKey)).top + 1,
      reason: 'in the panel, within its edge',
    );
  });

  testWidgets("on a phone's width, the platform's own, and the page "
      'beneath is not painted once covered', (tester) async {
    await show(tester, 400, paneless: true);
    push(tester, 'Above');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rectOf(tester, 'Above').top, 0);
    await tester.pumpAndSettle();
    expect(find.text('Beneath'), findsNothing);
  });

  testWidgets('with animations turned down, the page is there at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await show(tester, 1200);
    final whole = panel(tester);
    push(tester, 'Above');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(
      rectOf(tester, 'Above'),
      Rect.fromLTRB(whole.left, whole.top + 12, whole.right, whole.bottom),
    );
    await tester.pumpAndSettle();
  });
}

/// Counts the pages made below it, by their labels.
class const _Counter({
  required final Map<String, int> made,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_Counter oldWidget) => false;
}

/// A page whose state counts as it is made, and that counts its taps.
class const _Counted(final String label) extends StatefulWidget {
  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState() extends State<_Counted> {
  Map<String, int> get _made =>
      context.getInheritedWidgetOfExactType<_Counter>()!.made;

  @override
  void initState() {
    super.initState();
    _made[widget.label] = (_made[widget.label] ?? 0) + 1;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _made['tapped ${widget.label}'] = 1,
    child: SizedBox.expand(
      key: ValueKey(widget.label),
      child: Align(alignment: Alignment.topLeft, child: Text(widget.label)),
    ),
  );
}
