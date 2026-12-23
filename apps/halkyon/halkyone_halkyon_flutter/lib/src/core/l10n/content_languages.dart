import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';

/// The languages a studyset's cards can be in, as BCP 47 tags: Chinese in
/// its two scripts, as they need different fonts (`appFontFallbackFor`).
const contentLanguages = [
  'ar',
  'de',
  'el',
  'en',
  'es',
  'fr',
  'he',
  'hi',
  'it',
  'ja',
  'ko',
  'nl',
  'pl',
  'pt',
  'ru',
  'sv',
  'th',
  'tr',
  'uk',
  'vi',
  'zh-Hans',
  'zh-Hant',
];

/// The language [tag] named in the app's language; a tag the app doesn't
/// list (from a newer version, say) as itself.
String contentLanguageName(AppLocalizations l10n, String tag) => switch (tag) {
  'ar' => l10n.languageArabic,
  'de' => l10n.languageGerman,
  'el' => l10n.languageGreek,
  'en' => l10n.languageEnglish,
  'es' => l10n.languageSpanish,
  'fr' => l10n.languageFrench,
  'he' => l10n.languageHebrew,
  'hi' => l10n.languageHindi,
  'it' => l10n.languageItalian,
  'ja' => l10n.languageJapanese,
  'ko' => l10n.languageKorean,
  'nl' => l10n.languageDutch,
  'pl' => l10n.languagePolish,
  'pt' => l10n.languagePortuguese,
  'ru' => l10n.languageRussian,
  'sv' => l10n.languageSwedish,
  'th' => l10n.languageThai,
  'tr' => l10n.languageTurkish,
  'uk' => l10n.languageUkrainian,
  'vi' => l10n.languageVietnamese,
  'zh-Hans' => l10n.languageChineseSimplified,
  'zh-Hant' => l10n.languageChineseTraditional,
  _ => tag,
};
