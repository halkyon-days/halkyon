import 'dart:async';

import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/vocabulary_senses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/word_levels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_readings.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// A word as a dictionary lists it: its headword (a German or Greek noun
/// with its article) and reading, or how it is written in Latin letters,
/// and how it sounds, [progress] beside them if given, the forms it takes
/// small below (a noun's genitive and plural, a verb's principal parts),
/// its senses one to a line with their grammar notes
/// small, grey and slanted, cut short at two lines unless [whole], its
/// level and whether it is common; [trailing] at its end, [actions] at the
/// end of the headword's own line, and [onTap] for the whole row.
class const DictionaryWordTile({
  required final DictionaryWord word,
  final Widget? trailing,
  final VoidCallback? onTap,
  final Widget? progress,
  final List<Widget> actions = const [],
  final bool whole = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final marks = [
      if (word.jlpt case final level?) 'N$level',
      if (word.hsk case final level?) WordLevels.hsk.nameOf(level),
      if (word.labels.contains('common')) l10n.dictionaryLabelCommon,
    ];
    return ListTile(
      onTap: onTap,
      title: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: word.front,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (word.reading ?? word.romanization case final reading?)
                    TextSpan(
                      text: '  ${shownReading(reading, word.language)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (word.hanja.isNotEmpty)
                    TextSpan(
                      text: '  ${word.hanja.join(', ')}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (word.ipa case final ipa?)
                    TextSpan(
                      text: '  $ipa',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (progress case final progress?)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: progress,
                      ),
                    ),
                ],
              ),
            ),
          ),
          ...actions,
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (word.inflections.isNotEmpty)
            CutText(
              [for (final form in word.inflections) form.text].join(', '),
              maxLines: 1,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          if (whole)
            VocabularySensesView(
              senses: word.senses,
              centred: false,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            )
          else
            Text.rich(
              vocabularySensesSpan(
                context,
                word.senses,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          if (marks.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                for (final mark in marks)
                  Text(
                    mark,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
      trailing: trailing,
    );
  }
}

/// A character as a dictionary lists it: large at its start, its meanings
/// (a kana's romaji), its on and kun readings, and its level, school grade
/// and strokes; [trailing] at its end, and [onTap] for the whole row.
class const DictionaryCharacterTile({
  required final DictionaryCharacter character,
  final Widget? trailing,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final on = joinReadings(character.onReadings, character.language);
    final kun = joinReadings(character.kunReadings, character.language);
    // Korean names a Hanja by its meaning, then its sound (물 수).
    final readings = primaryLanguageOf(character.language) == 'ko'
        ? [kun, on].where((part) => part.isNotEmpty).join(' ')
        : [on, kun].where((part) => part.isNotEmpty).join(' · ');
    final marks = [
      ...characterMarks(l10n, character),
      if (character.strokes case final strokes?)
        l10n.dictionaryStrokes(strokes),
    ];
    return ListTile(
      onTap: onTap,
      leading: SizedBox(
        width: 48,
        child: Center(
          child: Text(
            character.headword,
            style: theme.textTheme.headlineMedium,
          ),
        ),
      ),
      title: CutText(
        character.meaningsShown.take(4).join('; '),
        maxLines: 2,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (readings.isNotEmpty)
            CutText(
              readings,
              maxLines: 2,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          if (marks.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                for (final mark in marks)
                  Text(
                    mark,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
      trailing: trailing,
    );
  }
}

/// What sets [character] apart among others: its JLPT or HSK level, its
/// school grade, and whether Korea's schools teach it.
List<String> characterMarks(
  AppLocalizations l10n,
  DictionaryCharacter character,
) => [
  if (character.jlpt case final level?) 'N$level',
  if (character.hsk case final level?) WordLevels.hsk.nameOf(level),
  if (character.grade case final grade? when grade >= 1 && grade <= 6)
    l10n.dictionaryGrade(grade),
  if (character.grade == 8) l10n.dictionaryLabelSecondary,
  if (character.isEducationHanja) l10n.dictionaryLabelEducationHanja,
];

/// [item] as its kind is listed: a word or a character.
Widget dictionaryItemTile(
  DictionaryItem item, {
  Widget? trailing,
  VoidCallback? onTap,
}) => switch (item) {
  final DictionaryWord word => DictionaryWordTile(
    word: word,
    trailing: trailing,
    onTap: onTap,
  ),
  final DictionaryCharacter character => DictionaryCharacterTile(
    character: character,
    trailing: trailing,
    onTap: onTap,
  ),
};

/// The sources of [dictionary] in a line, by their names alone.
String dictionaryCreditLine(AppLocalizations l10n, Dictionary dictionary) {
  final sources = {
    for (final credit in dictionary.credits) credit.name,
  }.join(', ');
  return switch (dictionary.kind) {
    DictionaryKind.words => l10n.dictionaryCredits(sources),
    DictionaryKind.characters => l10n.dictionaryCharacterCredits(sources),
  };
}

/// The credits of [dictionary] where its entries show, as their licences
/// ask: its sources by name in a short line, and a tap on it (or its ⓘ)
/// shows who made each, under which licence, and where it is found.
class const DictionarySources({
  required final Dictionary dictionary,
  final EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(16, 4, 4, 4),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: () => _showCredits(context),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            Expanded(
              child: CutText(
                dictionaryCreditLine(l10n, dictionary),
                maxLines: 1,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
            IconButton(
              tooltip: l10n.dictionarySourcesTitle,
              icon: Icon(LucideIcons.info, size: 18, color: muted),
              onPressed: () => _showCredits(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showCredits(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      showAdaptiveSheet<void>(
        context,
        builder: (context) {
          final theme = Theme.of(context);
          return SheetScaffold(
            title: l10n.dictionarySourcesTitle,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final credit in dictionary.credits)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(credit.name, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          '${credit.by} · ${credit.license}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (Uri.tryParse(credit.url) case final url?
                            when url.isScheme('https') || url.isScheme('http'))
                          InkWell(
                            onTap: () => launchUrl(
                              url,
                              mode: LaunchMode.externalApplication,
                            ),
                            child: Text(
                              credit.url,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
