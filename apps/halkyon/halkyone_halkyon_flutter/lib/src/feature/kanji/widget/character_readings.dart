import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';

/// What a character's two kinds of readings are called in [language] (a
/// BCP 47 tag; none: Japanese, as before languages): a kanji's on and kun
/// readings; a Chinese character's pinyin, Chinese having no native
/// readings (its `kun` null); a Hanja's sound and native meaning (음 and 훈).
({String on, String? kun}) characterReadingNames(
  AppLocalizations l10n,
  String? language,
) => switch (primaryLanguageOf(language)) {
  'zh' => (on: l10n.characterPinyin, kun: null),
  'ko' => (on: l10n.characterEum, kun: l10n.characterHun),
  _ => (on: l10n.characterOn, kun: l10n.characterKun),
};

/// The composer's fields for a character's readings in [language], each
/// with its hint; `kun` null where the language has no such readings.
({
  ({String label, String hint}) on,
  ({String label, String hint})? kun,
})
characterReadingFields(AppLocalizations l10n, String? language) =>
    switch (primaryLanguageOf(language)) {
      'zh' => (
        on: (
          label: l10n.characterPinyinReadings,
          hint: l10n.characterPinyinReadingsHint,
        ),
        kun: null,
      ),
      'ko' => (
        on: (
          label: l10n.characterEumReadings,
          hint: l10n.characterEumReadingsHint,
        ),
        kun: (
          label: l10n.characterHunReadings,
          hint: l10n.characterHunReadingsHint,
        ),
      ),
      _ => (
        on: (
          label: l10n.characterOnReadings,
          hint: l10n.characterOnReadingsHint,
        ),
        kun: (
          label: l10n.characterKunReadings,
          hint: l10n.characterKunReadingsHint,
        ),
      ),
    };

/// [readings] as [language] lists them: Japanese with its own comma
/// (`ショク、ジキ`), others with a comma and a space (`xíng, háng`).
String joinReadings(Iterable<String> readings, String? language) =>
    readings.join(switch (primaryLanguageOf(language)) {
      '' || 'ja' => '、',
      _ => ', ',
    });
