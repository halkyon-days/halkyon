# Fonts

The package brings Halkyon's font with it and never fetches any: text looks the
same on every device, whatever fonts it has.

| File | Font | Source | Licence |
|---|---|---|---|
| `NotoSans-Variable.ttf`, `NotoSans-Italic-Variable.ttf` | Noto Sans (Latin, Greek incl. polytonic, Cyrillic), every weight | [notofonts/latin-greek-cyrillic](https://github.com/notofonts/latin-greek-cyrillic) release NotoSans-v2.015, `unhinted/slim-variable-ttf` | SIL Open Font License 1.1, `OFL-NotoSans.txt` |
| `JetBrainsMono-Variable.ttf` | JetBrains Mono (Latin, Greek, Cyrillic), every weight | [JetBrains/JetBrainsMono](https://github.com/JetBrains/JetBrainsMono) release v2.304, `fonts/variable/JetBrainsMono[wght].ttf` | SIL Open Font License 1.1, `OFL-JetBrainsMono.txt` |

The files are renamed only; their glyphs are unchanged. `registerFontLicenses()`
adds the licence to an app's licence list.

Lucide's icons come with `lucide_icons_flutter`, whose licence file is its own MIT one
alone, so `LICENSE-Lucide.txt` is here: Lucide's ISC licence, verbatim from lucide-static
1.50.0, which `registerFontLicenses()` adds too.

The fonts for Chinese, Japanese and Korean (Noto Sans JP, SC, TC, KR; some
42 MB) are not here: each app bundles those it needs under those family names,
with their licence, and the theme names them as the fallback
(`lib/src/theme/app_fonts.dart`).
