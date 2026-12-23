import 'package:equatable/equatable.dart';

/// What kind of work a source is, which its form asks for and its citation
/// says (decided 2026-10-12).
enum SourceKind() {
  /// A book, an article, a chapter: the default.
  work,

  /// A page on the web, [Source.container] the website's name.
  website,

  /// A YouTube video, its [Source.authors] the channel; played in the app
  /// where it can be.
  video,
}

/// A work cited: by a step of a learning path, or in a studyset's
/// bibliography. Every part is optional and plain text, as the person wrote
/// it; `formatCitation` puts them together in the style the device uses.
final class const Source({
  /// What kind of work it is.
  final SourceKind kind = SourceKind.work,

  /// Who wrote it, one full name per line (or separated by `;`), as
  /// "Jonathan Gregory Pevsner"; each style abbreviates and orders them
  /// itself.
  final String authors = '',

  /// When it appeared, as "2020"; empty when unknown.
  final String year = '',

  /// Its title.
  final String title = '',

  /// What it is a part of: the journal, book or website it appeared in, with
  /// pages where they matter, as "Nature 591, 12–15"; empty for a work of
  /// its own, such as a book. The styles set a part's title apart from the
  /// whole's by this.
  final String container = '',

  /// Who published it, as "Wiley-Blackwell".
  final String publisher = '',

  /// The book's ISBN, as written.
  final String isbn = '',

  /// Where to find it on the web.
  final String url = '',

  /// The citation as a file brought it, for what couldn't be split into the
  /// parts above; shown as it is while those are empty.
  final String raw = '',
}) with Equatable {
  /// The source in [json], as [toJson] writes it.
  ///
  /// Each part is text; a number reads as its text (a file written by hand
  /// may give the year as one). A [FormatException] for anything else.
  factory fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('A source is an object.');
    }
    String part(String key) => switch (json[key]) {
      null => '',
      final String text => text,
      final num number => '$number',
      _ => throw FormatException('A source with a malformed $key.'),
    };
    return Source(
      // A kind this app doesn't know yet reads as a work: its parts still
      // cite it.
      kind:
          SourceKind.values
              .where((kind) => kind.name == json['kind'])
              .firstOrNull ??
          SourceKind.work,
      authors: part('authors'),
      year: part('year'),
      title: part('title'),
      container: part('container'),
      publisher: part('publisher'),
      isbn: part('isbn'),
      url: part('url'),
      raw: part('raw'),
    );
  }

  /// Whether nothing of it is written.
  bool get isEmpty =>
      authors.isEmpty &&
      year.isEmpty &&
      title.isEmpty &&
      container.isEmpty &&
      publisher.isEmpty &&
      isbn.isEmpty &&
      url.isEmpty &&
      raw.isEmpty;

  /// This source without spaces around its parts, nor around each author.
  Source trimmed() => Source(
    kind: kind,
    authors: authors
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join('\n'),
    year: year.trim(),
    title: title.trim(),
    container: container.trim(),
    publisher: publisher.trim(),
    isbn: isbn.trim(),
    url: url.trim(),
    raw: raw.trim(),
  );

  /// This source as JSON, each part left out when empty, and its kind
  /// when it isn't a work.
  Map<String, Object?> toJson() => {
    if (kind != SourceKind.work) 'kind': kind.name,
    if (authors.isNotEmpty) 'authors': authors,
    if (year.isNotEmpty) 'year': year,
    if (title.isNotEmpty) 'title': title,
    if (container.isNotEmpty) 'container': container,
    if (publisher.isNotEmpty) 'publisher': publisher,
    if (isbn.isNotEmpty) 'isbn': isbn,
    if (url.isNotEmpty) 'url': url,
    if (raw.isNotEmpty) 'raw': raw,
  };

  @override
  List<Object?> get props => [
    kind,
    authors,
    year,
    title,
    container,
    publisher,
    isbn,
    url,
    raw,
  ];
}
