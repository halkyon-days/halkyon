import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';

/// Privacy in a studyset's options (ADR 0019): chosen at the top level,
/// and a locked studyset can only be deleted.
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Set<StudysetOption> optionsOf(Studyset studyset) => {
    for (final entry in studysetOptions(l10n, studyset)) entry.option,
  };

  test("no studyset's options make it private or non-private: that is "
      "done in Edit (the developer's review of 3 Nov 2026)", () {
    for (final studyset in [
      Studyset(id: 's', content: StudysetContent.titled('Diary')),
      Studyset(
        id: 's',
        content: StudysetContent.titled('Diary'),
        isPrivate: true,
      ),
      Studyset(
        id: 't',
        content: StudysetContent.titled('Kanji'),
        parentId: 's',
        isPrivate: true,
      ),
    ]) {
      expect(
        [for (final entry in studysetOptions(l10n, studyset)) entry.label],
        isNot(anyOf(contains('Make private'), contains('Make non-private'))),
      );
    }
  });

  test('a locked studyset offers nothing but deleting', () {
    final locked = Studyset(
      id: 's',
      content: StudysetContent.titled(''),
      isPrivate: true,
      isLocked: true,
    );

    expect(optionsOf(locked), {StudysetOption.delete});
  });
}
