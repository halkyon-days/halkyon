import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The subjects a studyset is filed under (the developer's decisions of 9
/// and 10 Nov 2026): a fixed list, each with its icon and default colour.
void main() {
  test('the IDs studysets keep are these, never renamed: a renamed one '
      'would read as one of a newer app', () {
    expect(
      [for (final subject in Subject.values) subject.id],
      [
        'biology',
        'chemistry',
        'physics',
        'astronomy',
        'earth-sciences',
        'environmental-science',
        'medicine',
        'nursing',
        'pharmacy',
        'nutrition',
        'psychology',
        'sports-science',
        'mathematics',
        'statistics',
        'computer-science',
        'software-engineering',
        'data-science-ai',
        'it-operations',
        'security-privacy',
        'engineering',
        'architecture',
        'history',
        'geography',
        'politics',
        'law',
        'economics',
        'business',
        'marketing',
        'accounting-finance',
        'sociology',
        'anthropology',
        'education',
        'media-studies',
        'philosophy',
        'religious-studies',
        'languages',
        'literature',
        'linguistics',
        'art-design',
        'music',
        'theatre-film',
        'cooking-hospitality',
        'driving-licences',
        'other',
      ],
    );
  });

  test('read back by ID; one it does not know is none', () {
    expect(Subject.byId('languages'), Subject.languages);
    expect(Subject.byId('paper-folding'), isNull);
    expect(Subject.byId(null), isNull);
  });

  test('every group holds some, in the order the list has them; Other, '
      'without a colour of its own, comes last', () {
    for (final group in SubjectGroup.values) {
      expect(Subject.values.where((s) => s.group == group), isNotEmpty);
    }
    expect(Subject.values.last, Subject.other);
    expect(Subject.other.color, isNull);
    expect(Subject.languages.color, PaletteColor.cerise);
  });

  test('every subject and group is named in English and German, each name '
      'its own', () async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = await AppLocalizations.delegate.load(locale);
      final names = {for (final s in Subject.values) s.nameIn(l10n)};
      expect(names, hasLength(Subject.values.length), reason: '$locale');
      expect(
        {for (final g in SubjectGroup.values) g.nameIn(l10n)},
        hasLength(SubjectGroup.values.length),
      );
    }
    final german = await AppLocalizations.delegate.load(const Locale('de'));
    expect(Subject.computerScience.nameIn(german), 'Informatik');
  });

  test('the colours named for the agent, which has no Flutter, are the '
      "palette's, and every subject's is one", () {
    expect(studysetColorNames, [for (final c in PaletteColor.values) c.name]);
    for (final subject in Subject.values) {
      expect(
        subject.color?.name,
        subject.colorName,
        reason: subject.id,
      );
    }
    expect(Subject.itOperations.color, PaletteColor.pine);
    expect(Subject.other.color, isNull);
  });
}
