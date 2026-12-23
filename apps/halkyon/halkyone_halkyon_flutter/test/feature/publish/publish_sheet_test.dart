import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_publish_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

const _profile = PublicProfile(
  handle: 'ada',
  address: 'ada@halkyon.eu',
);

void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cards;
  late FakePublishGateway publishing;
  late FakeNoteGateway notes;
  late FakePdfSourceGateway pdfs;

  setUp(() {
    studysets = FakeStudysetGateway();
    cards = FakeCardGateway();
    publishing = FakePublishGateway();
    notes = FakeNoteGateway();
    pdfs = FakePdfSourceGateway();
  });

  /// A studyset on this device before the app starts.
  void stored(
    String id,
    String title, {
    String? license,
    String? parent,
    String description = '',
  }) => studysets.receiveRemoteChange(
    id,
    encodeStudysetPayload(
      StudysetContent(
        title: title,
        description: description.isEmpty
            ? RichContent.empty()
            : RichContent.plain(description),
        license: license,
      ),
    ),
    parentId: parent,
  );

  /// Opens the screen of the studyset [id] as a person whose profile is
  /// [profile], in a window [width] wide.
  Future<void> showStudyset(
    WidgetTester tester,
    String id, {
    PublicProfile? profile = _profile,
    double width = 1200,
  }) async {
    tester.view.physicalSize = Size(width, 1000);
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
        cardGateway: cards,
        noteGateway: notes,
        pdfGateway: pdfs,
        profileGateway: FakePublicProfileGateway(profile: profile),
        publishGateway: publishing,
      ),
      location: RoutePaths.studyset(id),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Opens the Publish sheet from Share's Community row (Halkyon's ADR
  /// 0044, D29): at once once published, else through what its privacy
  /// means, which leads there while it isn't private (ADR 0019).
  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await openCommunity(tester);
    if (find.text('Publish…').evaluate().isNotEmpty) {
      await tester.tap(find.text('Publish…'));
      await tester.pumpAndSettle();
    }
  }

  /// Leads from the sheet's form to the step confirming the material.
  Future<void> toMaterial(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  /// Publishes through the step confirming the material, by its button
  /// [publish], with nothing more ticked.
  Future<void> publishThrough(WidgetTester tester, String publish) async {
    await toMaterial(tester);
    await tester.tap(find.text(publish));
  }

  testWidgets('a studyset not published is published under a name made '
      "from its title, at its author's handle", (tester) async {
    stored('japanese', 'Japanese', license: 'CC-BY-SA-4.0');
    await showStudyset(tester, 'japanese');
    // Readable by the instance and not published: an open lock.
    expect(find.byIcon(LucideIcons.lockOpen), findsOneWidget);

    await openSheet(tester);
    expect(
      find.text('Not published · only you see it in Halkyon'),
      findsOneWidget,
    );
    expect(
      find.text('Found at halkyon.eu/@ada/japanese'),
      findsOneWidget,
    );
    expect(find.text('Allows publishing.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'What changed'),
      'The first lessons.',
    );
    await publishThrough(tester, 'Publish v1');
    await tester.pumpAndSettle();

    final published = publishing.publishes.single;
    expect(
      (published.studysetId, published.slug, published.notes),
      ('japanese', 'japanese', 'The first lessons.'),
    );
    expect(published.leftOut, isEmpty);
    expect(find.text('Published v1.'), findsOneWidget);
    expect(find.textContaining('Published · v1'), findsOneWidget);
    expect(find.text('halkyon.eu/@ada/japanese'), findsOneWidget);
    expect(
      find.text('Fixed since you first published: others refer to it.'),
      findsOneWidget,
    );
    await toMaterial(tester);
    expect(find.text('Publish v2'), findsOneWidget);
  });

  testWidgets("Explore's description starts as the studyset's own and goes "
      'with the release; the next publish starts from it', (tester) async {
    stored(
      'japanese',
      'Japanese',
      license: 'CC-BY-SA-4.0',
      description: 'From N5 on.',
    );
    await showStudyset(tester, 'japanese');
    await openSheet(tester);

    expect(find.text('Description on Explore'), findsOneWidget);
    expect(find.text('From N5 on.'), findsWidgets);
    await publishThrough(tester, 'Publish v1');
    await tester.pumpAndSettle();

    expect(publishing.descriptions.single?.plainText, 'From N5 on.');
    await toMaterial(tester);
    expect(find.text('Publish v2'), findsOneWidget);
  });

  testWidgets('a published studyset shows a globe, its releases and where '
      'it is', (tester) async {
    stored('japanese', 'Japanese', license: 'CC-BY-NC-ND-4.0');
    publishing = FakePublishGateway(
      publications: {
        'japanese': Publication(
          publicId: 'p',
          slug: 'nihongo',
          location: 'halkyon.eu/@ada/nihongo',
          releases: [
            Release(
              version: 2,
              releasedAt: DateTime.utc(2026, 10, 9),
              license: 'CC-BY-NC-ND-4.0',
              notes: 'N4 kanji',
            ),
            Release(
              version: 1,
              releasedAt: DateTime.utc(2026, 10, 2),
              license: 'CC-BY-NC-ND-4.0',
            ),
          ],
        ),
      },
    );
    await showStudyset(tester, 'japanese');
    expect(find.byIcon(LucideIcons.globe), findsOneWidget);

    await openSheet(tester);

    expect(find.text('Releases'), findsOneWidget);
    expect(find.text('N4 kanji'), findsOneWidget);
    expect(
      find.text(
        'Allows publishing as it is: learners keep their changes to '
        'themselves.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.widgetWithText(TextField, 'Name')).readOnly,
      isTrue,
    );
    await toMaterial(tester);
    expect(find.text('Publish v3'), findsOneWidget);
  });

  group("a release's tags (the developer's, 27 Nov 2026)", () {
    testWidgets('are given while publishing, separated by commas, and shown '
        'beside it', (tester) async {
      stored('japanese', 'Japanese', license: 'CC-BY-SA-4.0');
      await showStudyset(tester, 'japanese');
      await openSheet(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Tags'),
        'Stable, Serverpod 3 – Industrial, stable,',
      );
      await publishThrough(tester, 'Publish v1');
      await tester.pumpAndSettle();

      expect(publishing.publishes.single.tags, [
        'Stable',
        'Serverpod 3 – Industrial',
      ]);
      expect(find.text('Stable · Serverpod 3 – Industrial'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Tags'))
            .controller!
            .text,
        isEmpty,
      );
    });

    testWidgets("are changed later from the release's Tags button; one "
        'given there leaves the release it was on', (tester) async {
      stored('japanese', 'Japanese', license: 'CC-BY-SA-4.0');
      publishing = FakePublishGateway(
        publications: {
          'japanese': Publication(
            publicId: 'p',
            slug: 'japanese',
            location: 'halkyon.eu/@ada/japanese',
            releases: [
              Release(
                version: 2,
                releasedAt: DateTime.utc(2026, 10, 9),
                license: 'CC-BY-SA-4.0',
              ),
              Release(
                version: 1,
                releasedAt: DateTime.utc(2026, 10, 2),
                license: 'CC-BY-SA-4.0',
                tags: const ['Stable', 'Old'],
              ),
            ],
          ),
        },
      );
      await showStudyset(tester, 'japanese');
      await openSheet(tester);
      expect(find.text('Stable · Old'), findsOneWidget);

      await tester.ensureVisible(find.byTooltip('Tags of v2'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tags of v2'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'x' * 61);
      await tester.pump();
      expect(find.text('At most 5 tags, each up to 60 characters'), findsOne);
      await tester.enterText(field, 'Stable');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Save'),
        ),
      );
      await tester.pumpAndSettle();

      final (studyset, version, tags) = publishing.tagged.single;
      expect((studyset, version), ('japanese', 2));
      expect(tags, ['Stable']);
      expect(find.text('Stable'), findsOneWidget);
      expect(find.text('Old'), findsOneWidget);
    });
  });

  testWidgets('a published studyset is taken off Explore, after asking', (
    tester,
  ) async {
    stored('japanese', 'Japanese', license: 'CC-BY-4.0');
    publishing = FakePublishGateway(
      publications: {
        'japanese': Publication(
          publicId: 'p',
          slug: 'japanese',
          location: 'halkyon.eu/@ada/japanese',
          releases: [
            Release(
              version: 1,
              releasedAt: DateTime.utc(2026, 10, 9),
              license: 'CC-BY-4.0',
            ),
          ],
        ),
      },
    );
    await showStudyset(tester, 'japanese');

    await openSheet(tester);
    await tester.ensureVisible(find.text('Take off Explore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take off Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Take it off Explore?'), findsOneWidget);
    await tester.tap(find.text('Take off Explore').last);
    await tester.pumpAndSettle();

    expect(find.text('Taken off Explore.'), findsOneWidget);
    expect(find.text('Withdrawn · copies get no updates'), findsOneWidget);
    expect(find.text('Take off Explore'), findsNothing);
    await toMaterial(tester);
    expect(find.text('Publish v2'), findsOneWidget);
  });

  testWidgets('without a public profile it asks for one first, and leads '
      'there', (tester) async {
    stored('japanese', 'Japanese', license: 'CC0-1.0');
    await showStudyset(tester, 'japanese', profile: null);

    await openSheet(tester);
    expect(
      find.text('A release names you by your public profile. Make one first.'),
      findsOneWidget,
    );
    expect(find.textContaining('Publish v'), findsNothing);
    expect(find.text('Continue'), findsNothing);
    await tester.tap(find.text('Make a public profile'));
    await tester.pumpAndSettle();

    expect(find.text('Public profile'), findsOneWidget);
  });

  testWidgets("a licence that doesn't allow passing it on is said, and the "
      'studysets inside the instance refuses are named', (tester) async {
    stored('japanese', 'Japanese', license: 'CC-BY-4.0');
    stored('kanji', 'Kanji', parent: 'japanese');
    publishing.refusals.add(
      PublishRefused(PublishProblem.licenseNotOpen, items: ['kanji']),
    );
    await showStudyset(tester, 'japanese');

    await openSheet(tester);
    await publishThrough(tester, 'Publish v1');
    await tester.pumpAndSettle();

    expect(
      // Tests speak American English.
      find.text("These studysets' licenses don't allow passing them on: Kanji"),
      findsOneWidget,
    );
  });

  testWidgets('a copy keeps the licence its original asks for', (
    tester,
  ) async {
    stored('japanese', 'Japanese', license: 'CC-BY-4.0');
    publishing.refusals.add(
      PublishRefused(PublishProblem.licenseMustStay, license: 'CC-BY-SA-4.0'),
    );
    await showStudyset(tester, 'japanese');

    await openSheet(tester);
    await publishThrough(tester, 'Publish v1');
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Its original asks adaptations to stay under CC-BY-SA-4.0: choose '
        'it under Edit, for every studyset in it.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a studyset without a licence says so', (tester) async {
    stored('japanese', 'Japanese');
    await showStudyset(tester, 'japanese');

    await openSheet(tester);

    expect(find.text('None'), findsOneWidget);
    expect(
      find.text("Doesn't allow passing it on. Choose another under Edit."),
      findsOneWidget,
    );
  });

  testWidgets('a card changed differently on two devices is named, and '
      'opens', (tester) async {
    stored('japanese', 'Japanese', license: 'CC-BY-4.0');
    final repository = CardRepository(cards);
    final id = await repository.create(
      'japanese',
      CardContent(
        front: RichContent.plain('猫'),
        back: RichContent.plain('cat'),
      ),
    );
    final created = (await repository.cardsOf('japanese')).single;
    await repository.save(
      created,
      CardContent(
        front: RichContent.plain('猫'),
        back: RichContent.plain('a cat'),
      ),
    );
    cards.receiveRemoteRevision(
      id: 'rev-elsewhere',
      cardId: id,
      parents: created.heads,
      payload: encodeCardPayload(
        CardContent(
          front: RichContent.plain('猫'),
          back: RichContent.plain('the cat'),
        ),
      ),
    );
    publishing.refusals.add(
      PublishRefused(PublishProblem.conflicts, items: [id]),
    );
    await showStudyset(tester, 'japanese');

    await openSheet(tester);
    await publishThrough(tester, 'Publish v1');
    await tester.pumpAndSettle();
    expect(
      find.text(
        'These were changed differently on two devices. Settle them first:',
      ),
      findsOneWidget,
    );
    final unsettled = find.descendant(
      of: find.byType(SheetScaffold),
      matching: find.text('猫'),
    );
    await tester.ensureVisible(unsettled);
    await tester.pumpAndSettle();
    await tester.tap(unsettled);
    await tester.pumpAndSettle();

    expect(find.byType(SheetScaffold), findsNothing);
    expect(publishing.publishes, hasLength(1));
  });

  testWidgets('on a phone it is an icon that says the studyset is not '
      'private, leading to publishing it', (tester) async {
    stored('japanese', 'Japanese', license: 'CC-BY-4.0');
    await showStudyset(tester, 'japanese', width: 400);

    expect(find.byTooltip('Share: not private'), findsOneWidget);
    await tester.tap(find.byTooltip('Share: not private'));
    await tester.pumpAndSettle();
    await openCommunity(tester);
    await tester.tap(find.text('Publish…'));
    await tester.pumpAndSettle();
    expect(
      find.text('Not published · only you see it in Halkyon'),
      findsOneWidget,
    );
  });

  testWidgets('without the instance, it says so and tries again', (
    tester,
  ) async {
    stored('japanese', 'Japanese', license: 'CC-BY-4.0');
    publishing.fail = Exception('offline');
    await showStudyset(tester, 'japanese');

    await openSheet(tester);
    expect(find.text("Publishing can't be reached right now."), findsOneWidget);
    publishing.fail = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    await toMaterial(tester);
    expect(find.text('Publish v1'), findsOneWidget);
  });

  testWidgets('the notes and files that go are confirmed first: none ticked '
      'at first, each kind ticked whole, or everything but one, or nothing '
      'but one (ADR 0044, D8 and D9)', (tester) async {
    stored('japanese', 'Japanese', license: 'CC-BY-SA-4.0');
    stored('kanji', 'Kanji', parent: 'japanese');
    Future<String> note(String studyset, String title) async =>
        (await notes.insertNote(
          studysetId: studyset,
          position: 'a0',
          payload: encodeNotePayload(
            NoteContent(title: title, body: RichContent.empty()),
          ),
        )).noteId;
    final particles = await note('japanese', 'Particles');
    final radicals = await note('kanji', 'Radicals');
    pdfs.receiveRemote(
      id: 'book',
      studysetId: 'japanese',
      payload: encodePdfSourcePayload(
        const PdfSourceContent(
          title: 'A book',
          fileName: 'book.pdf',
          assetId: 'asset',
        ),
      ),
    );
    await showStudyset(tester, 'japanese');
    await openSheet(tester);
    await toMaterial(tester);

    expect(find.text('Notes (2)'), findsOneWidget);
    expect(find.text('PDFs (1)'), findsOneWidget);
    expect(find.text('Other files (0)'), findsNothing);
    // A topic's names where it is.
    expect(
      find.descendant(
        of: find.byKey(ValueKey('material-$radicals')),
        matching: find.text('Kanji'),
      ),
      findsOneWidget,
    );
    expect(find.text('No notes or files go'), findsOneWidget);

    await tester.tap(find.text('Notes (2)'));
    await tester.pumpAndSettle();
    expect(find.text('2 notes and files go'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('material-menu-book')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nothing but this'));
    await tester.pumpAndSettle();
    expect(find.text('1 note or file goes'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('material-menu-$radicals')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Everything but this'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Publish v1'));
    await tester.pumpAndSettle();
    expect(publishing.publishes.single.leftOut, [radicals]);
    expect(particles, isNot(radicals));

    // The next release starts from what the latest held.
    publishing.released['japanese'] = {particles, 'book'};
    await toMaterial(tester);
    expect(find.text('2 notes and files go'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
  });

  group("A topic is published with its studyset alone (the developer's, "
      '17 Nov 2026)', () {
    Publication japaneseOut() => Publication(
      publicId: 'p',
      slug: 'japanese',
      location: 'halkyon.eu/@ada/japanese',
      releases: [
        Release(
          version: 1,
          releasedAt: DateTime.utc(2026, 10, 9),
          license: 'CC-BY-4.0',
        ),
      ],
    );

    testWidgets("its Share sheet points to its studyset's sharing and "
        'publishes nothing itself', (tester) async {
      stored('japanese', 'Japanese', license: 'CC-BY-4.0');
      stored('kanji', 'Kanji', parent: 'japanese');
      await showStudyset(tester, 'kanji');

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('Publish Japanese to share it'), findsOneWidget);
      expect(
        find.text('A topic is published with its studyset, whole.'),
        findsOneWidget,
      );
      expect(find.text('Still on Explore on its own'), findsNothing);
      await tester.tap(find.text('Publish Japanese to share it'));
      await tester.pumpAndSettle();

      // The studyset's own Share sheet, whose community leads to publishing
      // it.
      expect(find.text('Share Japanese'), findsOneWidget);
      expect(find.text('Move to the top level…'), findsNothing);
      await openCommunity(tester);
      await tester.tap(find.text('Publish…'));
      await tester.pumpAndSettle();
      await publishThrough(tester, 'Publish v1');
      await tester.pumpAndSettle();
      expect(publishing.publishes.single.studysetId, 'japanese');
    });

    testWidgets('once its studyset is published, it says it went with it', (
      tester,
    ) async {
      stored('japanese', 'Japanese', license: 'CC-BY-4.0');
      stored('kanji', 'Kanji', parent: 'japanese');
      publishing = FakePublishGateway(
        publications: {'japanese': japaneseOut()},
      );
      await showStudyset(tester, 'kanji');

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();

      expect(find.text('Published with Japanese'), findsOneWidget);
      expect(find.byIcon(LucideIcons.globe), findsWidgets);
    });

    testWidgets('moving it to the top level asks first, then makes it a '
        'studyset of its own', (tester) async {
      stored('japanese', 'Japanese', license: 'CC-BY-4.0');
      stored('kanji', 'Kanji', parent: 'japanese');
      await showStudyset(tester, 'kanji');
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Move to the top level…'));
      await tester.pumpAndSettle();
      expect(find.text('Move Kanji to the top level?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        (await studysets.all())
            .singleWhere((row) => row.id == 'kanji')
            .parentId,
        'japanese',
      );

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to the top level…'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Move'));
      await tester.pumpAndSettle();

      expect(
        (await studysets.all())
            .singleWhere((row) => row.id == 'kanji')
            .parentId,
        isNull,
      );
      expect(find.text('Moved "Kanji" to Top level.'), findsOneWidget);
    });

    testWidgets('one published on its own before is taken off Explore from '
        'its Publish sheet, which offers no new release', (tester) async {
      stored('japanese', 'Japanese', license: 'CC-BY-4.0');
      stored('kanji', 'Kanji', license: 'CC-BY-4.0', parent: 'japanese');
      publishing = FakePublishGateway(
        publications: {
          'kanji': Publication(
            publicId: 'k',
            slug: 'kanji',
            location: 'halkyon.eu/@ada/kanji',
            releases: [
              Release(
                version: 1,
                releasedAt: DateTime.utc(2026, 10, 9),
                license: 'CC-BY-4.0',
              ),
            ],
          ),
        },
      );
      await showStudyset(tester, 'kanji');
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Still on Explore on its own'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Topics are published with'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
      expect(find.widgetWithText(TextField, 'Name'), findsNothing);
      await tester.ensureVisible(find.text('Take off Explore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take off Explore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take off Explore').last);
      await tester.pumpAndSettle();
      expect(find.text('Taken off Explore.'), findsOneWidget);
      expect(publishing.publishes, isEmpty);
    });

    testWidgets("a top-level studyset's Share sheet is as before", (
      tester,
    ) async {
      stored('japanese', 'Japanese', license: 'CC-BY-4.0');
      stored('kanji', 'Kanji', parent: 'japanese');
      await showStudyset(tester, 'japanese');

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();

      expect(find.text('Not private, not published'), findsOneWidget);
      expect(find.text('Move to the top level…'), findsNothing);
      expect(find.textContaining('to share it'), findsNothing);
    });

    testWidgets("an instance's refusal of a topic is said in words", (
      tester,
    ) async {
      stored('japanese', 'Japanese', license: 'CC-BY-4.0');
      publishing.refusals.add(PublishRefused(PublishProblem.topic));
      await showStudyset(tester, 'japanese');

      await openSheet(tester);
      await publishThrough(tester, 'Publish v1');
      await tester.pumpAndSettle();

      expect(
        find.textContaining("It's a topic: only whole studysets"),
        findsOneWidget,
      );
    });
  });
}

/// Taps the Share sheet's Community row, which leads to publishing.
Future<void> openCommunity(WidgetTester tester) async {
  await tester.tap(find.widgetWithIcon(ListTile, LucideIcons.chevronRight));
  await tester.pumpAndSettle();
}
