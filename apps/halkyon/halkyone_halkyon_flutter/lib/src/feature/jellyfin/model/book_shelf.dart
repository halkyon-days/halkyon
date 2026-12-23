import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin_book.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart'
    show searchFolded, searchableText;
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/author_name.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/genre_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/publisher_names.dart';

/// A book as the browser shows it (Halkyon's ADR 0048, the amendment of 24
/// Nov 2026): its [item]'s name, which is its file's where the server knows
/// no better, taken apart where it follows `Title - Author [ISBN-…]` or, as
/// files without an ISBN do, `Title - Author (Publisher)`.
final class const Book._({
  required final JellyfinItem item,
  required final String title,

  /// Who wrote it: the server's authors, else the name's.
  required final List<String> authors,

  /// Whether the name leaves authors out ("et al.") and the server names
  /// none either.
  required final bool hasMoreAuthors,

  /// Who published it: the server's publishers, else the name's.
  required final List<String> publishers,

  /// [publishers] as the filter names them among the others' ([booksOf]).
  required final List<String> filedUnder,

  /// Its genres as the filter names them among the others' ([booksOf]).
  required final List<String> subjects,

  /// Its ISBN without hyphens, where its name has one.
  required final String? isbn,
}) with Equatable {
  factory(JellyfinItem item) {
    var title = item.name;
    String? isbn;
    String? publisher;
    String? authors;
    // Only a name of either pattern is taken apart: elsewhere a hyphen may as
    // well be the title's.
    if (_isbn.firstMatch(title) case final match?) {
      isbn = match.group(1)!.replaceAll('-', '').toUpperCase();
      title = title.replaceRange(match.start, match.end, '').trim();
      final hyphen = title.lastIndexOf(' - ');
      if (hyphen > 0) {
        authors = title.substring(hyphen + 3).trim();
        title = title.substring(0, hyphen).trim();
      }
    } else if (_published.firstMatch(title) case final match?
        when !_edition.hasMatch(match.group(3)!)) {
      title = match.group(1)!;
      authors = match.group(2);
      publisher = match.group(3)!.trim();
    }
    var more = false;
    if (authors != null) {
      if (_others.firstMatch(authors) case final others?) {
        more = true;
        authors = authors.substring(0, others.start);
      }
    }
    final named = [
      if (authors != null)
        for (final name in authors.split(_between))
          if (name.trim() case final name when name.isNotEmpty) name,
    ];
    final publishers = item.publishers.isEmpty ? [?publisher] : item.publishers;
    return Book._(
      item: item,
      title: title,
      authors: item.authors.isEmpty ? named : item.authors,
      hasMoreAuthors: more && item.authors.isEmpty,
      publishers: publishers,
      filedUnder: publishers,
      subjects: item.genres,
      isbn: isbn,
    );
  }

  /// [items] as books, their publishers and genres named alike
  /// ([publisherNames], [genreNames]).
  static List<Book> booksOf(Iterable<JellyfinItem> items) {
    final books = items.map(Book.new).toList();
    final names = publisherNames(books);
    final genres = genreNames([for (final book in books) book.item.genres]);
    return [
      for (final book in books)
        Book._(
          item: book.item,
          title: book.title,
          authors: book.authors,
          hasMoreAuthors: book.hasMoreAuthors,
          publishers: book.publishers,
          filedUnder: {
            for (final name in book.publishers) names[name]!,
          }.toList(),
          subjects: {
            for (final genre in book.item.genres) genres[genre]!,
          }.toList(),
          isbn: book.isbn,
        ),
    ];
  }

  /// `Title - Author (Publisher)`, the parentheses last: the last hyphen
  /// before them is the author's.
  static final _published = RegExp(
    r'^(\S.*?)\s+-\s+((?:(?!\s-\s)[^()])*[^()\s])\s+\(([^()]*[^()\s][^()]*)\)\s*$',
  );

  /// What in parentheses is no publisher: a year, an edition or a volume.
  static final _edition = RegExp(
    r'\d|edition|auflage|ausgabe|\bvol(?:ume|\b)|\bband\b',
    caseSensitive: false,
  );

  static final _isbn = RegExp(
    r'\s*\[ISBN[-: ]?([0-9][0-9-]{8,15}[0-9X])\]',
    caseSensitive: false,
  );

  /// Authors left out, at the end.
  static final _others = RegExp(
    r'[,;]?\s+(?:et\.? al\.?|u\. ?a\.)\s*$',
    caseSensitive: false,
  );

  static final _between = RegExp(r'\s*[,;&]\s*|\s+and\s+|\s+und\s+');

  /// Whether Halkyon can open it (D3).
  bool get isReadable => bookKindOf(item) != null;

  @override
  List<Object?> get props => [
    item,
    title,
    authors,
    hasMoreAuthors,
    publishers,
    filedUnder,
    subjects,
    isbn,
  ];
}

/// What books can be narrowed by.
enum BookFacet() {
  author,
  publisher,
  genre,
  year,
  format;

  /// What [book] has of it.
  List<String> of(Book book) => switch (this) {
    author => book.authors,
    publisher => book.filedUnder,
    genre => book.subjects,
    year => [if (book.item.year case final year?) '$year'],
    format => [if (book.item.format case final format?) format.toUpperCase()],
  };

  /// How [value] reads in a list to choose from: an author by the last name.
  String labelOf(String value) =>
      this == author ? authorByLastName(value) : value;

  /// What any of [books] has of it, each with how many do: by name, authors
  /// by their last, the years newest first; none where every book has the
  /// same one alone, which narrows nothing, and no genre of a single book, of
  /// which a library has hundreds.
  List<({String value, int count})> valuesOf(Iterable<Book> books) {
    final counts = <String, int>{};
    for (final book in books) {
      for (final value in of(book).toSet()) {
        counts[value] = (counts[value] ?? 0) + 1;
      }
    }
    // Folded once each: a library has thousands of authors.
    final keys = {
      for (final value in counts.keys) value: _folded(labelOf(value)),
    };
    if (this == genre) {
      counts.removeWhere((_, count) => count < 2);
    }
    // One every book has narrows nothing.
    if (counts.length == 1 && counts.values.single == books.length) {
      return const [];
    }
    final values = counts.keys.toList()
      ..sort(
        (a, b) => this == year ? b.compareTo(a) : keys[a]!.compareTo(keys[b]!),
      );
    return [for (final value in values) (value: value, count: counts[value]!)];
  }
}

/// What the browser shows of the books: those the query finds, with any of
/// the values chosen of each facet, and only what Halkyon can open if so
/// asked.
final class const BookFilter({
  final String query = '',
  final Map<BookFacet, Set<String>> chosen = const {},
  final bool onlyReadable = false,
}) with Equatable {
  /// Whether it leaves anything out.
  bool get narrows =>
      query.trim().isNotEmpty || chosen.isNotEmpty || onlyReadable;

  /// The values of [facet] chosen.
  Set<String> of(BookFacet facet) => chosen[facet] ?? const {};

  BookFilter choosing(BookFacet facet, Set<String> values) => BookFilter(
    query: query,
    chosen: {
      for (final MapEntry(:key, :value) in chosen.entries)
        if (key != facet) key: value,
      if (values.isNotEmpty) facet: values,
    },
    onlyReadable: onlyReadable,
  );

  BookFilter searching(String query) =>
      BookFilter(query: query, chosen: chosen, onlyReadable: onlyReadable);

  BookFilter readable({required bool only}) =>
      BookFilter(query: query, chosen: chosen, onlyReadable: only);

  bool takes(Book book) {
    if (onlyReadable && !book.isReadable) {
      return false;
    }
    for (final MapEntry(key: facet, value: values) in chosen.entries) {
      if (!facet.of(book).any(values.contains)) {
        return false;
      }
    }
    if (query.trim().isEmpty) {
      return true;
    }
    // German's umlauts written out too, as the card browser finds them.
    final text = searchableText(
      [
        book.title,
        ...book.authors,
        ...book.publishers,
        ?book.isbn,
      ].join('\n').replaceAll('-', ''),
    );
    return query
        .trim()
        .split(RegExp(r'\s+'))
        .every((word) => text.contains(_folded(word)));
  }

  @override
  List<Object?> get props => [query, chosen, onlyReadable];
}

/// [text] as the search compares it: without case, accents and hyphens.
String _folded(String text) => searchFolded(text.replaceAll('-', ''));
