import 'package:equatable/equatable.dart';

// The grammar codes a dictionary gives a word's senses (JMdict's entities:
// parts of speech, remarks, fields, dialects), each with a short form shown
// beside the glosses and a description for its tooltip. They are the
// dictionary's own English, as the glosses are, so they aren't translated.
// A code not listed here shows as itself.
//
// Japanese grammar terms in the descriptions use Hepburn with macrons for
// long vowels (keiyōshi, kenjōgo); terms without one carry none (fukushi,
// godan). Keep to it when adding codes.

/// A grammar code as it shows: a short form, and what it means.
final class const JmdictTag(
  /// The short form, shown beside the glosses.
  final String abbr,

  /// What it means, for the tooltip.
  final String full,
) with Equatable {
  @override
  List<Object?> get props => [abbr, full];
}

/// [code] as it shows; one not listed shows as itself.
JmdictTag jmdictTag(String code) => _tags[code] ?? JmdictTag(code, code);

const Map<String, JmdictTag> _tags = {
  // ── Parts of speech: nouns / pronouns ──────────────────────────────
  'n': JmdictTag('n', 'noun'),
  'n-adv': JmdictTag('n-adv', 'adverbial noun'),
  'n-pr': JmdictTag('n-pr', 'proper noun'),
  'n-pref': JmdictTag('n-pref', 'noun, used as a prefix'),
  'n-suf': JmdictTag('n-suf', 'noun, used as a suffix'),
  'n-t': JmdictTag('n-t', 'noun (temporal)'),
  'pn': JmdictTag('pron', 'pronoun'),
  'ctr': JmdictTag('counter', 'counter'),
  'num': JmdictTag('num', 'numeric'),

  // ── Parts of speech: adjectives / adverbs ──────────────────────────
  'adj-i': JmdictTag('i-adj', 'i-adjective (keiyōshi)'),
  'adj-ix': JmdictTag('i-adj (よい/いい)', 'i-adjective (yoi/ii class)'),
  'adj-na': JmdictTag('na-adj', 'na-adjective (keiyōdōshi)'),
  'adj-no': JmdictTag(
    'no-adj',
    "noun which takes the genitive case particle 'no'",
  ),
  'adj-pn': JmdictTag('pre-noun adj', 'pre-noun adjectival (rentaishi)'),
  'adj-t': JmdictTag('taru-adj', "'taru' adjective"),
  'adj-f': JmdictTag('pre-noun', 'noun or verb acting prenominally'),
  'adv': JmdictTag('adv', 'adverb (fukushi)'),
  'adv-to': JmdictTag('adv-と', "adverb taking the 'to' particle"),

  // ── Parts of speech: verbs ─────────────────────────────────────────
  'vt': JmdictTag('vt', 'transitive verb'),
  'vi': JmdictTag('vi', 'intransitive verb'),
  'v1': JmdictTag('Ichidan', 'Ichidan verb'),
  'v1-s': JmdictTag('Ichidan (くれる)', 'Ichidan verb (kureru special class)'),
  'v5u': JmdictTag('Godan -u', "Godan verb with 'u' ending"),
  'v5u-s': JmdictTag(
    'Godan -u (irr.)',
    "Godan verb with 'u' ending (special class)",
  ),
  'v5k': JmdictTag('Godan -ku', "Godan verb with 'ku' ending"),
  'v5k-s': JmdictTag('Godan -ku (行く)', 'Godan verb, iku/yuku special class'),
  'v5g': JmdictTag('Godan -gu', "Godan verb with 'gu' ending"),
  'v5s': JmdictTag('Godan -su', "Godan verb with 'su' ending"),
  'v5t': JmdictTag('Godan -tsu', "Godan verb with 'tsu' ending"),
  'v5n': JmdictTag('Godan -nu', "Godan verb with 'nu' ending"),
  'v5b': JmdictTag('Godan -bu', "Godan verb with 'bu' ending"),
  'v5m': JmdictTag('Godan -mu', "Godan verb with 'mu' ending"),
  'v5r': JmdictTag('Godan -ru', "Godan verb with 'ru' ending"),
  'v5r-i': JmdictTag(
    'Godan -ru (irr.)',
    "Godan verb with 'ru' ending (irregular)",
  ),
  'v5aru': JmdictTag('Godan -aru', 'Godan verb, -aru special class'),
  'vk': JmdictTag('くる verb', 'kuru verb (special class)'),
  'vs': JmdictTag('+する', 'noun or participle taking suru'),
  'vs-i': JmdictTag('する verb', 'suru verb (included)'),
  'vs-s': JmdictTag('する verb (special)', 'suru verb (special class)'),
  'vz': JmdictTag('Ichidan -zuru', 'Ichidan verb (zuru, alternative of -jiru)'),
  'vn': JmdictTag('Godan -nu (irr.)', 'irregular nu verb'),
  'vr': JmdictTag(
    'Godan -ru (irr.)',
    'irregular ru verb, plain form ends with -ri',
  ),
  'aux': JmdictTag('aux', 'auxiliary'),
  'aux-v': JmdictTag('aux verb', 'auxiliary verb'),
  'aux-adj': JmdictTag('aux adj', 'auxiliary adjective'),
  'cop': JmdictTag('copula', 'copula'),

  // ── Parts of speech: other ─────────────────────────────────────────
  'conj': JmdictTag('conj', 'conjunction'),
  'int': JmdictTag('int', 'interjection (kandōshi)'),
  'prt': JmdictTag('prt', 'particle'),
  'pref': JmdictTag('pref', 'prefix'),
  'suf': JmdictTag('suf', 'suffix'),
  'exp': JmdictTag('exp', 'expression (phrase, clause, etc.)'),
  'unc': JmdictTag('unclass', 'unclassified'),

  // ── Misc (usage / register notes) ──────────────────────────────────
  'uk': JmdictTag('kana', 'usually written using kana alone'),
  'abbr': JmdictTag('abbr', 'abbreviation'),
  'arch': JmdictTag('arch', 'archaic'),
  'obs': JmdictTag('obs', 'obsolete term'),
  'rare': JmdictTag('rare', 'rare term'),
  'col': JmdictTag('col', 'colloquial'),
  'sl': JmdictTag('sl', 'slang'),
  'net-sl': JmdictTag('net-sl', 'internet slang'),
  'vulg': JmdictTag('vulg', 'vulgar expression or word'),
  'derog': JmdictTag('derog', 'derogatory'),
  'fam': JmdictTag('fam', 'familiar language'),
  'hon': JmdictTag('hon', 'honorific or respectful (sonkeigo) language'),
  'hum': JmdictTag('hum', 'humble (kenjōgo) language'),
  'pol': JmdictTag('pol', 'polite (teineigo) language'),
  'pol-suf': JmdictTag('pol suf', 'polite suffix'),
  'chn': JmdictTag('child', "children's language"),
  'fem': JmdictTag('fem', 'female term, language, or name'),
  'male': JmdictTag('male', 'male term, language, or name'),
  'joc': JmdictTag('joc', 'jocular, humorous term'),
  'sens': JmdictTag('sens', 'sensitive'),
  'on-mim': JmdictTag('onomat', 'onomatopoeic or mimetic word'),
  'yoji': JmdictTag('yojijukugo', 'four-character idiom'),
  'proverb': JmdictTag('proverb', 'proverb'),
  'id': JmdictTag('idiom', 'idiomatic expression'),
  'quote': JmdictTag('quote', 'quotation'),

  // ── Field of application (domains) ─────────────────────────────────
  'med': JmdictTag('med', 'medicine'),
  'anat': JmdictTag('anat', 'anatomy'),
  'comp': JmdictTag('comp', 'computing'),
  'math': JmdictTag('math', 'mathematics'),
  'physics': JmdictTag('physics', 'physics'),
  'chem': JmdictTag('chem', 'chemistry'),
  'biol': JmdictTag('biol', 'biology'),
  'bot': JmdictTag('bot', 'botany'),
  'zool': JmdictTag('zool', 'zoology'),
  'astron': JmdictTag('astron', 'astronomy'),
  'geol': JmdictTag('geol', 'geology'),
  'ling': JmdictTag('ling', 'linguistics'),
  'law': JmdictTag('law', 'law'),
  'econ': JmdictTag('econ', 'economics'),
  'finc': JmdictTag('finance', 'finance'),
  'bus': JmdictTag('business', 'business'),
  'mil': JmdictTag('mil', 'military'),
  'music': JmdictTag('music', 'music'),
  'sports': JmdictTag('sports', 'sports'),
  'food': JmdictTag('food', 'food, cooking'),
  'archit': JmdictTag('archit', 'architecture'),
  'art': JmdictTag('art', 'art, aesthetics'),
  'Buddh': JmdictTag('Buddh', 'Buddhism'),
  'Shinto': JmdictTag('Shinto', 'Shinto'),
  'Christn': JmdictTag('Christ', 'Christianity'),
  'gramm': JmdictTag('gramm', 'grammar'),
  'physiol': JmdictTag('physiol', 'physiology'),
  'psych': JmdictTag('psych', 'psychology, psychiatry'),

  // ── Dialect ────────────────────────────────────────────────────────
  'ksb': JmdictTag('Kansai', 'Kansai-ben'),
  'ktb': JmdictTag('Kantou', 'Kantou-ben'),
  'kyb': JmdictTag('Kyoto', 'Kyoto-ben'),
  'osb': JmdictTag('Osaka', 'Osaka-ben'),
  'tsb': JmdictTag('Tosa', 'Tosa-ben'),
  'thb': JmdictTag('Touhoku', 'Touhoku-ben'),
  'tsug': JmdictTag('Tsugaru', 'Tsugaru-ben'),
  'kyu': JmdictTag('Kyuushuu', 'Kyuushuu-ben'),
  'rkb': JmdictTag('Ryuukyuu', 'Ryuukyuu-ben'),
  'nab': JmdictTag('Nagano', 'Nagano-ben'),
  'hob': JmdictTag('Hokkaido', 'Hokkaido-ben'),

  // ── Bilingual-dictionary parts of speech (English, Greek) ──────────
  // The non-JMdict catalogs tag a sense with the part of speech spelled
  // out (`noun`, not `n`), so without these an English or Greek card
  // annotates itself with the word "noun" and a tooltip repeating it —
  // the fallback working as designed, but conspicuously wordier than the
  // Japanese cards beside it. Abbreviating them here is what puts the two
  // on the same footing; the full form still carries the tooltip.
  //
  // Keys are the codes the seeders emit, so they sit in the same
  // namespace as the JMdict ones. No collision: JMdict spells every code
  // short (`n`, `adj-i`, `vs`), these are the long words.
  'noun': JmdictTag('n', 'noun'),
  'verb': JmdictTag('v', 'verb'),
  'adjective': JmdictTag('adj', 'adjective'),
  'adverb': JmdictTag('adv', 'adverb'),
  'pronoun': JmdictTag('pron', 'pronoun'),
  'preposition': JmdictTag('prep', 'preposition'),
  'conjunction': JmdictTag('conj', 'conjunction'),
  'interjection': JmdictTag('int', 'interjection'),
  'particle': JmdictTag('part', 'particle'),
  'phrase': JmdictTag('phrase', 'phrase, expression'),
  'compound': JmdictTag('comp', 'compound'),
};
