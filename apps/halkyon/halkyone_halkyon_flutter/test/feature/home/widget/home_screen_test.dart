import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/favourites_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/goal_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/streak.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/week_overview.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_review_gateway.dart';
import '../../../support/fake_settings_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeCardGateway cardGateway;
  late FakeReviewGateway reviewGateway;
  late FakeSettingsGateway settingsGateway;
  late FakeStudysetGateway studysetGateway;

  setUp(() {
    studysetGateway = FakeStudysetGateway();
    cardGateway = FakeCardGateway();
    reviewGateway = FakeReviewGateway();
    settingsGateway = FakeSettingsGateway();
  });

  Future<void> showHome(WidgetTester tester, {double width = 1200}) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysetGateway,
        cardGateway: cardGateway,
        reviewGateway: reviewGateway,
        settingsGateway: settingsGateway,
      ),
    );
  }

  int streak(WidgetTester tester) =>
      tester.widget<StreakChip>(find.byType(StreakChip)).streak;

  /// Rates a new card in [studyset] [rating], Good by default, at [at], now
  /// by default.
  Future<void> rateToday({
    String studyset = 'japanese',
    DateTime? at,
    Rating rating = Rating.good,
  }) async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    final id = await cards.create(
      studyset,
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await ReviewRepository(reviewGateway).record(
      cardId: id,
      rating: rating,
      reviewedAt: at ?? DateTime.now(),
      duration: Duration.zero,
    );
  }

  /// The studyset [id], titled [title], on this device.
  void stored(String id, String title) => studysetGateway.receiveRemoteChange(
    id,
    encodeStudysetPayload(StudysetContent.titled(title)),
  );

  /// A card never studied in [studyset].
  Future<void> newCard(String studyset) async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await cards.create(
      studyset,
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
  }

  group('Pick up learning', () {
    testWidgets('lists the studysets studied, the one studied last first, '
        "with how much is learnt and today's task, which starts studying "
        'it; one never studied is left out', (tester) async {
      stored('japanese', 'Japanese');
      stored('latin', 'Latin');
      stored('psychology', 'Psychology');
      await rateToday(
        studyset: 'latin',
        at: DateTime.now().subtract(const Duration(days: 3)),
      );
      await rateToday();
      await newCard('japanese');
      await newCard('psychology');
      await showHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Pick up learning'), findsOneWidget);
      expect(find.text('Psychology'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Japanese')).dy,
        lessThan(tester.getTopLeft(find.text('Latin')).dy),
      );
      expect(find.text('Studied today'), findsOneWidget);
      expect(find.text('Studied 3 days ago'), findsOneWidget);
      expect(find.text('Learn 1 new card'), findsOneWidget);

      await tester.tap(find.text('Learn 1 new card'));
      await tester.pumpAndSettle();
      expect(find.byType(StudyScreen), findsOneWidget);
    });

    testWidgets('one done for today says so, Keep going opening its session, '
        "which offers going on past the day's limits (the developer's list "
        'of 17 Dec 2026)', (tester) async {
      stored('japanese', 'Japanese');
      // Rated Perfect: due again in days.
      await rateToday(rating: Rating.easy);
      await showHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Done for today'), findsOneWidget);
      await tester.tap(find.text('Keep going'));
      await tester.pumpAndSettle();
      expect(find.byType(StudyScreen), findsOneWidget);
    });

    testWidgets("a studyset's name opens it", (tester) async {
      stored('japanese', 'Japanese');
      await rateToday();
      await showHome(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Japanese'));
      await tester.pumpAndSettle();
      expect(find.byType(StudysetScreen), findsOneWidget);
    });

    testWidgets('shows three, the others behind Show more', (tester) async {
      for (final (days, name) in [
        (1, 'One'),
        (2, 'Two'),
        (3, 'Three'),
        (4, 'Four'),
      ]) {
        stored(name, name);
        await rateToday(
          studyset: name,
          at: DateTime.now().subtract(Duration(days: days)),
        );
      }
      await showHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Four'), findsNothing);
      await tester.tap(find.text('Show 1 more'));
      await tester.pumpAndSettle();
      expect(find.text('Four'), findsOneWidget);
    });

    testWidgets('with nothing studied yet, it takes no room', (tester) async {
      stored('japanese', 'Japanese');
      await newCard('japanese');
      await showHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Pick up learning'), findsNothing);
    });
  });

  group("Favourites (the developer's, 17 Nov 2026, in place of the "
      "library's shelf of them)", () {
    /// The studyset [id], titled [title], a favourite unless not
    /// [starred], inside [parent] where given.
    void favourite(
      String id,
      String title, {
      String? parent,
      bool starred = true,
      bool archived = false,
    }) => studysetGateway.receiveRemoteChange(
      id,
      encodeStudysetPayload(StudysetContent.titled(title)),
      parentId: parent,
      starredAt: starred ? DateTime.utc(2026, 11, 17) : null,
      archivedAt: archived ? DateTime.utc(2026, 11, 17) : null,
    );

    testWidgets('lists every favourite not archived, a topic naming the '
        'studyset it sits in; a tap opens it', (tester) async {
      favourite('japanese', 'Japanese', starred: false);
      favourite('kana', 'Kana', parent: 'japanese');
      favourite('french', 'French');
      favourite('latin', 'Latin', archived: true);
      await showHome(tester);
      await tester.pumpAndSettle();

      // The tests' language is American English.
      expect(find.text('Favorites'), findsOneWidget);
      final section = find.byType(FavouritesCard);
      Finder inSection(String text) =>
          find.descendant(of: section, matching: find.text(text));
      expect(inSection('Kana'), findsOneWidget);
      expect(inSection('in Japanese'), findsOneWidget);
      expect(inSection('French'), findsOneWidget);
      expect(inSection('in French'), findsNothing);
      expect(inSection('Japanese'), findsNothing);
      expect(inSection('Latin'), findsNothing);

      await tester.tap(inSection('Kana'));
      await tester.pumpAndSettle();
      expect(find.byType(StudysetScreen), findsOneWidget);
    });

    testWidgets('in the order the sidebar lists them', (tester) async {
      favourite('french', 'French');
      favourite('kana', 'Kana');
      await showHome(tester);
      await tester.pumpAndSettle();

      final sidebarOrder = [
        for (final studyset in (await PersonDependencies.of(
          tester.element(find.byType(FavouritesCard)),
        ).studysets.all()))
          if (studyset.isStarred) studyset.content.title,
      ];
      final shown = [...sidebarOrder]
        ..sort(
          (a, b) => tester
              .getTopLeft(find.text(a))
              .dx
              .compareTo(tester.getTopLeft(find.text(b)).dx),
        );
      expect(shown, sidebarOrder);
    });

    testWidgets('on a phone, in a row that scrolls sideways', (tester) async {
      for (var i = 0; i < 6; i++) {
        favourite('set-$i', 'Set $i');
      }
      await showHome(tester, width: 400);
      await tester.pumpAndSettle();

      final row = find.descendant(
        of: find.byType(FavouritesCard),
        matching: find.byType(ListView),
      );
      expect(tester.widget<ListView>(row).scrollDirection, Axis.horizontal);
    });

    testWidgets('with none, it takes no room', (tester) async {
      favourite('japanese', 'Japanese', starred: false);
      await showHome(tester);
      await tester.pumpAndSettle();

      expect(find.text('Favorites'), findsNothing);
      expect(
        tester.getSize(find.byType(FavouritesCard)).height,
        0,
      );
    });
  });

  // The developer's feedback of 18 Dec 2026, as the Library's sections.
  testWidgets('on a phone, the widget scrolled into is named small under '
      'the title, which taps back to the top', (tester) async {
    await rateToday();
    await showHome(tester, width: 400);
    // A phone's height, so that the widgets scroll.
    tester.view.physicalSize = const Size(400, 700);
    await tester.pumpAndSettle();
    String? section() =>
        tester.widget<FoldingTitle>(find.byType(FoldingTitle)).section;
    expect(section(), isNull);

    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    final named = section();
    expect(named, isNotNull);
    expect(
      [
        'Pomodoro',
        'Daily goal',
        'Pick up learning',
        "Today's practice",
        'Favorites',
        'PDF reading deadlines',
        'Week overview',
        'Activity heatmap',
      ],
      contains(named),
    );

    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
    expect(section(), isNull);
  });

  testWidgets('every widget is one card with its title inside (the '
      "developer's list of 17 Dec 2026): Pick up learning a row each "
      'studyset, the favourites chips', (tester) async {
    stored('japanese', 'Japanese');
    stored('latin', 'Latin');
    studysetGateway.receiveRemoteChange(
      'french',
      encodeStudysetPayload(StudysetContent.titled('French')),
      starredAt: DateTime.utc(2026, 11, 17),
    );
    await rateToday();
    await rateToday(studyset: 'latin');
    await showHome(tester);
    await tester.pumpAndSettle();

    for (final title in ['Pick up learning', 'Favorites', 'Your activity']) {
      expect(
        find.ancestor(of: find.text(title), matching: find.byType(Card)),
        findsOneWidget,
        reason: title,
      );
    }
    final pickUp = find.ancestor(
      of: find.text('Pick up learning'),
      matching: find.byType(Card),
    );
    for (final name in ['Japanese', 'Latin']) {
      expect(
        find.descendant(of: pickUp, matching: find.text(name)),
        findsOneWidget,
        reason: name,
      );
    }
    expect(
      find.descendant(of: pickUp, matching: find.byType(Card)),
      findsNothing,
      reason: 'rows, not cards within',
    );
  });

  testWidgets("every widget's title sits in the one header Home's cards "
      "share, the goal's, the Pomodoro's and the week's too (the "
      "developer's, 18 Dec 2026)", (tester) async {
    stored('japanese', 'Japanese');
    await rateToday();
    await showHome(tester);
    await tester.pumpAndSettle();

    for (final title in [
      'Set a study goal',
      'Pomodoro',
      'Pick up learning',
      'Your activity',
    ]) {
      expect(
        find.ancestor(
          of: find.text(title),
          matching: find.byType(HomeCardHeader),
        ),
        findsOneWidget,
        reason: title,
      );
    }
    // the week's: the day picked
    expect(
      find.descendant(
        of: find.byType(WeekOverview),
        matching: find.byType(HomeCardHeader),
      ),
      findsOneWidget,
    );
  });

  testWidgets('cobalt washes down from the top, behind a clear app bar', (
    tester,
  ) async {
    await showHome(tester);

    expect(
      tester.widget<TopGradient>(find.byType(TopGradient)).color,
      Brand.primary,
    );
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      Colors.transparent,
    );
  });

  testWidgets('opens with the goal first, then the Pomodoro timer, each on '
      'a card', (tester) async {
    await showHome(tester, width: 900);

    expect(
      tester.getRect(find.byType(GoalCard)).top,
      lessThan(tester.getRect(find.byType(PomodoroCard)).top),
    );
    expect(
      find.ancestor(of: find.byType(GoalCard), matching: find.byType(Card)),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(GoalCard), matching: find.byType(Card)),
      findsOneWidget,
    );
  });

  testWidgets('the streak sheet: the count once, below the flame, the week as '
      'letters, and what keeps it going', (tester) async {
    await rateToday();
    await showHome(tester, width: 400);

    await tester.tap(find.byType(StreakChip));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);

    expect(
      find.descendant(of: sheet, matching: find.text('1 day streak')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('1')),
      findsNothing,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('M')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Come back tomorrow to keep your streak.'),
      ),
      findsOneWidget,
    );
  });

  // The developer's list of 17 Dec 2026: as wide as the window on the
  // desktop, which its few marks need not be.
  testWidgets('the streak dialog keeps to a width of its own on wide windows', (
    tester,
  ) async {
    await rateToday();
    await showHome(tester, width: 1600);

    await tester.tap(find.byType(StreakChip));
    await tester.pumpAndSettle();

    final column = find
        .ancestor(of: find.text('1 day streak'), matching: find.byType(Column))
        .first;
    expect(tester.getSize(column).width, lessThanOrEqualTo(480));
    expect(find.text('1 day streak'), findsOneWidget);
  });

  testWidgets('the week names the day with its month short, and the '
      "heatmap's days say how much was done", (tester) async {
    await showHome(tester);
    final now = DateTime.now();

    expect(
      find.text(
        '${DateFormat.EEEE('en_US').format(now)}, '
        '${DateFormat.MMMd('en_US').format(now)}',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Tooltip &&
            (widget.message?.startsWith('0 activities · ') ?? false),
      ),
      findsWidgets,
    );
  });

  testWidgets('a card rated today lights the streak and the heatmap', (
    tester,
  ) async {
    await rateToday();

    await showHome(tester);

    expect(streak(tester), 1);
    // The card written and the rating.
    expect(find.text('2 activities in the last year'), findsOneWidget);
  });

  testWidgets('a goal is set in its sheet and shows its progress', (
    tester,
  ) async {
    await showHome(tester);

    await tester.tap(find.text('Set a study goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Per week'));
    await tester.pump();
    await tester.tap(find.byTooltip('Increase'));
    await tester.pump();
    await tester.tap(find.text('Save goal'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly goal'), findsOneWidget);
    // In steps of 5, as the study options.
    expect(find.text('0 of 25 cards this week'), findsOneWidget);
    expect(find.byIcon(LucideIcons.pencil), findsOneWidget);

    await tester.tap(find.text('Weekly goal'));
    await tester.pumpAndSettle();
    // Removing sits below saving.
    expect(
      tester.getRect(find.text('Remove goal')).top,
      greaterThan(tester.getRect(find.text('Save goal')).bottom),
    );
  });

  testWidgets('resting today keeps the streak', (tester) async {
    await showHome(tester);
    expect(streak(tester), 0);

    await tester.tap(find.text('Rest day'));
    await tester.pumpAndSettle();

    expect(streak(tester), 1);
  });

  testWidgets("the rest day sits in the week's header, beside the day "
      'shown', (tester) async {
    await showHome(tester);

    final restDay = tester.getRect(find.text('Rest day'));
    final previous = tester.getRect(find.byTooltip('Previous day'));
    expect(restDay.center.dy, closeTo(previous.center.dy, 2));
    expect(restDay.right, lessThan(previous.left));
  });

  testWidgets('on a phone, the rest day is a snowflake button in the '
      "week's header", (tester) async {
    await showHome(tester, width: 360);
    expect(find.text('Rest day'), findsNothing);

    final restDay = find.byTooltip('Rest day');
    expect(
      tester.getRect(restDay).center.dy,
      closeTo(tester.getRect(find.byTooltip('Previous day')).center.dy, 2),
    );
    await tester.tap(restDay);
    await tester.pumpAndSettle();

    expect(streak(tester), 1);
  });

  testWidgets('a long press arranges the dashboard: a widget hidden stays '
      'hidden', (tester) async {
    await showHome(tester);

    await tester.longPress(find.text('Set a study goal'));
    await tester.pumpAndSettle();
    expect(find.text('Arrange widgets'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide Daily goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Set a study goal'), findsNothing);
    expect(find.text('Your activity'), findsOneWidget);
  });

  testWidgets('with every widget hidden, Customise brings the arranging '
      'back', (tester) async {
    await showHome(tester);
    await tester.longPress(find.text('Set a study goal'));
    await tester.pumpAndSettle();
    for (final name in [
      'Daily goal',
      'Pick up learning',
      "Today's practice",
      'Favorites',
      'Pomodoro',
      'PDF reading deadlines',
      'Week overview',
      'Activity heatmap',
    ]) {
      await tester.tap(find.byTooltip('Hide $name'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('All widgets are hidden'), findsOneWidget);
    expect(
      find.text('Bring some back to fill your dashboard.'),
      findsOneWidget,
    );
    // Tests run in American English.
    await tester.tap(find.text('Customize'));
    await tester.pumpAndSettle();
    expect(find.text('Arrange widgets'), findsOneWidget);
  });

  testWidgets('a widget dropped elsewhere stays where it was dropped at '
      "once, rather than snapping back until it is saved (the developer's "
      'review of 4 Nov 2026)', (tester) async {
    await showHome(tester, width: 900);
    await tester.longPress(find.text('Set a study goal'));
    await tester.pumpAndSettle();
    double top(String name) =>
        tester.getTopLeft(find.byTooltip('Hide $name')).dy;
    final handles = find.byIcon(LucideIcons.gripVertical);
    final first = tester.getTopLeft(handles.at(0)).dy;
    final second = tester.getTopLeft(handles.at(1)).dy;
    final names = [
      for (final name in [
        'Daily goal',
        'Pick up learning',
        "Today's practice",
        'Favorites',
        'Pomodoro',
        'PDF reading deadlines',
        'Week overview',
        'Activity heatmap',
      ])
        if (find.byTooltip('Hide $name').evaluate().isNotEmpty) name,
    ]..sort((a, b) => top(a).compareTo(top(b)));
    final moved = names.first;

    // The handle takes the drag at once, without a tap of its own first.
    final drag = await tester.startGesture(tester.getCenter(handles.at(0)));
    for (var step = 0; step < 6; step++) {
      await drag.moveBy(Offset(0, (second - first) * 1.5 / 6));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    // Dropped, well before the dashboard's changes settle (300 ms).
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(top(moved), greaterThan(top(names[1])), reason: 'moved down');

    await tester.pumpAndSettle();
    expect(top(moved), greaterThan(top(names[1])), reason: 'and stays');
  });

  group("on a phone, Edit Home's sheet arranges the dashboard (the "
      "developer's, 27 Nov 2026: dragging widgets taller than the screen "
      'was hard to aim)', () {
    const names = [
      'Daily goal',
      'Pick up learning',
      "Today's practice",
      'Favorites',
      'Pomodoro',
      'PDF reading deadlines',
      'Week overview',
      'Activity heatmap',
    ];

    Finder row(String name) => find.ancestor(
      of: find.descendant(
        of: find.byType(SheetScaffold),
        matching: find.text(name),
      ),
      matching: find.byType(ListTile),
    );

    testWidgets('a long press opens it, every widget a row by its name in '
        'the order shown; hiding one hides it on the dashboard at once', (
      tester,
    ) async {
      await showHome(tester, width: 400);
      await tester.longPress(find.text('Set a study goal'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Home'), findsOneWidget);
      expect(find.text('Arrange widgets'), findsNothing);
      final tops = [for (final name in names) tester.getTopLeft(row(name)).dy];
      expect(tops, [...tops]..sort());

      await tester.tap(
        find.descendant(
          of: row('Daily goal'),
          matching: find.byTooltip('Hide Daily goal'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Set a study goal'), findsNothing);
      expect(find.byType(SheetScaffold), findsNothing);
    });

    testWidgets('a row dragged by its grip moves its widget', (tester) async {
      await showHome(tester, width: 400);
      await tester.longPress(find.text('Set a study goal'));
      await tester.pumpAndSettle();
      final grip = find.descendant(
        of: row('Daily goal'),
        matching: find.byIcon(LucideIcons.gripVertical),
      );
      final step =
          tester.getTopLeft(row('Pick up learning')).dy -
          tester.getTopLeft(row('Daily goal')).dy;

      final drag = await tester.startGesture(tester.getCenter(grip));
      for (var i = 0; i < 6; i++) {
        await drag.moveBy(Offset(0, step * 1.6 / 6));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await drag.up();
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(row('Daily goal')).dy,
        greaterThan(tester.getTopLeft(row('Pick up learning')).dy),
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Set a study goal'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(row('Daily goal')).dy,
        greaterThan(tester.getTopLeft(row('Pick up learning')).dy),
        reason: 'saved',
      );
    });

    testWidgets('with every widget hidden, Customise opens it', (
      tester,
    ) async {
      await showHome(tester, width: 400);
      await tester.longPress(find.text('Set a study goal'));
      await tester.pumpAndSettle();
      for (final name in names) {
        await tester.tap(find.byTooltip('Hide $name'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Customize'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Home'), findsOneWidget);
      expect(find.byTooltip('Show Daily goal'), findsOneWidget);
    });
  });

  group("on wide screens, two columns (the developer's, 27 Nov 2026): the "
      'next steps at the start, the calendar and the Pomodoro timer at the '
      'end; one order for every width', () {
    testWidgets('the goal and the week stand side by side; narrower, one '
        'above the other', (tester) async {
      await showHome(tester);
      await tester.pumpAndSettle();
      final goal = tester.getRect(find.byType(GoalCard));
      final week = tester.getRect(find.byType(WeekOverview));
      expect(week.left, greaterThan(goal.right), reason: 'beside it');
      // The column's first, the Pomodoro timer, level with the goal.
      expect(
        tester.getRect(find.byType(PomodoroCard)).top,
        lessThan(goal.bottom),
      );

      tester.view.physicalSize = const Size(900, 1600);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(WeekOverview)).top,
        greaterThan(tester.getRect(find.byType(GoalCard)).bottom),
      );
    });

    testWidgets("a widget's handle dragged onto one in the other column puts "
        'it there, before it, kept for every width', (tester) async {
      await showHome(tester);
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Set a study goal'));
      await tester.pumpAndSettle();
      expect(find.text('Arrange widgets'), findsOneWidget);

      Finder handleOf(String name) => find.byKey(ValueKey('handle $name'));
      final drag = await tester.startGesture(
        tester.getCenter(handleOf('Week overview')),
      );
      final target = tester.getTopLeft(
        find.byKey(ValueKey('arranged ${HomeWidget.goal}')),
      );
      for (var step = 1; step <= 8; step++) {
        await drag.moveTo(
          Offset.lerp(
            tester.getCenter(handleOf('Week overview')),
            target + const Offset(80, 8),
            step / 8,
          )!,
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await drag.up();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      final goal = tester.getRect(find.byType(GoalCard));
      final week = tester.getRect(find.byType(WeekOverview));
      expect(week.bottom, lessThan(goal.top), reason: 'above the goal');
      expect((week.left - goal.left).abs(), lessThan(40), reason: 'its column');

      final kept = decodeSettingsPayload(settingsGateway.writes.last.$2).home;
      expect(kept.columnOf(HomeWidget.week), HomeColumn.start);
      expect(kept.order.first, HomeWidget.week);
    });
  });
}
