import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_suggestion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/library_cover.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/watch_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_jellyfin.dart';
import '../../support/pump_app.dart';
import '../../support/sample_episode.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeJellyfinGateway jellyfin;
  late MemoryJellyfinStore store;

  setUp(() {
    jellyfin = sampleJellyfin();
    store = MemoryJellyfinStore();
  });

  Future<void> show(
    WidgetTester tester,
    String location, {
    String? suggested,
  }) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.empty(),
            frontLanguage: 'ja',
            backLanguage: 'en',
          ),
        ),
      );
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        dictionaryGateway: sampleDictionary(),
        jellyfinGateway: jellyfin,
        jellyfinStore: store,
        jellyfinSuggestion: JellyfinSuggestion(() async => suggested),
      ),
      location: location,
    );
    await tester.pumpAndSettle();
  }

  /// What a show's, season's or library's card says below its cover.
  Finder card(String title) => find.byWidgetPredicate(
    (widget) => widget is Text && widget.data == title && widget.maxLines == 2,
    description: 'card "$title"',
  );

  testWidgets('several libraries are chosen from first', (tester) async {
    store = signedInJellyfin();
    jellyfin.tree['']!.add(
      const JellyfinItem(
        id: 'library-2',
        name: 'Films',
        kind: JellyfinItemKind.library,
      ),
    );
    await show(tester, RoutePaths.jellyfin('japanese'));

    // Nothing else shows: no heading (the developer's list of 17 Dec 2026).
    expect(find.text('Libraries'), findsNothing);
    expect(card('Films'), findsOneWidget);

    // Under the mouse, a library's cover glows (27 Nov 2026).
    bool glows() => tester
        .widgetList<AnimatedContainer>(
          find.descendant(
            of: find.ancestor(
              of: card('Films'),
              matching: find.byType(CoverCard),
            ),
            matching: find.byType(AnimatedContainer),
          ),
        )
        .any(
          (box) =>
              (box.decoration as BoxDecoration?)?.boxShadow?.isNotEmpty ??
              false,
        );
    expect(glows(), isFalse);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(card('Films')) - const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(glows(), isTrue);
    await tester.tap(card('Anime'));
    await tester.pumpAndSettle();
    expect(card('Sample Journey'), findsOneWidget);
  });

  testWidgets("a library's cover is one of its posters, going through "
      "the others under the mouse or held down (the developer's feedback "
      'of 18 Dec 2026)', (tester) async {
    store = signedInJellyfin();
    jellyfin.tree['']!.add(
      const JellyfinItem(
        id: 'library-2',
        name: 'Films',
        kind: JellyfinItemKind.library,
      ),
    );
    jellyfin.tree['library-2'] = [
      for (var i = 0; i < 5; i++)
        JellyfinItem(
          id: 'film-$i',
          name: 'Film $i',
          kind: JellyfinItemKind.movie,
          hasImage: true,
        ),
    ];
    await show(tester, RoutePaths.jellyfin('japanese'));

    // Each poster keyed by its item.
    Set<String> shown() => {
      for (final element
          in find
              .byWidgetPredicate(
                (widget) => switch (widget.key) {
                  ValueKey<String>(:final value) => value.startsWith(
                    LibraryCover.posterKeyPrefix,
                  ),
                  _ => false,
                },
              )
              .evaluate())
        (element.widget.key! as ValueKey<String>).value.substring(
          LibraryCover.posterKeyPrefix.length,
        ),
    };
    expect(shown(), {'film-0'});

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(card('Films')) - const Offset(0, 60));
    await tester.pump(const Duration(milliseconds: 1600));
    // A 400 ms fade, the poster before gone after it.
    await tester.pump(const Duration(milliseconds: 420));
    await tester.pump();
    final turned = shown();
    expect(turned, hasLength(1));
    expect(turned, isNot({'film-0'}));

    // Away from it, it stays.
    await mouse.moveTo(Offset.zero);
    await tester.pump(const Duration(seconds: 3));
    expect(shown(), turned);

    // Held down with a finger, it turns at once.
    final finger = await tester.startGesture(
      tester.getCenter(card('Films')) - const Offset(0, 60),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 420));
    await tester.pump();
    expect(shown(), hasLength(1));
    expect(shown(), isNot(turned));
    await finger.up();
    await tester.pumpAndSettle();
  });

  /// Finds the server, from Settings or the studyset.
  Future<void> findServer(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Server address'),
      'jellyfin.local:8920',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  testWidgets('Settings connects a server over HTTPS with a name and '
      'password, kept on the device, and signs out of it', (tester) async {
    await show(tester, RoutePaths.settings);
    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'Server address'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Server address'),
      'nothing.local',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('No server answered at that address over HTTPS.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Server address'),
      'http://jellyfin.local:8920',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "That address isn't encrypted, and your password would travel in "
        "the clear. Use the server's HTTPS address.",
      ),
      findsOneWidget,
    );

    await findServer(tester);
    expect(find.text('Living room'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'User name'), 'mika');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'wrong');
    bool hidden() => tester
        .widget<TextField>(find.widgetWithText(TextField, 'Password'))
        .obscureText;
    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(hidden(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(hidden(), isTrue);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('The user name or password is wrong.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'secret',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('mika on Living room'), findsOneWidget);
    expect(store.kept?.account?.token, 'token-1');
    await tester.tap(find.byTooltip('Sign out of Jellyfin'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out of Living room?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(jellyfin.signedOut, isEmpty, reason: 'asked first');
    await tester.tap(find.byTooltip('Sign out of Jellyfin'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Server address'), findsOneWidget);
    expect(jellyfin.signedOut, ['token-1']);
  });

  testWidgets('a code approved in another Jellyfin app signs in', (
    tester,
  ) async {
    await show(tester, RoutePaths.jellyfin('japanese'));
    await findServer(tester);

    await tester.tap(find.text('Sign in with a code'));
    // It waits, spinning, until the code is approved.
    await tester.pump();
    await tester.pump();
    expect(find.text('123456'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('123456'), findsOneWidget);
    jellyfin.approved = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(card('Sample Journey'), findsOneWidget);
    expect(store.kept?.account?.token, 'token-2');
  });

  testWidgets('a music library lists its albums and songs; a song without '
      'lyrics is greyed and opens nothing, one with lyrics plays', (
    tester,
  ) async {
    jellyfin = sampleMusic();
    store = signedInJellyfin();
    await show(
      tester,
      RoutePaths.jellyfin(
        'japanese',
        parentId: 'album-1',
        name: 'Sample Album',
      ),
    );

    expect(find.text('Sample Song'), findsOneWidget);
    expect(find.textContaining('No lyrics'), findsOneWidget);
    await tester.tap(find.text('Sample Song (Instrumental)'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Song (Instrumental)'), findsOneWidget);

    await tester.tap(find.text('Sample Song'));
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('Words in this song'), findsOneWidget);
  });

  testWidgets('a show tied to the studyset comes first next time; an '
      'episode opens to be watched', (tester) async {
    store = signedInJellyfin();
    await show(tester, RoutePaths.jellyfin('japanese'));
    expect(find.text('Tied to this studyset'), findsNothing);

    // The one library, skipped.
    expect(card('Anime'), findsNothing);
    await tester.tap(find.byTooltip('Tie to this studyset'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Untie from this studyset'), findsWidgets);

    expect(find.text('Tied to this studyset'), findsOneWidget);
    await tester.tap(card('Sample Journey').first);
    await tester.pumpAndSettle();
    await tester.tap(card('Season 1'));
    await tester.pumpAndSettle();
    expect(find.text('S1 E1 · 24 min'), findsOneWidget);
    await tester.tap(find.text('The Station'));
    await tester.pumpAndSettle();

    expect(find.byType(WatchScreen), findsOneWidget);
  });

  // The developer's list of 17 Dec 2026: tied or not, the button looked
  // alike, the same thin link a shade apart.
  testWidgets('the tie button is filled in the primary colour once tied, '
      'tonal before', (tester) async {
    store = signedInJellyfin();
    await show(tester, RoutePaths.jellyfin('japanese'));
    final scheme = Theme.of(tester.element(find.byType(Scaffold).first))
        .colorScheme;
    Color? fill(String tooltip) => tester
        .widget<Material>(
          find
              .ancestor(
                of: find.byTooltip(tooltip).first,
                matching: find.byType(Material),
              )
              .first,
        )
        .color;

    expect(fill('Tie to this studyset'), isNot(scheme.primary));
    expect(fill('Tie to this studyset'), isNot(Colors.transparent));
    await tester.tap(find.byTooltip('Tie to this studyset').first);
    await tester.pumpAndSettle();
    expect(fill('Untie from this studyset'), scheme.primary);
  });

  testWidgets('a search finds shows and episodes by their name', (
    tester,
  ) async {
    store = signedInJellyfin();
    await show(tester, RoutePaths.jellyfin('japanese'));

    // The search grows out of the app bar's button (the developer's list of
    // 17 Dec 2026).
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'station');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('The Station'), findsOneWidget);
    expect(card('Sample Journey'), findsNothing);
  });

  testWidgets("the studyset's Add material offers Jellyfin only once this "
      'device is signed in to a server (in Settings), as the assistant '
      'shows only once switched on', (tester) async {
    await show(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();

    expect(find.text('Create a path'), findsOneWidget);
    expect(find.text('From Jellyfin'), findsNothing);
  });

  testWidgets('signed in, Add material › From Jellyfin opens its '
      'libraries', (tester) async {
    store = signedInJellyfin();
    await show(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('From Jellyfin'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(card('Sample Journey'), findsOneWidget);
  });

  group("one screen for the server's every kind of library (the "
      "developer's, 27 Nov 2026)", () {
    const books = JellyfinItem(
      id: 'lib-books',
      name: 'Books',
      kind: JellyfinItemKind.library,
      collectionType: 'books',
    );
    const genki = JellyfinItem(
      id: 'book-pdf',
      name: 'Genki I',
      kind: JellyfinItemKind.book,
      format: 'pdf',
    );

    setUp(() {
      store = signedInJellyfin();
      jellyfin.tree['books'] = [books];
      jellyfin.tree['lib-books'] = [genki];
    });

    testWidgets("a studyset's Jellyfin lists its books beside its films and "
        "shows, and a library of books opens the studyset's books", (
      tester,
    ) async {
      await show(tester, RoutePaths.studyset('japanese'));
      await tester.tap(find.text('Add material'));
      await tester.pumpAndSettle();
      expect(find.text("From Jellyfin's books"), findsNothing);
      await tester.tap(find.text('From Jellyfin'));
      await tester.pumpAndSettle();

      expect(card('Anime'), findsOneWidget);
      await tester.tap(card('Books'));
      await tester.pumpAndSettle();
      expect(card('Genki I'), findsOneWidget);
      await tester.tap(card('Genki I'));
      await tester.pumpAndSettle();
      expect(find.text('Add to this studyset'), findsOneWidget);
    });

    testWidgets("the Library's Jellyfin lists every library; one of films "
        'or shows asks for the studyset it is watched for', (tester) async {
      await show(tester, RoutePaths.library);
      await tester.tap(find.byTooltip('Jellyfin'));
      await tester.pumpAndSettle();

      expect(card('Anime'), findsOneWidget);
      expect(card('Books'), findsOneWidget);
      expect(
        find.byType(ListSearchBar),
        findsNothing,
        reason: 'what it finds is watched for a studyset',
      );
      await tester.tap(card('Anime'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Japanese'));
      await tester.pumpAndSettle();

      expect(card('Sample Journey'), findsOneWidget);
      expect(find.text('Anime'), findsOneWidget, reason: 'its title');
    });

    testWidgets('the studyset not picked, nothing opens', (tester) async {
      await show(tester, RoutePaths.library);
      await tester.tap(find.byTooltip('Jellyfin'));
      await tester.pumpAndSettle();
      await tester.tap(card('Anime'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(card('Books'), findsOneWidget);
      expect(card('Sample Journey'), findsNothing);
    });
  });

  // Found on 17 Dec 2026: a film or show's tie button asked for the ties of
  // a studyset the Library's Jellyfin has none of.
  testWidgets("the Library's Jellyfin of one library of films or shows lists "
      'them without tie buttons', (tester) async {
    store = signedInJellyfin();
    await show(tester, RoutePaths.library);
    await tester.tap(find.byTooltip('Jellyfin'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(card('Sample Journey'), findsOneWidget);
    expect(find.byTooltip('Tie to this studyset'), findsNothing);
  });

  group('a Jellyfin server the instance suggests (decided 2026-10-13)', () {
    setUp(() {
      jellyfin
        ..shownUsers = const [
          JellyfinPublicUser(id: 'user-2', name: 'Demo'),
          JellyfinPublicUser(id: 'user-1', name: 'mika'),
        ]
        ..withoutPassword = const {'Demo'};
    });

    testWidgets('Add material offers it before signing in; the sign-in '
        "finds it by itself and lists the server's public people, one "
        'without a password signed in with the password left empty', (
      tester,
    ) async {
      await show(
        tester,
        RoutePaths.studyset('japanese'),
        suggested: 'https://jellyfin.local:8920',
      );
      await tester.tap(find.text('Add material'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('From Jellyfin'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Living room'), findsOneWidget);
      expect(find.text('Demo'), findsOneWidget);
      await tester.tap(find.text('Demo'));
      await tester.pumpAndSettle();
      expect(store.kept?.account, isNull);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(card('Sample Journey'), findsOneWidget);
      expect(store.kept?.account?.userName, 'Demo');
    });

    testWidgets('a tap names one in the form, which asks for the '
        'password', (tester) async {
      await show(
        tester,
        RoutePaths.jellyfin('japanese'),
        suggested: 'https://jellyfin.local:8920',
      );

      await tester.tap(find.text('mika'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'User name'))
            .controller!
            .text,
        'mika',
      );
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Password'))
            .focusNode!
            .hasFocus,
        isTrue,
      );
      expect(store.kept?.account, isNull);
    });
  });
}
