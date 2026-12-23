/// What a Japanese form is, as conjugation goes: a word as a dictionary
/// lists it (a verb of a class, an adjective, a noun taking する), or a stem
/// or form that only leads to one.
enum JapaneseForm() {
  /// An ichidan verb (`食べる`): JMdict's `v1`.
  ichidan,

  /// A godan verb (`読む`): JMdict's `v5…`.
  godan,

  /// する: JMdict's `vs-i`.
  suru,

  /// 来る: JMdict's `vk`.
  kuru,

  /// An i-adjective (`早い`, `ない` after a verb): JMdict's `adj-i`.
  adjective,

  /// A noun that takes する (`勉強`): JMdict's `vs`.
  suruNoun,

  /// The te-form (`読んで`).
  te,

  /// The past (`読んだ`).
  past,

  /// The stem ます and たい follow (`読み`).
  masuStem,

  /// The stem ない, passives and causatives follow (`読ま`).
  negativeStem;

  /// Whether a dictionary entry with these parts of speech (JMdict's codes)
  /// can be this form's word; a stem or form leading on is none.
  bool fits(Iterable<String> partsOfSpeech) => partsOfSpeech.any(
    (pos) => switch (this) {
      // 来る's forms built on ichidan endings (来れる) count as its own.
      ichidan => pos == 'v1' || pos == 'v1-s' || pos == 'vk',
      godan => pos.startsWith('v5'),
      suru => pos == 'vs-i' || pos == 'vs-s',
      kuru => pos == 'vk',
      adjective => pos == 'adj-i' || pos == 'adj-ix',
      suruNoun => pos == 'vs' || pos == 'vs-s',
      te || past || masuStem || negativeStem => false,
    },
  );
}

/// A form [text] may be the conjugation of: the word as a dictionary lists
/// it, what kind of word it must then be ([form]), and how it got there
/// (`['negative', 'past']`, the last step first; going from a stem to its
/// word isn't one). Without [form], the text as it stands, which any word
/// may be.
final class const Deinflection({
  required final String text,
  required final JapaneseForm? form,
  final List<String> steps = const [],
}) {
  /// Whether an entry with these parts of speech can be what [text] names.
  bool fits(Iterable<String> partsOfSpeech) =>
      form?.fits(partsOfSpeech) ?? true;
}

/// The words [text] may be a conjugation of, [text] itself first: each
/// rule's ending taken off and the word's put back, again and again (`食べ
/// られなかった` → `食べられない` → `食べられる` → `食べる`), as long as what
/// comes out is a form the next rule may follow. Only what ends as a
/// dictionary's word is kept.
List<Deinflection> deinflect(String text) {
  final found = <Deinflection>[Deinflection(text: text, form: null)];
  final seen = <(String, JapaneseForm?)>{(text, null)};
  for (var at = 0; at < found.length && found.length < 200; at++) {
    final current = found[at];
    if (current.steps.length >= 8) {
      continue;
    }
    for (final rule in _rules) {
      if (!current.text.endsWith(rule.ending) ||
          current.text.length == rule.ending.length && rule.base.isEmpty) {
        continue;
      }
      // The text as it stands may be any form; what a rule made, only the
      // form it made.
      if (current.form != null && !rule.from.contains(current.form)) {
        continue;
      }
      final next =
          current.text.substring(0, current.text.length - rule.ending.length) +
          rule.base;
      if (next.isEmpty || !seen.add((next, rule.to))) {
        continue;
      }
      found.add(
        Deinflection(
          text: next,
          form: rule.to,
          steps: [if (rule.step.isNotEmpty) rule.step, ...current.steps],
        ),
      );
    }
  }
  return [
    for (final each in found)
      if (each.steps.isEmpty || !_inner.contains(each.form)) each,
  ];
}

/// Forms that only lead to a word: never one a dictionary lists.
const _inner = {
  JapaneseForm.te,
  JapaneseForm.past,
  JapaneseForm.masuStem,
  JapaneseForm.negativeStem,
};

/// A rule of conjugation, backwards: text ending in `ending`, of one of the
/// forms `from` (any form for the text as it stands), is `base` in place of
/// it, of the form `to`; `step` names it.
typedef _Rule = ({
  String ending,
  String base,
  Set<JapaneseForm> from,
  JapaneseForm to,
  String step,
});

const _ichidan = JapaneseForm.ichidan;
const _godan = JapaneseForm.godan;
const _adjective = JapaneseForm.adjective;
const _te = JapaneseForm.te;
const _past = JapaneseForm.past;
const _masu = JapaneseForm.masuStem;
const _negative = JapaneseForm.negativeStem;

/// Any form a word can end a phrase in: a verb, an adjective.
const _words = {_ichidan, _godan, JapaneseForm.suru, JapaneseForm.kuru};

/// A godan verb's endings by row: the dictionary form's, then the a-, i-,
/// e- and o-rows' (う's a-row is わ).
const _godanRows = [
  ('う', 'わ', 'い', 'え', 'お'),
  ('く', 'か', 'き', 'け', 'こ'),
  ('ぐ', 'が', 'ぎ', 'げ', 'ご'),
  ('す', 'さ', 'し', 'せ', 'そ'),
  ('つ', 'た', 'ち', 'て', 'と'),
  ('ぬ', 'な', 'に', 'ね', 'の'),
  ('ぶ', 'ば', 'び', 'べ', 'ぼ'),
  ('む', 'ま', 'み', 'め', 'も'),
  ('る', 'ら', 'り', 'れ', 'ろ'),
];

/// A godan verb's te-form and past by its ending: `読む` → `読んで`, `読んだ`.
const _godanTe = [
  ('う', 'って', 'った'),
  ('つ', 'って', 'った'),
  ('る', 'って', 'った'),
  ('く', 'いて', 'いた'),
  ('ぐ', 'いで', 'いだ'),
  ('す', 'して', 'した'),
  ('ぬ', 'んで', 'んだ'),
  ('ぶ', 'んで', 'んだ'),
  ('む', 'んで', 'んだ'),
];

_Rule _rule(
  String ending,
  String base,
  Set<JapaneseForm> from,
  JapaneseForm to,
  String step,
) => (ending: ending, base: base, from: from, to: to, step: step);

final List<_Rule> _rules = [
  // Polite: the masu-stem and what follows it.
  for (final (ending, step) in [
    ('ます', 'polite'),
    ('ません', 'polite negative'),
    ('ませんでした', 'polite past negative'),
    ('ましょう', 'polite volitional'),
    ('まして', 'polite te-form'),
    ('ながら', 'while'),
    ('なさい', 'imperative'),
  ])
    _rule(ending, '', {_masu}, _masu, step),
  _rule('ました', '', {_past}, _masu, 'polite past'),
  _rule('たい', '', {_adjective}, _masu, 'want to'),
  _rule('すぎる', '', {_ichidan}, _masu, 'too much'),
  _rule('そう', '', {_masu}, _masu, 'looks like'),
  // The stems back to the word.
  _rule('', 'る', {_masu, _negative}, _ichidan, ''),
  for (final (base, _, i, _, _) in _godanRows)
    _rule(i, base, {_masu}, _godan, ''),
  for (final (base, a, _, _, _) in _godanRows)
    _rule(a, base, {_negative}, _godan, ''),
  _rule('し', 'する', {_masu, _negative}, JapaneseForm.suru, ''),
  _rule('き', 'くる', {_masu}, JapaneseForm.kuru, ''),
  _rule('こ', 'くる', {_negative}, JapaneseForm.kuru, ''),
  _rule('来', '来る', {_masu, _negative}, JapaneseForm.kuru, ''),
  // The negative and what is built on the negative stem.
  _rule('ない', '', {_adjective}, _negative, 'negative'),
  _rule('ず', '', {_negative}, _negative, 'negative'),
  _rule('ずに', '', {_negative}, _negative, 'without'),
  _rule('ないで', 'ない', {_te}, _adjective, 'te-form'),
  _rule('れる', '', {_ichidan}, _negative, 'passive'),
  _rule('られる', '', {_ichidan}, _negative, 'passive or potential'),
  _rule('せる', '', {_ichidan}, _negative, 'causative'),
  _rule('させる', '', {_ichidan}, _negative, 'causative'),
  // The te-form and the past.
  _rule('て', 'る', {_te}, _ichidan, 'te-form'),
  _rule('た', 'る', {_past}, _ichidan, 'past'),
  for (final (base, te, past) in _godanTe) ...[
    _rule(te, base, {_te}, _godan, 'te-form'),
    _rule(past, base, {_past}, _godan, 'past'),
  ],
  _rule('行って', '行く', {_te}, _godan, 'te-form'),
  _rule('行った', '行く', {_past}, _godan, 'past'),
  _rule('いって', 'いく', {_te}, _godan, 'te-form'),
  _rule('いった', 'いく', {_past}, _godan, 'past'),
  _rule('して', 'する', {_te}, JapaneseForm.suru, 'te-form'),
  _rule('した', 'する', {_past}, JapaneseForm.suru, 'past'),
  _rule('きて', 'くる', {_te}, JapaneseForm.kuru, 'te-form'),
  _rule('きた', 'くる', {_past}, JapaneseForm.kuru, 'past'),
  _rule('来て', '来る', {_te}, JapaneseForm.kuru, 'te-form'),
  _rule('来た', '来る', {_past}, JapaneseForm.kuru, 'past'),
  _rule('たら', 'た', {_past}, _past, 'conditional'),
  _rule('だら', 'だ', {_past}, _past, 'conditional'),
  _rule('たり', 'た', {_past}, _past, 'listing'),
  _rule('だり', 'だ', {_past}, _past, 'listing'),
  _rule('ても', 'て', {_te}, _te, 'even if'),
  _rule('でも', 'で', {_te}, _te, 'even if'),
  // What follows the te-form, as verbs of their own.
  _rule('ている', 'て', {_ichidan}, _te, 'progressive'),
  _rule('でいる', 'で', {_ichidan}, _te, 'progressive'),
  _rule('てる', 'て', {_ichidan}, _te, 'progressive'),
  _rule('でる', 'で', {_ichidan}, _te, 'progressive'),
  _rule('ていく', 'て', {_godan}, _te, 'going on'),
  _rule('でいく', 'で', {_godan}, _te, 'going on'),
  _rule('てくる', 'て', {JapaneseForm.kuru}, _te, 'coming to'),
  _rule('でくる', 'で', {JapaneseForm.kuru}, _te, 'coming to'),
  _rule('ておく', 'て', {_godan}, _te, 'in advance'),
  _rule('でおく', 'で', {_godan}, _te, 'in advance'),
  _rule('とく', 'て', {_godan}, _te, 'in advance'),
  _rule('どく', 'で', {_godan}, _te, 'in advance'),
  _rule('てある', 'て', {_godan}, _te, 'done'),
  _rule('てしまう', 'て', {_godan}, _te, 'completely'),
  _rule('でしまう', 'で', {_godan}, _te, 'completely'),
  _rule('ちゃう', 'て', {_godan}, _te, 'completely'),
  _rule('じゃう', 'で', {_godan}, _te, 'completely'),
  // The potential of a godan verb is an ichidan verb: 読める.
  for (final (base, _, _, e, _) in _godanRows)
    _rule('$eる', base, {_ichidan}, _godan, 'potential'),
  // Volitional, imperative and conditional.
  _rule('よう', 'る', _words, _ichidan, 'volitional'),
  for (final (base, _, _, _, o) in _godanRows)
    _rule('$oう', base, _words, _godan, 'volitional'),
  _rule('しよう', 'する', _words, JapaneseForm.suru, 'volitional'),
  _rule('こよう', 'くる', _words, JapaneseForm.kuru, 'volitional'),
  _rule('ろ', 'る', _words, _ichidan, 'imperative'),
  for (final (base, _, _, e, _) in _godanRows)
    _rule(e, base, _words, _godan, 'imperative'),
  _rule('しろ', 'する', _words, JapaneseForm.suru, 'imperative'),
  _rule('こい', 'くる', _words, JapaneseForm.kuru, 'imperative'),
  _rule('れば', 'る', _words, _ichidan, 'conditional'),
  for (final (base, _, _, e, _) in _godanRows)
    _rule('$eば', base, _words, _godan, 'conditional'),
  _rule('すれば', 'する', _words, JapaneseForm.suru, 'conditional'),
  _rule('くれば', 'くる', _words, JapaneseForm.kuru, 'conditional'),
  // する after a noun: 勉強する.
  _rule('する', '', {JapaneseForm.suru}, JapaneseForm.suruNoun, 'suru verb'),
  // Adjectives.
  _rule('く', 'い', {_adjective}, _adjective, 'adverb'),
  _rule('くて', 'い', {_adjective}, _adjective, 'te-form'),
  _rule('かった', 'い', {_adjective}, _adjective, 'past'),
  _rule('くない', 'い', {_adjective}, _adjective, 'negative'),
  _rule('ければ', 'い', {_adjective}, _adjective, 'conditional'),
  _rule('かったら', 'い', {_adjective}, _adjective, 'conditional'),
  _rule('さ', 'い', {_adjective}, _adjective, 'noun'),
  _rule('そう', 'い', {_adjective}, _adjective, 'looks like'),
  _rule('すぎる', 'い', {_ichidan}, _adjective, 'too'),
];
