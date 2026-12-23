import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/mecab_tokens.dart';

// Ve's rules (Kim Ahlström's Ve, MIT; its IPADIC provider, which Jisho.org's
// sentence breakdown follows) grouping MeCab's tokens into the words a
// learner looks up: a verb with its endings and auxiliaries (食べ|られ|なかっ|た
// as 食べられなかった), a noun with the する it takes (勉強|し|て|いる as
// 勉強している), a na-adjective with its な, a noun with its suffix (東京|都),
// numbers together. Written anew in Dart from its rules (ADR 0012), with one
// change: に stays a word of its own, as Jisho.org shows it.

/// What a word is, as Ve names it.
enum VePos() {
  noun,
  properNoun,
  pronoun,
  adjective,
  adverb,
  determiner,
  postposition,
  verb,
  suffix,
  prefix,
  conjunction,
  interjection,
  number,
  symbol,
  other,
  unknown,
}

/// A word Ve's rules grouped MeCab's [tokens] into: what it is ([pos]),
/// and its dictionary form ([lemma]: the first token's, with what the
/// rules join on to it, 勉強する for 勉強している).
final class const VeWord({
  required final List<MecabToken> tokens,
  required final VePos pos,
  required final String lemma,
}) with Equatable {
  /// The word as it stands in the text.
  String get surface => [for (final token in tokens) token.surface].join();

  /// Where it starts in the text, in UTF-16 units.
  int get start => tokens.first.start;

  /// Where it ends in the text, in UTF-16 units.
  int get end => tokens.last.end;

  @override
  List<Object?> get props => [tokens, pos, lemma];
}

// IPADIC's names for parts of speech and conjugations.
const _noun = '名詞';
const _properNoun = '固有名詞';
const _pronoun = '代名詞';
const _adverbPossible = '副詞可能';
const _suruConnection = 'サ変接続';
const _naAdjectiveStem = '形容動詞語幹';
const _naiAdjectiveStem = 'ナイ形容詞語幹';
const _auxiliaryStem = '助動詞語幹';
const _dependent = '非自立';
const _special = '特殊';
const _number = '数';
const _suffix = '接尾';
const _personName = '人名';
const _conjunctive = '接続詞的';
const _verbDependent = '動詞非自立的';
const _prefix = '接頭詞';
const _auxiliary = '助動詞';
const _verb = '動詞';
const _adjective = '形容詞';
const _particle = '助詞';
const _conjunctionParticle = '接続助詞';
const _bindingParticle = '係助詞';
const _adverbialisation = '副詞化';
const _attributive = '連体化';
const _determiner = '連体詞';
const _conjunction = '接続詞';
const _adverb = '副詞';
const _symbol = '記号';
const _filler = 'フィラー';
const _interjection = '感動詞';
const _otherPos = 'その他';
const _suru = 'サ変・スル';
const _da = '特殊・ダ';
const _desu = '特殊・デス';
const _ta = '特殊・タ';
const _nai = '特殊・ナイ';
const _tai = '特殊・タイ';
const _masu = '特殊・マス';
const _nu = '特殊・ヌ';
const _unchanging = '不変化型';
const _beforeNoun = '体言接続';
const _imperativeI = '命令ｉ';

/// [tokens], MeCab's for a text, grouped into words by Ve's rules.
List<VeWord> veWords(List<MecabToken> tokens) {
  final words = <_Growing>[];
  for (var at = 0; at < tokens.length; at++) {
    final token = tokens[at];
    final following = at + 1 < tokens.length ? tokens[at + 1] : null;
    final previous = at > 0 ? tokens[at - 1] : null;
    VePos? pos;
    var eatNext = false;
    var eatLemma = true;
    var attachToPrevious = false;
    var alsoAttachToLemma = false;
    var updatePos = false;

    switch (token.pos) {
      case _noun:
        pos = VePos.noun;
        switch (token.pos2) {
          case _properNoun:
            pos = VePos.properNoun;
          case _pronoun:
            pos = VePos.pronoun;
          case _adverbPossible ||
              _suruConnection ||
              _naAdjectiveStem ||
              _naiAdjectiveStem:
            if (following == null) {
              break;
            }
            if (following.conjugationType == _suru) {
              // 勉強 + し: a verb.
              pos = VePos.verb;
              eatNext = true;
            } else if (following.conjugationType == _da) {
              // 静か + な: an adjective, the な its own.
              pos = VePos.adjective;
              if (following.conjugationForm == _beforeNoun) {
                eatNext = true;
                eatLemma = false;
              }
            } else if (following.conjugationType == _nai) {
              // 申し訳 + ない.
              pos = VePos.adjective;
              eatNext = true;
            } else if (following.pos == _particle && following.surface == 'に') {
              pos = VePos.adverb;
            }
          case _dependent || _special:
            if (following == null) {
              break;
            }
            switch (token.pos3) {
              case _adverbPossible:
                // ため + に.
                if (following.pos == _particle && following.surface == 'に') {
                  pos = VePos.adverb;
                  eatNext = true;
                }
              case _auxiliaryStem:
                if (following.conjugationType == _da) {
                  pos = VePos.verb;
                  if (following.conjugationForm == _beforeNoun) {
                    eatNext = true;
                  }
                } else if (following.pos == _particle &&
                    following.pos2 == _adverbialisation) {
                  pos = VePos.adverb;
                  eatNext = true;
                }
              case _naAdjectiveStem:
                pos = VePos.adjective;
                if (following.conjugationType == _da &&
                        following.conjugationForm == _beforeNoun ||
                    following.pos2 == _attributive) {
                  eatNext = true;
                }
            }
          case _number:
            pos = VePos.number;
            if (words.lastOrNull?.pos == VePos.number) {
              attachToPrevious = true;
              alsoAttachToLemma = true;
            }
          case _suffix:
            if (token.pos3 == _personName) {
              // さん, after a name: a word of its own.
              pos = VePos.suffix;
            } else {
              if (token.pos3 == _special && token.lemma == 'さ') {
                updatePos = true;
                pos = VePos.noun;
              } else {
                alsoAttachToLemma = true;
              }
              attachToPrevious = true;
            }
          case _conjunctive:
            pos = VePos.conjunction;
          case _verbDependent:
            pos = VePos.verb;
        }
      case _prefix:
        pos = VePos.prefix;
      case _auxiliary:
        pos = VePos.postposition;
        if (previous?.pos2 != _bindingParticle &&
            const {
              _ta,
              _nai,
              _tai,
              _masu,
              _nu,
            }.contains(token.conjugationType)) {
          attachToPrevious = true;
        } else if (token.conjugationType == _unchanging && token.lemma == 'ん') {
          attachToPrevious = true;
        } else if ((token.conjugationType == _da ||
                token.conjugationType == _desu) &&
            token.surface != 'な') {
          pos = VePos.verb;
        }
      case _verb:
        pos = VePos.verb;
        if (token.pos2 == _suffix ||
            token.pos2 == _dependent && token.conjugationForm != _imperativeI) {
          attachToPrevious = true;
        }
      case _adjective:
        pos = VePos.adjective;
      case _particle:
        pos = VePos.postposition;
        // て, で and ば join the verb before them; Ve also joins に, which
        // stays a word here.
        if (token.pos2 == _conjunctionParticle &&
            const {'て', 'で', 'ば'}.contains(token.surface)) {
          attachToPrevious = true;
        }
      case _determiner:
        pos = VePos.determiner;
      case _conjunction:
        pos = VePos.conjunction;
      case _adverb:
        pos = VePos.adverb;
      case _symbol:
        pos = VePos.symbol;
      case _filler || _interjection:
        pos = VePos.interjection;
      case _otherPos:
        pos = VePos.other;
    }

    if (attachToPrevious && words.isNotEmpty) {
      final last = words.last..tokens.add(token);
      if (alsoAttachToLemma) {
        last.lemma += token.lemma;
      }
      if (updatePos && pos != null) {
        last.pos = pos;
      }
      continue;
    }
    final word = _Growing(
      tokens: [token],
      pos: pos ?? VePos.unknown,
      lemma: token.lemma,
    );
    if (eatNext && following != null) {
      word.tokens.add(following);
      if (eatLemma) {
        word.lemma += following.lemma;
      }
      at++;
    }
    words.add(word);
  }
  return [
    for (final word in words)
      VeWord(tokens: word.tokens, pos: word.pos, lemma: word.lemma),
  ];
}

/// A word while its tokens are gathered.
final class _Growing({
  required final List<MecabToken> tokens,
  required var VePos pos,
  required var String lemma,
});
