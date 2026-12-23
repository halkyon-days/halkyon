import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/widget/bar_chart.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeReviewGateway reviewGateway;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    cardGateway = FakeCardGateway();
    reviewGateway = FakeReviewGateway();
  });

  /// A card of Japanese, rated with each of [ratings]: when, how, and how
  /// long it took.
  Future<void> studied(
    List<({Duration ago, Rating rating, Duration took})> ratings,
  ) async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    final reviews = ReviewRepository(reviewGateway);
    addTearDown(reviews.dispose);
    final card = await cards.create(
      'japanese',
      CardContent(front: RichContent.plain('猫'), back: RichContent.empty()),
    );
    for (final (:ago, :rating, :took) in ratings) {
      await reviews.record(
        cardId: card,
        rating: rating,
        reviewedAt: clock.now().toUtc().subtract(ago),
        duration: took,
      );
    }
  }

  Future<void> showStatistics(WidgetTester tester, {double width = 400}) async {
    tester.view
      ..physicalSize = Size(width, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        reviewGateway: reviewGateway,
      ),
    );
    await openTab(tester, 'Profile');
    await tester.tap(find.widgetWithText(Tab, 'My progress'));
    await tester.pumpAndSettle();
    // Worked out once the reviews stop changing for a moment.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets("the Profile tab's My progress shows the week: its study time "
      'against the week before, each card counted for at most a minute, the '
      'cards learned, the days studied, by studyset, the ratings and all '
      "time (the developer's, 27 Nov 2026, as Vaia's)", (tester) async {
    // Today 2 min (one card left on the screen for ten); a week ago 1 min.
    await studied([
      (
        ago: Duration.zero,
        rating: Rating.easy,
        took: const Duration(minutes: 10),
      ),
      (
        ago: Duration.zero,
        rating: Rating.good,
        took: const Duration(seconds: 60),
      ),
      (
        ago: const Duration(days: 7),
        rating: Rating.again,
        took: const Duration(seconds: 60),
      ),
    ]);
    await showStatistics(tester);

    expect(find.text('2 min'), findsWidgets);
    expect(find.text('+100% vs the week before'), findsOneWidget);
    expect(find.text('Cards learned'), findsOneWidget);
    expect(find.text('Learning days'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^1 of [1-7]$')), findsOneWidget);
    expect(find.text('By studyset'), findsOneWidget);
    expect(find.text('Japanese'), findsWidgets);
    expect(find.text('2 cards rated'), findsOneWidget);
    expect(find.text('Perfect 1'), findsOneWidget);
    expect(find.text('Bad 0'), findsOneWidget);
    expect(find.text('All time'), findsOneWidget);
    expect(find.text('3 min'), findsOneWidget);
    expect(find.byType(BarChart), findsNWidgets(2));
  });

  testWidgets('Year shows the year by months, stepped back and forth, never '
      'past this one', (tester) async {
    await studied([
      (
        ago: Duration.zero,
        rating: Rating.good,
        took: const Duration(seconds: 20),
      ),
    ]);
    await showStatistics(tester);
    final year = clock.now().year;

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('$year'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, LucideIcons.chevronRight),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Earlier'));
    await tester.pumpAndSettle();
    expect(find.text('${year - 1}'), findsOneWidget);
    expect(find.text('No cards rated'), findsOneWidget);
    await tester.tap(find.byTooltip('Later'));
    await tester.pumpAndSettle();
    expect(find.text('$year'), findsOneWidget);
  });

  testWidgets('a tap on a bar says what it holds', (tester) async {
    await studied([
      (
        ago: Duration.zero,
        rating: Rating.again,
        took: const Duration(seconds: 30),
      ),
    ]);
    await showStatistics(tester);

    // Today's bar, in the week from Monday.
    final chart = tester.getRect(find.byType(BarChart).first);
    final today = clock.now().weekday - 1;
    await tester.tapAt(
      Offset(
        chart.left + 24 + (chart.width - 24) / 7 * (today + 0.5),
        chart.center.dy,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining(' · 1 min'), findsOneWidget);
    expect(find.textContaining(' · 1 card rated'), findsOneWidget);
  });

  testWidgets('from expanded windows on, the counts stand beside the study '
      'time', (tester) async {
    await studied([
      (
        ago: Duration.zero,
        rating: Rating.good,
        took: const Duration(seconds: 20),
      ),
    ]);
    await showStatistics(tester, width: 1200);

    final time = tester.getRect(
      find
          .ancestor(
            of: find.byType(BarChart).first,
            matching: find.byType(Card),
          )
          .first,
    );
    final learned = tester.getRect(find.text('Cards learned'));
    expect(learned.left, greaterThan(time.right));
    expect(learned.top, lessThan(time.bottom));
  });

  testWidgets('says so while nothing was studied', (tester) async {
    await showStatistics(tester);

    expect(find.textContaining('Nothing studied yet'), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets("the Profile's own tab shows the streak and this week's study "
      'time against the last, See trends opening My progress (the '
      "developer's, 27 Nov 2026, as Vaia's)", (tester) async {
    await studied([
      (
        ago: Duration.zero,
        rating: Rating.good,
        took: const Duration(minutes: 2),
      ),
      (
        ago: Duration.zero,
        rating: Rating.good,
        took: const Duration(minutes: 1),
      ),
      (
        ago: const Duration(days: 7),
        rating: Rating.good,
        took: const Duration(minutes: 1),
      ),
    ]);
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        reviewGateway: reviewGateway,
      ),
    );
    await openTab(tester, 'Profile');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('1 day streak'), findsOneWidget);
    expect(find.text('2 min'), findsOneWidget);
    expect(find.text('+100%'), findsOneWidget);
    expect(find.text('1 min more than last week'), findsOneWidget);
    expect(find.text('Cards learned'), findsNothing);

    await tester.tap(find.text('See trends'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Cards learned'), findsOneWidget);
  });
}
