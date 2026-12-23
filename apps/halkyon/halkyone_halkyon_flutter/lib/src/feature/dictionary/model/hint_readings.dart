import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby_marks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/furigana.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/pinyin_ruby.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

// Readings for hints written before cards took them from the dictionary
// (the developer's, 17 Nov 2026: Add readings to hints, once per
// studyset): a sentence Tatoeba transcribed takes Tatoeba's readings, any
// other the readings of the dictionary's words over its kanji or hanzi;
// both marked as no one reviewed them.

/// The readings a studyset's hints take: furigana over Japanese, pinyin
/// over Chinese (Taiwan's too: the dictionaries hold no zhuyin).
enum HintReadingsLanguage() {
  japanese,
  chinese;

  /// The language of [languages] whose hints take readings, the front's
  /// first, with its tag; null when neither is Japanese or Chinese.
  static ({HintReadingsLanguage language, String tag})? of(
    StudysetLanguages languages,
  ) {
    for (final tag in [languages.front, languages.back]) {
      switch (tag?.split('-').first.toLowerCase()) {
        case 'ja':
          return (language: japanese, tag: tag!);
        case 'zh':
          return (language: chinese, tag: tag!);
      }
    }
    return null;
  }
}

/// The text of each paragraph of [hint] that takes readings: one holding a
/// kanji or hanzi, written as text alone (no formula or other mark that
/// isn't text). None for a hint with readings already, so running twice
/// adds nothing.
List<String> hintSentences(RichContent hint) {
  if (hasReadings(hint)) {
    return const [];
  }
  return [
    for (final block in _blocksOf(hint.editorJson['document']))
      if (_textOf(block) case final text? when hasHanCharacter(text)) text,
  ];
}

/// The readings Tatoeba transcribed for [sentence], from the example of
/// one of [words] whose sentence is the same, whitespace aside (wherever
/// it stands); null when
/// none is, or that one has no readings. Each reading where it falls in
/// [sentence] as written.
List<ExampleRuby>? tatoebaRuby(
  String sentence,
  Iterable<DictionaryWord> words,
) {
  final wanted = _normal(sentence);
  for (final word in words) {
    for (final example in word.examples) {
      if (example.ruby.isNotEmpty && _normal(example.sentence) == wanted) {
        return _moved(example.ruby, example.sentence, sentence);
      }
    }
  }
  return null;
}

/// Readings over [parts], a sentence cut into the dictionary's words: over
/// each word's kanji its reading as furigana gives it, the okurigana left
/// bare ([language] Japanese), or over each hanzi its syllable of pinyin
/// (Chinese); each word read as the first of its entries that fits how it
/// is written. Words without kanji or hanzi, and text no word is, take
/// none.
List<ExampleRuby> automaticRuby(
  List<SentencePart> parts,
  HintReadingsLanguage language,
) {
  final ruby = <ExampleRuby>[];
  for (final part in parts) {
    if (!part.isWord || !hasHanCharacter(part.text)) {
      continue;
    }
    for (final entry in part.entries) {
      final pieces = switch (language) {
        HintReadingsLanguage.japanese => furigana(
          part.text,
          entry.headword,
          entry.reading,
        ),
        HintReadingsLanguage.chinese => pinyinRuby(part.text, entry.reading),
      };
      final read = <ExampleRuby>[];
      var at = part.start;
      for (final piece in pieces) {
        if (piece.reading case final reading?
            when reading.trim().isNotEmpty && hasHanCharacter(piece.text)) {
          read.add((
            start: at,
            end: at + piece.text.length,
            reading: reading.trim(),
          ));
        }
        at += piece.text.length;
      }
      if (read.isNotEmpty) {
        ruby.addAll(read);
        break;
      }
    }
  }
  return ruby;
}

/// [hint] with [readings] over its paragraphs, by each paragraph's text
/// ([hintSentences]), each paragraph given some marked as no one reviewed
/// them ([rubyUnreviewedKey]); the rest as it was.
RichContent hintWithReadings(
  RichContent hint,
  Map<String, List<ExampleRuby>> readings,
) {
  Object? rebuilt(Object? node) {
    if (node is! Map) {
      return node;
    }
    final copy = <String, Object?>{
      for (final MapEntry(:key, :value) in node.entries) key as String: value,
    };
    if (_textOf(node) case final text?) {
      if (readings[text] case final ruby? when ruby.isNotEmpty) {
        final data = node['data']! as Map;
        copy['data'] = <String, Object?>{
          for (final MapEntry(:key, :value) in data.entries)
            key as String: value,
          'delta': _withRuby(data['delta']! as List, ruby),
          rubyUnreviewedKey: true,
        };
      }
    }
    if (node['children'] case final List<Object?> children) {
      copy['children'] = [for (final child in children) rebuilt(child)];
    }
    return copy;
  }

  return RichContent({
    for (final MapEntry(:key, :value) in hint.editorJson.entries)
      key: key == 'document' ? rebuilt(value) : value,
  }, formatVersion: hint.formatVersion);
}

/// [node] and the blocks within it.
Iterable<Map<Object?, Object?>> _blocksOf(Object? node) sync* {
  if (node is! Map) {
    return;
  }
  yield node;
  for (final child in node['children'] as List? ?? const []) {
    yield* _blocksOf(child);
  }
}

/// The text of [block]'s line, when it has one written as text alone.
String? _textOf(Map<Object?, Object?> block) {
  if (block['data'] case {'delta': final List<Object?> delta}) {
    final text = StringBuffer();
    for (final op in delta) {
      if (op case {'insert': final String insert}) {
        text.write(insert);
      } else {
        return null;
      }
    }
    return text.toString();
  }
  return null;
}

/// [delta] with [ruby] over it: each insert cut where a reading starts or
/// ends, the pieces under one taking it beside their own attributes.
List<Object?> _withRuby(List<Object?> delta, List<ExampleRuby> ruby) {
  final cuts = {
    for (final (:start, :end, reading: _) in ruby) ...[start, end],
  };
  final ops = <Object?>[];
  var offset = 0;
  for (final op in delta) {
    final (insert, attributes) = switch (op) {
      {'insert': final String insert} => (
        insert,
        op['attributes'] as Map? ?? const {},
      ),
      _ => throw StateError('Only text takes readings'),
    };
    final bounds = {
      offset,
      offset + insert.length,
      for (final cut in cuts)
        if (cut > offset && cut < offset + insert.length) cut,
    }.toList()..sort();
    for (var i = 0; i + 1 < bounds.length; i++) {
      final (from, to) = (bounds[i], bounds[i + 1]);
      final reading = ruby
          .where((each) => each.start <= from && to <= each.end)
          .firstOrNull
          ?.reading;
      final pieceAttributes = <String, Object?>{
        for (final MapEntry(:key, :value) in attributes.entries)
          key as String: value,
        rubyKey: ?reading,
      };
      ops.add({
        'insert': insert.substring(from - offset, to - offset),
        if (pieceAttributes.isNotEmpty) 'attributes': pieceAttributes,
      });
    }
    offset += insert.length;
  }
  return ops;
}

/// [text] without its whitespace: Japanese and Chinese put no spaces
/// between words, so a space typed into a sentence leaves it the same.
String _normal(String text) => text.replaceAll(RegExp(r'\s'), '');

/// [ruby] over [from] moved to where it falls in [to], the same text but
/// for whitespace: by the characters that aren't whitespace, which both
/// hold in the same order.
List<ExampleRuby> _moved(List<ExampleRuby> ruby, String from, String to) {
  if (from == to) {
    return ruby;
  }
  final space = RegExp(r'\s');
  List<int> solid(String text) => [
    for (var i = 0; i < text.length; i++)
      if (!space.hasMatch(text[i])) i,
  ];
  final fromSolid = solid(from);
  final toSolid = solid(to);
  final rank = {for (final (index, at) in fromSolid.indexed) at: index};
  final moved = <ExampleRuby>[];
  for (final (:start, :end, :reading) in ruby) {
    final under = [
      for (var at = start; at < end; at++) ?rank[at],
    ];
    if (under.isEmpty) {
      continue;
    }
    moved.add((
      start: toSolid[under.first],
      end: toSolid[under.last] + 1,
      reading: reading,
    ));
  }
  return moved;
}
