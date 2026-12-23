import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The font of every Halkyon app, the same on every device: Noto Sans, for
/// Latin, Greek (polytonic too) and Cyrillic. Bundled with this package,
/// never fetched, so text looks alike everywhere and needs nothing the
/// device may lack; an app finds a package's font by this name.
const appFontFamily = 'packages/halkyone_ui/Noto Sans';

/// The font of code in every Halkyon app: JetBrains Mono, its ligatures kept
/// (`=>` drawn as one sign), for Latin, Greek and Cyrillic, bundled likewise
/// (Halkyon's ADR 0062, D5), as a browser has no fonts of the device's to take
/// a monospaced one from.
const appMonoFontFamily = 'packages/halkyone_ui/JetBrains Mono';

/// The fonts for Chinese, Japanese and Korean, which fill in where
/// [appFontFamily] has no glyph. They take some 42 MB, so each app bundles
/// those it needs itself, declaring them under exactly these family names
/// (an app's own fonts take no `packages/` prefix); a name no font answers
/// to falls through to the device's own fonts.
///
/// They share most Han characters but draw them differently, and the first
/// in a list that has a character draws it: so Japanese comes first unless
/// the text's language asks for another ([appFontFallbackFor]). The scripts
/// none of them covers (Arabic, Hebrew, Thai, …) come from the device's own
/// fonts.
const _japanese = 'Noto Sans JP';
const _simplifiedChinese = 'Noto Sans SC';
const _traditionalChinese = 'Noto Sans TC';
const _korean = 'Noto Sans KR';

/// What fills in where [appFontFamily] has no glyph, with no language
/// given: Japanese shapes first, then Chinese and Korean (Hangul only the
/// Korean font has).
const appFontFallback = [
  _japanese,
  _simplifiedChinese,
  _traditionalChinese,
  _korean,
];

/// [appFontFallback] for text in [language], a BCP 47 tag: its own font
/// first when it is Chinese, Japanese or Korean, so that the Han characters
/// it shares with the others take its shapes; for any other language, or
/// none, [appFontFallback].
List<String> appFontFallbackFor(String? language) {
  final first = _ownFont(language);
  return switch (first) {
    null => appFontFallback,
    final first => [first, ...appFontFallback.where((font) => font != first)],
  };
}

/// Whether [language] (a BCP 47 tag) has a font of its own among the CJK
/// fonts: Chinese, Japanese and Korean, whose Han characters each draw in
/// their own shapes.
bool hasOwnFont(String? language) => _ownFont(language) != null;

String? _ownFont(String? language) {
  final parts = (language ?? '').toLowerCase().split('-');
  return switch (parts.first) {
    'ja' => _japanese,
    'ko' => _korean,
    // Traditional characters by their script (`zh-Hant`) or a region that
    // writes them (Taiwan, Hong Kong, Macau).
    'zh' when const ['hant', 'tw', 'hk', 'mo'].any(parts.contains) =>
      _traditionalChinese,
    'zh' => _simplifiedChinese,
    _ => null,
  };
}

/// Adds the licences of the fonts bundled here to the app's licence list,
/// beside the packages' own: Noto Sans's, JetBrains Mono's and the reading
/// typefaces' (ADR 0060), as the SIL Open Font License asks that each travels with its
/// font, and Lucide's, as its ISC licence asks, whose icons every app draws
/// and whose package, `lucide_icons_flutter`, carries its own notice alone
/// (ADR 0031, D15). An app bundling the CJK fonts adds their licence itself.
void registerFontLicenses() => LicenseRegistry.addLicense(() async* {
  for (final (name, file) in const [
    ('Noto Sans', 'OFL-NotoSans.txt'),
    ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
    ('OpenDyslexic', 'OFL-OpenDyslexic.txt'),
    ('Atkinson Hyperlegible', 'OFL-AtkinsonHyperlegible.txt'),
    ('Lucide', 'LICENSE-Lucide.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks(
      [name],
      await rootBundle.loadString('packages/halkyone_ui/assets/fonts/$file'),
    );
  }
});
