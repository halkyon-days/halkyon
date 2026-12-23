import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_explore_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// A published studyset as Explore lists it.
ExploreStudyset published(
  String title, {
  String publicId = 'japanese',
  String handle = 'alice',
  String displayName = 'Alice',
  String? frontLanguage,
  int cards = 812,
  int paths = 0,
  int? learners,
  String? basedOn,
  String? yours,
  String license = 'CC-BY-SA-4.0',
}) => ExploreStudyset(
  publicId: publicId,
  location: 'halkyon.eu/@$handle/$publicId',
  handle: handle,
  displayName: displayName,
  version: 3,
  releasedAt: DateTime.utc(2026, 10, 9),
  notes: 'N4 kanji',
  title: title,
  description: RichContent.plain('Kana, kanji and grammar from N5 on.'),
  frontLanguage: frontLanguage,
  license: license,
  licenseHolder: 'Alice',
  cards: cards,
  paths: paths,
  learners: learners,
  basedOn: basedOn,
  yours: yours,
);

/// The JSON a synced [payload] holds.
Map<String, Object?> json(ByteData payload) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
        as Map<String, Object?>;

/// Release 3 of the published studyset [publicId]: a studyset titled
/// [title] with one card.
PublishedRelease release(
  String publicId,
  String title, {
  int version = 3,
}) => PublishedRelease(
  publicId: publicId,
  version: version,
  items: {
    'studyset.json': {
      'id': 'root',
      'payload': json(encodeStudysetPayload(StudysetContent.titled(title))),
    },
    'cards/cat.json': {
      'id': 'cat',
      'position': 'a0',
      'tags': const <String>[],
      'payload': json(
        encodeCardPayload(
          CardContent(
            front: RichContent.plain('猫'),
            back: RichContent.plain('cat'),
          ),
        ),
      ),
    },
  },
);

void main() {
  late FakeStudysetGateway studysets;

  setUp(() => studysets = FakeStudysetGateway());

  Future<void> showExplore(
    WidgetTester tester,
    FakeExploreGateway explore, {
    FakePublicProfileGateway? profiles,
    FakeCardGateway? cards,
  }) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        authGateway: FakeAuthGateway(
          status: const SignedIn(
            authUserId: 'person-2',
            isIdentified: true,
          ),
        ),
        studysetGateway: studysets,
        exploreGateway: explore,
        profileGateway: profiles,
        cardGateway: cards,
      ),
      location: RoutePaths.explore,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists what is published, newest first, with its author, '
      'latest release, what it holds and its licence', (tester) async {
    await showExplore(
      tester,
      FakeExploreGateway(published: [published('Japanese')]),
    );

    expect(find.text('Japanese'), findsOneWidget);
    // Its author, release and licence quieter, below what it holds.
    expect(find.text('Kana, kanji and grammar from N5 on.'), findsOneWidget);
    expect(find.text('812 flashcards'), findsOneWidget);
    expect(find.text('@alice · v3 · CC BY-SA 4.0'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
  });

  testWidgets('says how many learn it here, from 5 on, and what a copy is '
      'based on', (tester) async {
    await showExplore(
      tester,
      FakeExploreGateway(
        published: [
          published(
            'Japanese',
            learners: 10,
            basedOn: 'halkyon.eu/@tae/japanese',
          ),
          published('Latin', publicId: 'latin'),
        ],
      ),
    );

    expect(find.text('10+ learn this here'), findsOneWidget);
    expect(find.text('based on halkyon.eu/@tae/japanese'), findsOneWidget);
  });

  testWidgets('searches once typing pauses', (tester) async {
    final explore = FakeExploreGateway(
      published: [
        published('Japanese'),
        published('Latin', publicId: 'latin', handle: 'bob'),
      ],
    );
    await showExplore(tester, explore);

    // The search grows out of the app bar's button (the developer's list of
    // 17 Dec 2026).
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(ListSearchBar), 'lat');
    await tester.pump(const Duration(milliseconds: 100));
    expect(explore.asked, hasLength(1));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(explore.asked.last.filter.text, 'lat');
    expect(find.text('Latin'), findsOneWidget);
    expect(find.text('Japanese'), findsNothing);
  });

  testWidgets('the languages stand side by side, but for a narrow window', (
    tester,
  ) async {
    Future<(Rect, Rect)> fields() async {
      await tester.tap(find.text('Languages'));
      await tester.pumpAndSettle();
      final any = find.text('Any');
      return (tester.getRect(any.first), tester.getRect(any.last));
    }

    await showExplore(tester, FakeExploreGateway());
    final (front, back) = await fields();
    expect(front.top, back.top);
    expect(front.right, lessThan(back.left));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(400, 900);
    await tester.pumpAndSettle();
    final (above, below) = await fields();
    expect(above.left, below.left);
    expect(above.bottom, lessThan(below.top));
  });

  testWidgets('filters by language and by kind of content', (tester) async {
    final explore = FakeExploreGateway(
      published: [
        published('Japanese', frontLanguage: 'ja'),
        published('Latin', publicId: 'latin', paths: 2),
      ],
    );
    await showExplore(tester, explore);

    await tester.tap(find.text('Languages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japanese').last);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(explore.asked.last.filter.frontLanguage, 'ja');
    expect(find.text('Japanese → Any'), findsOneWidget);
    expect(find.text('Latin'), findsNothing);

    await tester.tap(find.text('Content'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learning paths'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(explore.asked.last.filter.kinds, {ContentKind.paths});
    expect(find.text('Nothing published here matches.'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Latin'), findsOneWidget);
    expect(explore.asked.last.filter, const ExploreFilter());
  });

  testWidgets('the licence narrows to what it lets a learner do: adapt '
      'it, use it commercially (decided 2026-11-01)', (tester) async {
    final explore = FakeExploreGateway(
      published: [
        published('Open'),
        published('As it is', publicId: 'as-it-is', license: 'CC-BY-ND-4.0'),
        published('Not for sale', publicId: 'nc', license: 'CC-BY-NC-4.0'),
      ],
    );
    await showExplore(tester, explore);

    await tester.tap(find.text('License'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adapt it'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(explore.asked.last.filter.uses, {LicenseUse.adapt});
    expect(find.text('As it is'), findsNothing);
    expect(find.text('Not for sale'), findsOneWidget);
    expect(find.text('License: 1'), findsOneWidget);

    await tester.tap(find.text('License: 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use it commercially'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(explore.asked.last.filter.uses, {
      LicenseUse.adapt,
      LicenseUse.commercial,
    });
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Not for sale'), findsNothing);
  });

  testWidgets('the licence sheet also offers each licence in use, which '
      "narrows to it alone (the developer's decision of 17 Nov 2026)", (
    tester,
  ) async {
    final explore = FakeExploreGateway(
      published: [
        published('Open', publicId: 'open', license: 'CC-BY-4.0'),
        published('Same terms', publicId: 'same', license: 'CC-BY-NC-SA-4.0'),
        published('Also same', publicId: 'also', license: 'CC-BY-NC-SA-4.0'),
      ],
    );
    await showExplore(tester, explore);

    await tester.tap(find.text('License'));
    await tester.pumpAndSettle();
    expect(find.text('Any license'), findsOneWidget);
    expect(find.text('CC BY 4.0'), findsOneWidget);
    expect(find.text('CC BY-NC-SA 4.0'), findsOneWidget, reason: 'once');
    expect(
      tester.getTopLeft(find.text('Use it commercially')).dy,
      lessThan(tester.getTopLeft(find.text('Any license')).dy),
      reason: 'below what it must allow',
    );
    await tester.tap(find.text('CC BY-NC-SA 4.0'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(explore.asked.last.filter.license, 'CC-BY-NC-SA-4.0');
    expect(find.text('Open'), findsNothing);
    expect(find.text('Same terms'), findsOneWidget);
    expect(find.text('Also same'), findsOneWidget);
    expect(find.text('License: 1'), findsOneWidget);

    await tester.tap(find.text('License: 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Any license'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(explore.asked.last.filter.license, isNull);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('an instance that cannot say which licences are in use '
      'leaves the choice out, and Explore works as before', (tester) async {
    final explore = FakeExploreGateway(
      published: [published('Open', license: 'CC-BY-4.0')],
    )..failLicenses = const InstanceFailed();
    await showExplore(tester, explore);
    expect(find.text('Open'), findsOneWidget);

    await tester.tap(find.text('License'));
    await tester.pumpAndSettle();
    expect(find.text('Adapt it'), findsOneWidget);
    expect(find.text('Any license'), findsNothing);
  });

  testWidgets('shows the next page only when asked', (tester) async {
    await showExplore(
      tester,
      FakeExploreGateway(
        published: [
          published('One', publicId: 'one'),
          published('Two', publicId: 'two'),
          published('Three', publicId: 'three'),
        ],
      ),
    );
    expect(find.text('Three'), findsNothing);

    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();

    expect(find.text('Three'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
  });

  group('on a phone', () {
    Future<void> showOnPhone(
      WidgetTester tester,
      FakeExploreGateway explore,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: studysets,
          exploreGateway: explore,
        ),
        location: RoutePaths.explore,
      );
      await tester.pumpAndSettle();
    }

    /// Whether the search is open with the keys in it; closed, it has no
    /// field.
    bool searchFocused(WidgetTester tester) {
      final field = find.descendant(
        of: find.byType(ListSearchBar),
        matching: find.byType(EditableText),
      );
      return field.evaluate().isNotEmpty &&
          tester.widget<EditableText>(field).focusNode.hasFocus;
    }

    testWidgets('Explore chosen again opens its search, the keys in it (the '
        "developer's, 2 Dec 2026)", (tester) async {
      await showOnPhone(
        tester,
        FakeExploreGateway(published: [published('Japanese')]),
      );
      expect(searchFocused(tester), isFalse);

      await tester.tap(tab('Explore'));
      await tester.pumpAndSettle();

      expect(searchFocused(tester), isTrue);
    });

    testWidgets('scrolling back up from further than a screen, a button leads '
        "back to the top, as the Jellyfin screens have one (the developer's, 2 Dec "
        '2026)', (tester) async {
      await showOnPhone(
        tester,
        FakeExploreGateway(
          published: [
            for (var i = 0; i < 12; i++) published('Set $i', publicId: 's$i'),
          ],
        ),
      );
      for (var page = 0; page < 5; page++) {
        await tester.scrollUntilVisible(
          find.text('Show more'),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.text('Show more'));
        await tester.pumpAndSettle();
      }
      await tester.drag(
        find.byType(CustomScrollView),
        const Offset(0, 3000),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back to top').hitTestable(), findsNothing);

      await tester.drag(
        find.byType(CustomScrollView),
        const Offset(0, -2400),
      );
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('Back to top').hitTestable(),
        findsNothing,
        reason: 'not while reading onwards',
      );
      // Scrolling back up, as one would to go back there.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back to top').hitTestable(), findsOneWidget);

      await tester.tap(find.byTooltip('Back to top').hitTestable());
      await tester.pumpAndSettle();

      expect(find.text('Set 0'), findsOneWidget);
      expect(find.byTooltip('Back to top').hitTestable(), findsNothing);
    });
  });

  testWidgets('says when nothing is published yet', (tester) async {
    await showExplore(tester, FakeExploreGateway());

    expect(
      find.text('Studysets that others share will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('a licence holder of the instance is named by their handle, '
      "without the @, opening their profile; one from elsewhere isn't", (
    tester,
  ) async {
    final japanese = published('Japanese');
    await showExplore(
      tester,
      FakeExploreGateway(
        published: [
          ExploreStudyset(
            publicId: japanese.publicId,
            location: japanese.location,
            handle: 'alice',
            version: 3,
            releasedAt: japanese.releasedAt,
            title: 'Japanese',
            description: japanese.description,
            license: 'CC-BY-SA-4.0',
            licenseHolder: '@alice',
          ),
        ],
      ),
      profiles: FakePublicProfileGateway(
        others: {
          'alice': const PublicProfile(
            handle: 'alice',
            address: 'alice@halkyon.eu',
            displayName: 'Alice',
            bio: 'Learning Japanese.',
            links: ['https://alice.example', 'https://blog.example'],
            verifiedLinks: ['https://alice.example'],
          ),
        },
      ),
    );
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();

    expect(find.textContaining('@alice', findRichText: true), findsWidgets);
    expect(find.text('alice'), findsOneWidget);
    await tester.tap(find.text('alice'));
    await tester.pumpAndSettle();

    expect(find.text('Learning Japanese.'), findsOneWidget);
    expect(find.text('@alice@halkyon.eu'), findsOneWidget);
    // The link whose page links back to her profile is marked; the other
    // isn't.
    expect(find.byTooltip('Links back to this profile'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'alice.example'),
        matching: find.byTooltip('Links back to this profile'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a summary shows all of it, and adds it to the library as '
      'a copy, opened from there', (tester) async {
    await showExplore(
      tester,
      FakeExploreGateway(
        published: [published('Japanese')],
        releases: [release('japanese', 'Japanese')],
      ),
    );

    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    expect(find.text('Latest release: v3 · Oct 9, 2026'), findsOneWidget);
    expect(find.text('N4 kanji'), findsOneWidget);
    expect(
      find.text('Kana, kanji and grammar from N5 on.', findRichText: true),
      findsWidgets,
    );
    await tester.tap(find.text('Add to library').last);
    await tester.pumpAndSettle();

    final copies = await StudysetRepository(studysets).all();
    expect(copies.single.content.title, 'Japanese');
    expect(copies.single.content.publishedAt, 'halkyon.eu/@alice/japanese');
    expect(find.text('Added to your library.'), findsOneWidget);
    expect(find.text('In library'), findsOneWidget);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Japanese'), findsWidgets);
    expect(find.byType(StudysetScreen), findsOneWidget);
  });

  testWidgets("a summary's Version picks the release to add, the latest "
      "first, each with its author's tags (the developer's, 27 Nov 2026)", (
    tester,
  ) async {
    await showExplore(
      tester,
      FakeExploreGateway(
        published: [published('Japanese')],
        releases: [
          release('japanese', 'Japanese'),
          release('japanese', 'Japanese, as it began', version: 1),
        ],
        listed: {
          'japanese': [
            ExploreRelease(
              version: 3,
              releasedAt: DateTime.utc(2026, 10, 9),
              notes: 'N4 kanji',
            ),
            ExploreRelease(
              version: 2,
              releasedAt: DateTime.utc(2026, 10, 5),
            ),
            ExploreRelease(
              version: 1,
              releasedAt: DateTime.utc(2026, 10, 2),
              notes: 'The kana',
              tags: const ['Serverpod 3 – Industrial'],
            ),
          ],
        },
      ),
    );

    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    expect(find.text('N4 kanji'), findsOneWidget);
    await tester.tap(find.byType(DropdownMenu<int>));
    await tester.pumpAndSettle();
    expect(find.text('v3 (latest) · Oct 9, 2026'), findsWidgets);
    await tester.tap(
      find.text('v1 · Serverpod 3 – Industrial · Oct 2, 2026').last,
    );
    await tester.pumpAndSettle();
    expect(find.text('The kana'), findsOneWidget);
    await tester.tap(find.text('Add to library').last);
    await tester.pumpAndSettle();

    final copies = await StudysetRepository(studysets).all();
    expect(copies.single.content.title, 'Japanese, as it began');
  });

  testWidgets('a studyset the person has a copy of is in their library '
      'already', (tester) async {
    studysets.receiveRemoteChange(
      'mine',
      encodeStudysetPayload(
        StudysetContent(
          title: 'Japanese',
          description: RichContent.empty(),
          published: const PublishedRef(
            publication: 'japanese',
            item: 'root',
            version: 2,
          ),
          publishedAt: 'halkyon.eu/@alice/japanese',
        ),
      ),
    );
    await showExplore(
      tester,
      FakeExploreGateway(published: [published('Japanese')]),
    );

    expect(find.text('In library'), findsOneWidget);
    expect(find.text('Add'), findsNothing);
  });

  group("the person's own studyset", () {
    setUp(
      () => studysets.receiveRemoteChange(
        'mine',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      ),
    );

    testWidgets('shows as theirs and opens, adding no copy; the summary adds '
        'a copy anyway when asked', (tester) async {
      await showExplore(
        tester,
        FakeExploreGateway(
          published: [published('Japanese', yours: 'mine')],
          releases: [release('japanese', 'Japanese')],
        ),
      );
      expect(find.text('Add'), findsNothing);

      await tester.tap(find.text('Yours'));
      await tester.pumpAndSettle();
      expect(find.byType(StudysetScreen), findsOneWidget);
      expect(await StudysetRepository(studysets).all(), hasLength(1));

      await openTab(tester, 'Explore');
      await tester.tap(find.text('Japanese').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a copy anyway'));
      await tester.pumpAndSettle();
      final all = await StudysetRepository(studysets).all();
      expect(all, hasLength(2));
      expect(
        all.where((studyset) => studyset.content.publishedAt != null),
        hasLength(1),
      );
    });

    testWidgets('deleted from the library, it can be added again', (
      tester,
    ) async {
      studysets.receiveRemoteChange(
        'mine',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
        deletedAt: DateTime.utc(2026, 10, 15),
      );
      await showExplore(
        tester,
        FakeExploreGateway(
          published: [published('Japanese', yours: 'mine')],
          releases: [release('japanese', 'Japanese')],
        ),
      );

      expect(find.text('Yours'), findsNothing);
      expect(find.text('Add'), findsOneWidget);
    });
  });

  testWidgets('a release in a schema this app does not know is not added, '
      'and says why', (tester) async {
    final newer = release('japanese', 'Japanese');
    await showExplore(
      tester,
      FakeExploreGateway(
        published: [published('Japanese')],
        releases: [
          PublishedRelease(
            publicId: 'japanese',
            version: 3,
            items: {
              ...newer.items,
              'cards/future.json': {
                'id': 'future',
                'payload': {'schemaVersion': cardSchemaVersion + 1},
              },
            },
          ),
        ],
      ),
    );

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(
      find.text('This studyset needs a newer version of the app.'),
      findsOneWidget,
    );
    expect(await StudysetRepository(studysets).all(), isEmpty);
  });

  group('says what kept a studyset from being added', () {
    Future<void> add(
      WidgetTester tester, {
      Exception? failRelease,
      FakeCardGateway? cards,
    }) async {
      await showExplore(
        tester,
        FakeExploreGateway(
          published: [published('Japanese')],
          releases: [release('japanese', 'Japanese')],
        )..failRelease = failRelease,
        cards: cards,
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
    }

    testWidgets('no connection, or no answer in time', (tester) async {
      await add(tester, failRelease: const InstanceUnreachable());
      expect(
        find.text("Couldn't reach your instance. Try again."),
        findsOneWidget,
      );
    });

    testWidgets("the instance's own error", (tester) async {
      await add(tester, failRelease: const InstanceFailed());
      expect(
        find.text(
          "Your instance couldn't give out this studyset. Try again later.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('this device, writing it', (tester) async {
      await add(
        tester,
        cards: FakeCardGateway()..failWrites = Exception('full'),
      );
      expect(
        find.text("Couldn't add it to your library on this device."),
        findsOneWidget,
      );
      expect(find.textContaining('reach'), findsNothing);
    });
  });

  testWidgets('without the instance, it says so and tries again', (
    tester,
  ) async {
    final explore = FakeExploreGateway(published: [published('Japanese')])
      ..fail = Exception('offline');
    await showExplore(tester, explore);

    expect(find.text("Explore can't be reached right now."), findsOneWidget);
    explore.fail = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Japanese'), findsOneWidget);
  });
}
