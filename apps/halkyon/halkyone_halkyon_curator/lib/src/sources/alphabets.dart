import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/fold.dart';

/// The Hangul letters (jamo) in the order Korean schools teach them: the
/// fourteen consonants, the five doubled, the ten vowels and the eleven
/// made of them; each with its sound in the Revised Romanization (where it
/// opens a syllable, then where it closes one), and a consonant's name.
const _jamo = [
  ('ㄱ', 'g, k', '기역'),
  ('ㄴ', 'n', '니은'),
  ('ㄷ', 'd, t', '디귿'),
  ('ㄹ', 'r, l', '리을'),
  ('ㅁ', 'm', '미음'),
  ('ㅂ', 'b, p', '비읍'),
  ('ㅅ', 's, t', '시옷'),
  ('ㅇ', '–, ng', '이응'),
  ('ㅈ', 'j, t', '지읒'),
  ('ㅊ', 'ch, t', '치읓'),
  ('ㅋ', 'k', '키읔'),
  ('ㅌ', 't', '티읕'),
  ('ㅍ', 'p', '피읖'),
  ('ㅎ', 'h, t', '히읗'),
  ('ㄲ', 'kk, k', '쌍기역'),
  ('ㄸ', 'tt', '쌍디귿'),
  ('ㅃ', 'pp', '쌍비읍'),
  ('ㅆ', 'ss, t', '쌍시옷'),
  ('ㅉ', 'jj', '쌍지읒'),
  ('ㅏ', 'a', '아'),
  ('ㅑ', 'ya', '야'),
  ('ㅓ', 'eo', '어'),
  ('ㅕ', 'yeo', '여'),
  ('ㅗ', 'o', '오'),
  ('ㅛ', 'yo', '요'),
  ('ㅜ', 'u', '우'),
  ('ㅠ', 'yu', '유'),
  ('ㅡ', 'eu', '으'),
  ('ㅣ', 'i', '이'),
  ('ㅐ', 'ae', '애'),
  ('ㅒ', 'yae', '얘'),
  ('ㅔ', 'e', '에'),
  ('ㅖ', 'ye', '예'),
  ('ㅘ', 'wa', '와'),
  ('ㅙ', 'wae', '왜'),
  ('ㅚ', 'oe', '외'),
  ('ㅝ', 'wo', '워'),
  ('ㅞ', 'we', '웨'),
  ('ㅟ', 'wi', '위'),
  ('ㅢ', 'ui', '의'),
];

/// The Hangul letters as entries of the Korean characters' dictionary, as
/// the kana are of the Japanese one: each with its sound (`romaji`, so a
/// card made of it is studied as a kana's is) and its name, found by
/// either, labelled `hangul` and ranked before every Hanja, in the order
/// schools teach them.
List<DictionaryEntry> hangulEntries() => [
  for (final (place, (letter, sound, name)) in _jamo.indexed)
    DictionaryEntry(
      id: letter,
      headword: letter,
      reading: null,
      labels: const ['hangul'],
      rank: place,
      keys: {
        letter,
        name,
        for (final part in sound.split(', '))
          if (part != '–') part,
      }.toList(),
      entry: {'romaji': sound, 'script': 'hangul', 'name': name},
    ),
];

/// The Greek alphabet in its order: each small letter with its capital
/// (and final sigma), its Greek and English names, its transliteration
/// (ELOT 743, as Greece's passports write names) and its sound in Modern
/// Greek (IPA; γ and χ are softer before e and i sounds).
const _greek = [
  ('α', 'Α', 'άλφα', 'alpha', 'a', 'a'),
  ('β', 'Β', 'βήτα', 'beta', 'v', 'v'),
  ('γ', 'Γ', 'γάμμα', 'gamma', 'g', 'ɣ, ʝ'),
  ('δ', 'Δ', 'δέλτα', 'delta', 'd', 'ð'),
  ('ε', 'Ε', 'έψιλον', 'epsilon', 'e', 'e'),
  ('ζ', 'Ζ', 'ζήτα', 'zeta', 'z', 'z'),
  ('η', 'Η', 'ήτα', 'eta', 'i', 'i'),
  ('θ', 'Θ', 'θήτα', 'theta', 'th', 'θ'),
  ('ι', 'Ι', 'γιώτα', 'iota', 'i', 'i'),
  ('κ', 'Κ', 'κάπα', 'kappa', 'k', 'k, c'),
  ('λ', 'Λ', 'λάμδα', 'lambda', 'l', 'l'),
  ('μ', 'Μ', 'μι', 'mu', 'm', 'm'),
  ('ν', 'Ν', 'νι', 'nu', 'n', 'n'),
  ('ξ', 'Ξ', 'ξι', 'xi', 'x', 'ks'),
  ('ο', 'Ο', 'όμικρον', 'omicron', 'o', 'o'),
  ('π', 'Π', 'πι', 'pi', 'p', 'p'),
  ('ρ', 'Ρ', 'ρο', 'rho', 'r', 'r'),
  ('σ', 'Σ', 'σίγμα', 'sigma', 's', 's'),
  ('τ', 'Τ', 'ταυ', 'tau', 't', 't'),
  ('υ', 'Υ', 'ύψιλον', 'upsilon', 'y', 'i'),
  ('φ', 'Φ', 'φι', 'phi', 'f', 'f'),
  ('χ', 'Χ', 'χι', 'chi', 'ch', 'x, ç'),
  ('ψ', 'Ψ', 'ψι', 'psi', 'ps', 'ps'),
  ('ω', 'Ω', 'ωμέγα', 'omega', 'o', 'o'),
];

/// Who wrote the alphabets down: facts of the scripts, the curator's own.
const alphabetCredit = Credit(
  name: 'Alphabets (Hangul, Greek)',
  by: 'Halkyon Days contributors',
  license: 'CC0-1.0',
  url: 'https://code.halkyon.app/halkyon-days/halkyon',
);

/// The name of the dictionary file of the Greek alphabet.
const greekAlphabetFileName = 'greek-alphabet-en.jsonl.gz';

/// The Greek alphabet as the lines of a dictionary file of Greek
/// characters: each letter with its capital (`Α α`; sigma with its final
/// form, `Σ σ ς`), its transliteration (`romaji`, so a card made of it is
/// studied as a kana's is), its names and its sound, found by any of them
/// and labelled `greek`, in the alphabet's order.
Iterable<String> greekAlphabet() sync* {
  yield headerLine(
    const DictionaryHeader(
      source: 'greek-alphabet',
      kind: DictionaryKind.characters,
      sourceVersion: '1',
      language: 'el',
      glossLanguage: 'en',
      license: 'CC0-1.0',
      credits: [alphabetCredit],
    ),
  );
  for (final (place, (small, capital, name, english, latin, sound))
      in _greek.indexed) {
    final forms = [capital, small, if (small == 'σ') 'ς'];
    yield entryLine(
      DictionaryEntry(
        id: small,
        headword: forms.join(' '),
        reading: null,
        labels: const ['greek'],
        rank: place,
        keys: {...forms, name, withoutAccents(name), english, latin}.toList(),
        entry: {
          'romaji': latin,
          'script': 'greek',
          'name': name,
          'englishName': english,
          'sound': sound,
        },
      ),
    );
  }
}
