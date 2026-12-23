// What the module's pages on the web share (profile pages, the privacy page,
// the pages of links to join a shared space): the language a visitor reads,
// and the look.

/// Whether German comes before English in [acceptLanguage], an
/// `Accept-Language` header; English otherwise.
bool prefersGerman(String? acceptLanguage) {
  final languages = [
    for (final part in (acceptLanguage ?? '').split(','))
      if (part.trim().isNotEmpty)
        (
          language: part.split(';').first.trim().split('-').first.toLowerCase(),
          weight: switch (RegExp(r';\s*q=([0-9.]+)').firstMatch(part)) {
            final match? => double.tryParse(match[1]!) ?? 0,
            null => 1.0,
          },
        ),
  ]..sort((a, b) => b.weight.compareTo(a.weight));
  return languages
          .where((each) => each.language == 'de' || each.language == 'en')
          .firstOrNull
          ?.language ==
      'de';
}

/// The pages' look: the brand's cobalt, light and dark as the system is.
const pageStyle =
    ':root{color-scheme:light dark;--ink:#1b1b1f;--muted:#5d5e66;'
    '--paper:#fbf8fd;--accent:#273eb2}'
    '@media (prefers-color-scheme:dark){:root{--ink:#e4e1e6;--muted:#c6c5d0;'
    '--paper:#131316;--accent:#b9c3ff}}'
    'body{margin:0;background:var(--paper);color:var(--ink);'
    'font:16px/1.5 system-ui,sans-serif}'
    'main{max-width:36rem;margin:0 auto;padding:3rem 1rem}'
    '.avatar{border-radius:50%}h1{margin:.5rem 0 0;font-size:1.75rem}'
    '.address,.app{color:var(--muted)}.address{margin:0 0 1rem}'
    '.links{padding:0;list-style:none}.links li{margin:.25rem 0}'
    'a{color:var(--accent)}.verified{color:var(--muted);font-size:.875rem}'
    '.app{margin-top:2rem;font-size:.875rem}'
    '.project{margin-top:2rem;color:var(--muted);font-size:.75rem}';

/// The line at the foot of every page: the project every app is part of
/// (Halkyon Days' ADR 0045, D1), a name never translated.
String projectFoot({required bool german}) =>
    '<p class="project">${german ? 'Teil von' : 'Part of'} Halkyon Days</p>';
