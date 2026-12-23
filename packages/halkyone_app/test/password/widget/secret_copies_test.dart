import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// What the system's clipboard holds.
  String? clipboard;

  /// Stands in for the system's clipboard for [tester].
  void mockClipboard(WidgetTester tester) {
    clipboard = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.setData' => () {
          clipboard = (call.arguments as Map)['text'] as String?;
          return null;
        }(),
        'Clipboard.getData' => {'text': clipboard},
        'Clipboard.hasStrings' => {'value': clipboard != null},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  late TestAppDependencies dependencies;

  Future<void> pumpView(WidgetTester tester, Widget view) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    dependencies = TestAppDependencies(gateway: FakeAuthGateway());
    await tester.pumpWidget(
      AppFrameScope(
        frame: testFrame(),
        child: AppScope(
          dependencies: dependencies,
          child: MaterialApp(
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: HalkyonAppLocalizations.supportedLocales,
            home: Scaffold(body: SingleChildScrollView(child: view)),
          ),
        ),
      ),
    );
  }

  // Nothing secret is copied (the reading of the fixes): no app can mark
  // a copy as sensitive through Flutter, so clipboard histories (Windows,
  // KDE, Gboard, Samsung's) and cloud clipboards would keep it, and on
  // Android an app in the background can't empty the clipboard again. But
  // for an authenticator's key (3 Nov 2026), copied marked sensitive.

  testWidgets('the recovery phrase is saved, never copied', (tester) async {
    mockClipboard(tester);
    await pumpView(
      tester,
      const RecoveryPhraseView(
        phrase:
            'abandon abandon abandon abandon abandon abandon abandon abandon '
            'abandon abandon abandon abandon abandon abandon abandon abandon '
            'abandon abandon abandon abandon abandon abandon abandon art',
      ),
    );
    expect(find.text('Copy'), findsNothing);
    expect(find.text('Save as a file'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
  });

  testWidgets('recovery codes are saved, never copied', (tester) async {
    mockClipboard(tester);
    await pumpView(
      tester,
      const RecoveryCodesView(codes: ['AAAA-BBBB', 'CCCC-DDDD']),
    );
    expect(find.text('Copy'), findsNothing);
    expect(find.byTooltip('Copy'), findsNothing);
    expect(find.text('Save as a file'), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    expect(clipboard, isNull);
  });

  test("a secret's file names the instance, without the app's word, whose "
      'account it belongs to whichever app showed it (5 Nov 2026)', () {
    const label = instanceFileLabel;
    expect(label('learn.halkyon.eu', product: 'Learn'), 'halkyon.eu');
    expect(label('todo.halkyon.eu', product: 'Todo'), 'halkyon.eu');
    expect(label('notes.example.org', product: 'Learn'), 'notes.example.org');
    expect(label('learn.example.org', product: 'Todo'), 'learn.example.org');
    expect(label('localhost:8280', product: 'Enhydra'), 'localhost-8280');
    // An app named as its instance's domain keeps the domain whole
    // (Halkyon Days' ADR 0045, D5).
    expect(label('halkyon.li', product: 'Halkyon'), 'halkyon.li');
    expect(label('myrmex.li', product: 'Myrmex'), 'myrmex.li');
  });

  testWidgets("a saved phrase's file names the instance", (tester) async {
    await pumpView(tester, const RecoveryPhraseView(phrase: 'one two'));
    await tester.tap(find.text('Save as a file'));
    await tester.pump();
    expect(dependencies.fileSaver.saved.map((file) => file.name), [
      'example.org-recovery-phrase.txt',
    ]);
  });

  testWidgets("saved recovery codes' file names the instance too", (
    tester,
  ) async {
    await pumpView(tester, const RecoveryCodesView(codes: ['AAAA-BBBB']));
    await tester.tap(find.text('Save as a file'));
    await tester.pump();
    expect(dependencies.fileSaver.saved.map((file) => file.name), [
      'example.org-recovery-codes.txt',
    ]);
  });

  testWidgets('the saved phrase and codes are numbered, one a line, as on '
      'screen, so that the twentieth is found without counting (22 Nov '
      '2026)', (tester) async {
    await pumpView(
      tester,
      const RecoveryPhraseView(phrase: 'abandon ability able'),
    );
    await tester.tap(find.text('Save as a file'));
    await tester.pump();
    final phrase = utf8.decode(dependencies.fileSaver.saved.single.bytes);
    await pumpView(
      tester,
      const RecoveryCodesView(codes: ['AAAA-BBBB', 'CCCC-DDDD']),
    );
    expect(find.text('1. AAAA-BBBB'), findsOneWidget);
    expect(find.text('2. CCCC-DDDD'), findsOneWidget);
    await tester.tap(find.text('Save as a file'));
    await tester.pump();

    expect(phrase, '1. abandon\n2. ability\n3. able\n');
    expect(
      utf8.decode(dependencies.fileSaver.saved.single.bytes),
      '1. AAAA-BBBB\n2. CCCC-DDDD\n',
    );
  });

  group("an authenticator's key, for a device without a camera, is copied "
      'and emptied again a minute later; never selectable (decided 3 Nov '
      '2026)', () {
    const setup = AuthenticatorSetup(
      id: 'a',
      uri: 'otpauth://totp/x:anna?secret=JBSWY3DPEHPK3PXP',
    );

    /// What each app's Android activity was asked
    /// (`one.halky/clipboard`), and what it held.
    late List<String> asked;
    String? sensitive;

    void mockActivity(WidgetTester tester) {
      asked = [];
      sensitive = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        PlatformSecretClipboard.channel,
        (call) async {
          asked.add(call.method);
          switch (call.method) {
            case 'copySensitive':
              sensitive = call.arguments as String;
            case 'clearIf':
              if (sensitive == call.arguments) {
                sensitive = null;
              }
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          PlatformSecretClipboard.channel,
          null,
        ),
      );
    }

    Future<void> pumpSetup(WidgetTester tester, SecretClipboard clipboard) {
      final code = TextEditingController();
      addTearDown(code.dispose);
      return pumpView(
        tester,
        AuthenticatorSetupView(setup: setup, code: code, clipboard: clipboard),
      );
    }

    testWidgets('on Android, marked sensitive through the activity, never '
        "through Flutter's clipboard", (tester) async {
      mockClipboard(tester);
      mockActivity(tester);
      await pumpSetup(
        tester,
        const PlatformSecretClipboard(marksSensitive: true),
      );
      expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);

      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();
      expect(sensitive, 'JBSWY3DPEHPK3PXP');
      expect(clipboard, isNull);
      expect(find.textContaining('Key copied'), findsOneWidget);

      await tester.pump(const Duration(seconds: 59));
      expect(sensitive, 'JBSWY3DPEHPK3PXP');
      await tester.pump(const Duration(seconds: 1));
      expect(asked, ['copySensitive', 'clearIf']);
      expect(sensitive, isNull);
    });

    testWidgets("elsewhere, through Flutter's clipboard, emptied after a "
        'minute while it still holds the key', (tester) async {
      mockClipboard(tester);
      await pumpSetup(
        tester,
        const PlatformSecretClipboard(marksSensitive: false),
      );
      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();
      expect(clipboard, 'JBSWY3DPEHPK3PXP');
      await tester.pump(const Duration(seconds: 60));
      expect(clipboard, '');
    });

    testWidgets('what was copied since stays', (tester) async {
      mockClipboard(tester);
      await pumpSetup(
        tester,
        const PlatformSecretClipboard(marksSensitive: false),
      );
      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();
      clipboard = 'something else';
      await tester.pump(const Duration(seconds: 60));
      expect(clipboard, 'something else');
    });

    testWidgets("an app without the activity's channel copies through "
        "Flutter's clipboard", (tester) async {
      mockClipboard(tester);
      // No activity answering, as on an app without SensitiveClipboard.kt.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        PlatformSecretClipboard.channel,
        (call) async => throw MissingPluginException(),
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          PlatformSecretClipboard.channel,
          null,
        ),
      );
      await pumpSetup(
        tester,
        const PlatformSecretClipboard(marksSensitive: true),
      );
      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();
      expect(clipboard, 'JBSWY3DPEHPK3PXP');
      await tester.pump(const Duration(seconds: 60));
      expect(clipboard, '');
    });
  });

  group('the phrase typed back is never copied, cut or shared from its '
      'fields: pasted into them only (the short reading, L3)', () {
    Future<void> withControl(
      WidgetTester tester,
      LogicalKeyboardKey key,
    ) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
    }

    /// Selects all of [field]'s text, then copies and cuts it with the keys.
    Future<void> copyAndCut(WidgetTester tester, Finder field) async {
      await tester.tap(field);
      await tester.pump();
      for (final key in [LogicalKeyboardKey.keyC, LogicalKeyboardKey.keyX]) {
        await withControl(tester, LogicalKeyboardKey.keyA);
        expect(
          tester.widget<TextField>(field).controller!.selection.isCollapsed,
          isFalse,
        );
        await withControl(tester, key);
      }
    }

    /// Opens [field]'s menu, with its text selected (a right click).
    Future<void> openMenuOn(WidgetTester tester, Finder field) async {
      await withControl(tester, LogicalKeyboardKey.keyA);
      final gesture = await tester.startGesture(
        tester.getCenter(field),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await gesture.up();
      await tester.pumpAndSettle();
    }

    void expectOnlyPasteAndSelectAll() {
      for (final item in ['Copy', 'Cut', 'Share', 'Share...']) {
        expect(find.text(item), findsNothing, reason: item);
      }
      expect(find.text('Paste'), findsOneWidget);
    }

    testWidgets('the whole phrase', (tester) async {
      mockClipboard(tester);
      clipboard = 'copied before';
      final typed = TextEditingController(text: 'abandon ability able');
      addTearDown(typed.dispose);
      await pumpView(tester, PhraseField(controller: typed));
      final field = find.byType(TextField);

      await copyAndCut(tester, field);
      await openMenuOn(tester, field);
      expectOnlyPasteAndSelectAll();

      expect(clipboard, 'copied before');
      expect(typed.text, 'abandon ability able');
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('its words', (tester) async {
      mockClipboard(tester);
      clipboard = 'copied before';
      final words = [
        TextEditingController(text: 'abandon'),
        TextEditingController(text: 'ability'),
      ];
      addTearDown(() {
        for (final word in words) {
          word.dispose();
        }
      });
      await pumpView(
        tester,
        PhraseCheckFields(positions: const [2, 7], controllers: words),
      );
      final field = find.byType(TextField).first;

      await copyAndCut(tester, field);
      await openMenuOn(tester, field);
      expectOnlyPasteAndSelectAll();

      expect(clipboard, 'copied before');
      expect(words.first.text, 'abandon');
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });
}
