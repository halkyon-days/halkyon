import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/share_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_privacy.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the reading of 22 Oct changed in what private studysets show and
/// offer (ADR 0019).
void main() {
  final l10n = AppLocalizationsEn();
  Studyset studyset({
    bool private = false,
    bool partly = false,
    bool locked = false,
    bool keysOnDevice = true,
  }) => Studyset(
    id: 'studyset-1',
    content: StudysetContent.titled('Diary'),
    isPrivate: private,
    isPartlyReadable: partly,
    isLocked: locked,
    keysOnDevice: keysOnDevice,
  );

  test('a private studyset shows the lock, published before or not; one '
      'partly readable says so; a readable one the open lock or the globe', () {
    expect(
      visibilityIcon(studyset(private: true), published: true),
      LucideIcons.lock,
    );
    expect(
      visibilityIcon(studyset(private: true, partly: true), published: false),
      LucideIcons.shieldAlert,
    );
    expect(
      visibilityLabel(
        l10n,
        studyset(private: true, partly: true),
        published: false,
      ),
      l10n.studysetVisibilityPartly,
    );
    expect(visibilityIcon(studyset(), published: true), LucideIcons.globe);
    expect(visibilityIcon(studyset(), published: false), LucideIcons.lockOpen);
  });

  test('a locked studyset whose key is lost can only be deleted; one whose '
      'key just is not on this device can be archived too', () {
    expect(
      [
        for (final entry in studysetOptions(
          l10n,
          studyset(private: true, locked: true),
        ))
          entry.option,
      ],
      [StudysetOption.delete],
    );
    expect(
      [
        for (final entry in studysetOptions(
          l10n,
          studyset(private: true, locked: true, keysOnDevice: false),
        ))
          entry.option,
      ],
      [StudysetOption.archive, StudysetOption.delete],
    );
  });

  test("the offer's answer follows the person in their settings (schema "
      '11)', () {
    const answered = PersonSettings(privateOfferAnswered: true);
    expect(
      decodeSettingsPayload(encodeSettingsPayload(answered)),
      answered,
    );
    expect(
      decodeSettingsPayload(
        encodeSettingsPayload(const PersonSettings()),
      ).privateOfferAnswered,
      isFalse,
    );
    expect(
      const PersonSettings().foldedWith(answered).privateOfferAnswered,
      isTrue,
    );
  });

  testWidgets('the full-window editor knows the studyset it was opened from, '
      'so files added in it go there', (tester) async {
    String? seen;
    ({String? studysetId, bool forSuggestion})? scope;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: StudysetFiles(
          studysetId: 'studyset-1',
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => editRichText(
                context,
                RichContent.empty(),
                title: 'Description',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final editorContext = tester.element(find.text('Description'));
    seen = StudysetFiles.of(editorContext);
    scope = StudysetFiles.scopeOf(editorContext);

    expect(seen, 'studyset-1');
    expect(scope, (studysetId: 'studyset-1', forSuggestion: false));
  });

  testWidgets('Finish asks before taking in edits nobody signed, showing '
      'each with what it says', (tester) async {
    bool? answer;
    UnsignedEdit edit(UnsignedEditKind kind, String preview) => UnsignedEdit(
      kind: kind,
      table: 'card_revision',
      id: preview,
      preview: preview,
      payload: ByteData(0),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answer = await confirmAdoptingEdits(
              context,
              [
                edit(UnsignedEditKind.card, '犬 · dog'),
                edit(UnsignedEditKind.note, 'Week 3'),
                edit(UnsignedEditKind.answer, ''),
              ],
            ),
            child: const Text('finish'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();

    expect(find.textContaining('犬 · dog'), findsOneWidget);
    expect(find.textContaining('Week 3'), findsOneWidget);
    expect(find.textContaining('Flashcard'), findsOneWidget);
    expect(find.textContaining('Note'), findsOneWidget);
    expect(find.textContaining('Answer'), findsOneWidget);
    await tester.tap(find.text('Leave them locked'));
    await tester.pumpAndSettle();
    expect(answer, isFalse);

    await tester.tap(find.text('finish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take them in'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });
}
