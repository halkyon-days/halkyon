import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/bloc/music_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_library.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/widget/music_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_jellyfin.dart';

/// The music screen (ADR 0030, D47): the server's address, Quick Connect's
/// code until it is approved, else the password; then the playlists marked.
void main() {
  late Directory folder;
  late MemoryJellyfinTokenStore tokens;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('music_');
    tokens = MemoryJellyfinTokenStore();
  });

  tearDown(() => folder.deleteSync(recursive: true));

  Future<MusicLibrary> show(WidgetTester tester, FakeJellyfin jellyfin) async {
    final library = MusicLibrary(
      MusicStore(File('${folder.path}/music.json')),
      tokens,
      version: '0.1.0',
      client: jellyfin.client,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          HalkyonUiLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider(
          create: (context) => MusicCubit(
            library,
            poll: const Duration(milliseconds: 100),
          )..open(),
          child: const MusicScreen(),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    return library;
  }

  /// Lets the fake server's answers and the screen's timers run.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('Quick Connect: the code shown until approved, then the '
      "person's playlists, one marked", (tester) async {
    final jellyfin = FakeJellyfin();
    final library = await show(tester, jellyfin);

    await tester.enterText(find.byType(TextField), 'music.example.org');
    await tester.tap(find.text('Connect'));
    await settle(tester);
    expect(find.text('123456'), findsOneWidget);
    expect(find.textContaining('To sign in to Home'), findsOneWidget);

    jellyfin.approve();
    await settle(tester);
    expect(find.text('Signed in as Ada'), findsOneWidget);
    expect(find.text('Tempo'), findsOneWidget);
    expect(find.text('42 tracks'), findsOneWidget);

    await tester.tap(find.text('Tempo'));
    await tester.pump();
    expect(library.settings.value.playlists, {'p1': 'Tempo'});

    await tester.tap(find.text('Sign out'));
    await settle(tester);
    expect(find.text('Jellyfin server'), findsOneWidget);
    expect(tokens.token, isNull);
  });

  testWidgets('what the phone keeps of the marked playlists, and deleting '
      'it after asking', (tester) async {
    final jellyfin = FakeJellyfin();
    final library = MusicLibrary(
      MusicStore(File('${folder.path}/music.json')),
      tokens,
      version: '0.1.0',
      client: jellyfin.client,
    );
    await tester.runAsync(() async {
      await library.signInWithPassword(
        await library.find(Uri.parse('https://music.example.org')),
        'Ada',
        'pw',
      );
    });
    final platform = FakeMusicPlatform(jellyfin);
    final kept = MusicDownloads(
      library,
      Directory('${folder.path}/music'),
      platform,
      person: 'ada',
    );
    addTearDown(kept.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          HalkyonUiLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider(
          create: (context) => MusicCubit(library)..open(),
          child: MusicScreen(kept: kept),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('On this phone'), findsNothing);

    await tester.tap(find.text('Tempo'));
    await tester.runAsync(kept.sync);
    await tester.pump();
    expect(find.text('On this phone'), findsOneWidget);
    expect(find.text('Downloading: 0 of 2 tracks'), findsOneWidget);

    await tester.runAsync(() async {
      await platform.run(tokens.token!);
      await kept.sync();
    });
    await tester.pump();
    expect(find.text('2 tracks, 0.0 MB, 2 with a tempo'), findsOneWidget);

    // Smaller copies by default (D52), switched off here.
    expect(library.settings.value.smaller, isTrue);
    await tester.ensureVisible(find.text('Smaller copies'));
    await tester.tap(find.text('Smaller copies'));
    await tester.pump();
    expect(library.settings.value.smaller, isFalse);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete the music on this phone?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    await tester.runAsync(kept.sync);
    await tester.pump();

    expect(library.settings.value.playlists, isEmpty);
    expect(kept.kept.value.tracks, isEmpty);
    expect(find.text('On this phone'), findsNothing);
  });

  testWidgets('without Quick Connect, the password; a wrong one said so', (
    tester,
  ) async {
    await show(tester, FakeJellyfin(quickConnect: false));

    await tester.enterText(find.byType(TextField), 'music.example.org');
    await tester.tap(find.text('Connect'));
    await settle(tester);
    expect(find.text('User name'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Ada');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tester.tap(find.text('Sign in'));
    await settle(tester);
    expect(find.textContaining('Jellyfin refused'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'pw');
    await tester.tap(find.text('Sign in'));
    await settle(tester);
    expect(find.text('Signed in as Ada'), findsOneWidget);
  });

  testWidgets('an address that names no server is said so, and nothing is '
      'asked', (tester) async {
    final jellyfin = FakeJellyfin();
    await show(tester, jellyfin);

    await tester.enterText(find.byType(TextField), 'ftp://x');
    await tester.tap(find.text('Connect'));
    await tester.pump();

    expect(find.textContaining("Enter the server's address"), findsOneWidget);
    expect(jellyfin.requests, isEmpty);
  });

  testWidgets('an address in clear is refused, and nothing is asked', (
    tester,
  ) async {
    final jellyfin = FakeJellyfin();
    await show(tester, jellyfin);

    await tester.enterText(find.byType(TextField), 'http://192.168.1.4:8096');
    await tester.tap(find.text('Connect'));
    await tester.pump();

    expect(find.textContaining('https'), findsOneWidget);
    expect(jellyfin.requests, isEmpty);
  });

  testWidgets('a code not approved in time expires, and a new one is asked '
      'for', (tester) async {
    final jellyfin = FakeJellyfin();
    final library = MusicLibrary(
      MusicStore(File('${folder.path}/music.json')),
      tokens,
      version: '0.1.0',
      client: jellyfin.client,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          HalkyonUiLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider(
          create: (context) => MusicCubit(
            library,
            poll: const Duration(milliseconds: 100),
            expiry: Duration.zero,
          )..open(),
          child: const MusicScreen(),
        ),
      ),
    );
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'music.example.org');
    await tester.tap(find.text('Connect'));
    await settle(tester);
    expect(find.text('The code has expired.'), findsOneWidget);

    await tester.tap(find.text('New code'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.text('123456'), findsOneWidget);
  });
}
