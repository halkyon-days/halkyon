import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

final vocabulary = Studyset(
  id: 'vocabulary',
  content: StudysetContent(
    title: 'Vocabulary',
    description: RichContent.empty(),
    secondaryTitle: 'Japanese',
    colorName: 'cobalt',
  ),
);

/// 52 cards, a quarter of them mature, none due.
const nothingDue = StudyProgress(cards: 52, due: 0, reviewsDue: 0, mature: 13);

void main() {
  late List<String> calls;

  setUp(() => calls = []);

  Future<void> show(
    WidgetTester tester, {
    Studyset? studyset,
    StudyProgress? progress = nothingDue,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: halkyonTheme(Brightness.light),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            // As tall as its content asks, as a row of the Library's is
            // (SliverCardRows).
            child: SizedBox(
              width: 360,
              child: IntrinsicHeight(
                child: StudysetCard(
                  studyset: studyset ?? vocabulary,
                  progress: progress,
                  published: false,
                  onShare: () => calls.add('share'),
                  onOpen: () => calls.add('open'),
                  onStudy: () => calls.add('study'),
                  onToggleStar: () => calls.add('star'),
                  onOption: (option) => calls.add(option.name),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Studyset changed({DateTime? archivedAt, DateTime? starredAt}) => Studyset(
    id: vocabulary.id,
    content: vocabulary.content,
    archivedAt: archivedAt,
    starredAt: starredAt,
  );

  testWidgets('shows the title with its kicker and what the studyset '
      'holds', (tester) async {
    await show(tester);

    expect(find.text('JAPANESE'), findsOneWidget);
    expect(find.text('Vocabulary'), findsOneWidget);
    expect(find.text('52 flashcards'), findsOneWidget);
  });

  group("names its subject under the title (ADR 0041, D8, the developer's "
      'decisions of 10 Nov 2026)', () {
    Studyset filed(String? subject, {String? front}) => Studyset(
      id: 'set',
      content: StudysetContent(
        title: 'Japanese',
        description: RichContent.empty(),
        subject: subject,
        frontLanguage: front,
      ),
    );

    testWidgets('with its icon', (tester) async {
      await show(tester, studyset: filed('software-engineering'));

      final name = find.text('Software engineering');
      expect(name, findsOneWidget);
      expect(
        tester.getTopLeft(name).dy,
        greaterThan(tester.getBottomLeft(find.text('Japanese')).dy - 1),
      );
      expect(find.byIcon(Subject.softwareEngineering.icon), findsOneWidget);
    });

    testWidgets('a language course with its language', (tester) async {
      await show(tester, studyset: filed('languages', front: 'ja'));

      expect(find.text('Languages · Japanese'), findsOneWidget);
    });

    testWidgets('it sits on the counts at the foot, 12 below the title '
        "(the developer's, 18 Nov 2026: neither 25 above it, 16 Nov, nor "
        'between it and the counts, 17 Nov)', (tester) async {
      for (final title in ['Japanese', 'Japanese for the long years ahead']) {
        await show(
          tester,
          studyset: Studyset(
            id: 'set',
            content: StudysetContent(
              title: title,
              description: RichContent.empty(),
              subject: 'languages',
              frontLanguage: 'ja',
            ),
          ),
        );

        final block = tester.getBottomLeft(find.byType(TitleWithKicker)).dy;
        final line = find.text('Languages · Japanese');
        final subject = tester.getTopLeft(line).dy;
        expect(
          subject - block,
          moreOrLessEquals(12, epsilon: 0.5),
          reason: title,
        );
        final counts = find.text('52 flashcards');
        expect(
          tester.getTopLeft(counts).dy - tester.getBottomLeft(line).dy,
          lessThanOrEqualTo(8),
          reason: title,
        );
        final divider = tester.getTopLeft(find.byType(Divider)).dy;
        expect(
          divider - tester.getBottomLeft(counts).dy,
          lessThan(16),
          reason: 'its padding alone',
        );
      }
    });

    testWidgets('none, nor one this app does not know: nothing', (
      tester,
    ) async {
      await show(tester, studyset: filed(null));
      expect(find.byIcon(Subject.other.icon), findsNothing);

      await show(tester, studyset: filed('paper-folding'));
      expect(find.byIcon(Subject.other.icon), findsNothing);
    });
  });

  testWidgets('says when a studyset holds nothing yet', (tester) async {
    await show(
      tester,
      progress: const StudyProgress(cards: 0, due: 0, reviewsDue: 0, mature: 0),
    );

    expect(find.text('No content yet'), findsOneWidget);
  });

  testWidgets('claims nothing while its progress is being worked out', (
    tester,
  ) async {
    await show(tester, progress: null);

    expect(find.textContaining('flashcard'), findsNothing);
    expect(find.text('No content yet'), findsNothing);
  });

  testWidgets('invites a review when reviews are due, with how many cards '
      'are due', (tester) async {
    await show(
      tester,
      progress: const StudyProgress(
        cards: 52,
        due: 12,
        reviewsDue: 3,
        mature: 13,
      ),
    );
    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.byTooltip('Review'));

    expect(calls, ['study']);
  });

  testWidgets('invites studying when only new cards are due', (tester) async {
    await show(
      tester,
      progress: const StudyProgress(
        cards: 52,
        due: 20,
        reviewsDue: 0,
        mature: 0,
      ),
    );

    await tester.tap(find.byTooltip('Study'));

    expect(calls, ['study']);
  });

  testWidgets('invites adding content when nothing is due, which opens '
      'it', (tester) async {
    await show(tester);
    expect(find.text('0'), findsNothing);

    await tester.tap(find.byTooltip('Add content'));

    expect(calls, ['open']);
  });

  testWidgets('counts at most 99+ due cards', (tester) async {
    await show(
      tester,
      progress: const StudyProgress(
        cards: 900,
        due: 875,
        reviewsDue: 875,
        mature: 0,
      ),
    );

    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('fills its ring with the share of mature cards', (tester) async {
    await show(tester);

    final ring = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(ring.value, 0.25);
  });

  testWidgets('an archived studyset rests: dimmed and paused, inviting '
      'nothing', (tester) async {
    await show(
      tester,
      studyset: changed(archivedAt: DateTime.utc(2026, 10)),
      progress: const StudyProgress(
        cards: 52,
        due: 12,
        reviewsDue: 3,
        mature: 13,
      ),
    );

    expect(find.byTooltip('Archived'), findsOneWidget);
    expect(find.byTooltip('Review'), findsNothing);
    expect(find.text('12'), findsNothing);
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(
              of: find.text('Vocabulary'),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      0.6,
    );
  });

  testWidgets('opens when tapped', (tester) async {
    await show(tester);

    await tester.tap(find.text('Vocabulary'));

    expect(calls, ['open']);
  });

  testWidgets('a favourite shows its filled heart, which takes it away (the '
      "developer's, 16 Nov 2026: a heart in place of a star)", (
    tester,
  ) async {
    await show(tester, studyset: changed(starredAt: DateTime.utc(2026, 10)));
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    await tester.tap(find.byTooltip('Remove from favorites'));

    expect(calls, ['star']);
  });

  testWidgets("shows the heart of a studyset that isn't a favourite only to "
      'a pointer hovering over it', (tester) async {
    await show(tester);
    expect(find.byTooltip('Add to favorites').hitTestable(), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(find.text('Vocabulary')));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add to favorites').hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  // The developer's list of 17 Dec 2026: a long press made it a favourite
  // unasked; it opens its options now, the card lifted over the dimmed
  // screen.
  testWidgets('a long press opens its options lifted over the screen, and '
      'makes it no favourite', (tester) async {
    await show(tester);

    await tester.longPress(find.text('Vocabulary'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.byKey(LiftedMenu.menuKey), findsOneWidget);
    expect(find.text('Vocabulary'), findsNWidgets(2));
    await tester.tap(find.text('Add to favorites').last);
    await tester.pumpAndSettle();

    expect(calls, ['favourite']);
    expect(find.byKey(LiftedMenu.menuKey), findsNothing);
  });

  testWidgets('a right click opens the same options', (tester) async {
    await show(tester);

    await tester.tap(find.text('Vocabulary'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    // Too tall for the window's room beside the card, the menu scrolls.
    await tester.scrollUntilVisible(
      find.text('Archive').last,
      50,
      scrollable: find.descendant(
        of: find.byKey(LiftedMenu.menuKey),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive').last);
    await tester.pumpAndSettle();

    expect(calls, ['archive']);
  });

  for (final (option, call) in [
    ('Edit', 'edit'),
    ('Import content', 'importContent'),
    ('Export content', 'exportContent'),
    ('Reset progress', 'reset'),
    ('Archive', 'archive'),
    ('Delete', 'delete'),
  ]) {
    testWidgets('its options include "$option"', (tester) async {
      await show(tester);

      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      expect(find.text('Unarchive'), findsNothing);
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();

      expect(calls, [call]);
    });
  }

  testWidgets('its options offer to add it to the favourites, between its '
      "study options and importing content (the developer's, 17 Nov 2026), "
      'and a favourite to remove it', (tester) async {
    await show(tester);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Study options'), lessThan(top('Add to favorites')));
    expect(top('Add to favorites'), lessThan(top('Import content')));
    expect(find.text('Remove from favorites'), findsNothing);
    await tester.tap(find.text('Add to favorites'));
    await tester.pumpAndSettle();
    expect(calls, ['favourite']);

    await show(tester, studyset: changed(starredAt: DateTime.utc(2026, 10)));
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Add to favorites'), findsNothing);
    await tester.tap(find.text('Remove from favorites'));
    await tester.pumpAndSettle();
    expect(calls, ['favourite', 'unfavourite']);
  });

  testWidgets('an archived studyset offers to unarchive it', (tester) async {
    await show(tester, studyset: changed(archivedAt: DateTime.utc(2026, 10)));

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Archive'), findsNothing);
    await tester.tap(find.text('Unarchive'));
    await tester.pumpAndSettle();

    expect(calls, ['unarchive']);
  });

  group('practice left today (ADR 0082, D6)', () {
    testWidgets('waits while cards are due: the badge counts those, and a '
        'tap studies them', (tester) async {
      await show(
        tester,
        progress: const StudyProgress(
          cards: 5,
          due: 3,
          reviewsDue: 3,
          mature: 0,
          practice: 2,
        ),
      );

      expect(find.byTooltip('Review'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.byTooltip('Practice'), findsNothing);
    });

    testWidgets('is invited once no card is, the badge counting the '
        'scenarios', (tester) async {
      await show(
        tester,
        progress: const StudyProgress(
          cards: 5,
          due: 0,
          reviewsDue: 0,
          mature: 0,
          practice: 2,
        ),
      );

      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.byTooltip('Practice'));
      expect(calls, ['study']);
    });
  });
}
