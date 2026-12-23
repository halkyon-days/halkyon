import 'dart:convert';

/// The name and version of the format the curator writes and a server
/// loads: JSON Lines, a [DictionaryHeader] first, then one
/// [DictionaryEntry] per line (README.md describes every field).
const dictionaryFormat = 'halkyon-dictionary';
const dictionaryFormatVersion = 1;

/// Who made what a dictionary file is drawn from, under which licence, for
/// the app's list of data sources.
final class const Credit({
  /// What it is, e.g. "JMdict".
  required final String name,

  /// Who made it.
  required final String by,

  /// Its licence's SPDX identifier.
  required final String license,

  /// Where it is described.
  required final String url,
}) {
  Map<String, Object?> toJson() => {
    'name': name,
    'by': by,
    'license': license,
    'url': url,
  };
}

/// What a dictionary holds: words, or characters (kanji and kana).
enum DictionaryKind() {
  words,
  characters,
}

/// What a dictionary file holds: entries of [source] at [sourceVersion],
/// words (or characters, [kind]) of [language] with meanings in
/// [glossLanguage] (BCP 47 tags), under [license], drawn from what [credits]
/// names.
final class const DictionaryHeader({
  required final String source,
  required final String sourceVersion,
  required final String language,
  required final String glossLanguage,
  required final String license,
  required final List<Credit> credits,
  final DictionaryKind kind = DictionaryKind.words,
}) {
  Map<String, Object?> toJson() => {
    'format': dictionaryFormat,
    'formatVersion': dictionaryFormatVersion,
    'source': source,
    'kind': kind.name,
    'sourceVersion': sourceVersion,
    'language': language,
    'glossLanguage': glossLanguage,
    'license': license,
    'credits': [for (final credit in credits) credit.toJson()],
  };
}

/// One entry of a dictionary file: its [id] in the source, the [headword]
/// and its [reading] (null when the headword is its own reading), [labels]
/// to choose entries by (`common`, `jlpt:n5`), a [rank] to order them by
/// (lower first), the [keys] a search matches against (lower case), the
/// [looseKeys] it matches after them (spellings people type that aren't
/// quite right, as `sushi` for すうし), the [textKeys] that find it in
/// running text (its own forms; empty: every key without a space), and
/// the [entry] itself as the app turns it into a card.
final class const DictionaryEntry({
  required final String id,
  required final String headword,
  required final String? reading,
  required final List<String> labels,
  required final int rank,
  required final List<String> keys,
  required final Map<String, Object?> entry,
  final List<String> looseKeys = const [],
  final List<String> textKeys = const [],
}) {
  Map<String, Object?> toJson() => {
    'id': id,
    'headword': headword,
    'reading': ?reading,
    'labels': labels,
    'rank': rank,
    'keys': keys,
    if (looseKeys.isNotEmpty) 'looseKeys': looseKeys,
    if (textKeys.isNotEmpty) 'textKeys': textKeys,
    'entry': entry,
  };
}

/// [header] as the first line of a dictionary file.
String headerLine(DictionaryHeader header) =>
    '${jsonEncode(header.toJson())}\n';

/// [entry] as a line of a dictionary file.
String entryLine(DictionaryEntry entry) => '${jsonEncode(entry.toJson())}\n';
