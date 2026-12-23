import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart'
    show searchFolded;
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';

/// What a book whose publisher wrote it is filed under, as the file names of
/// such books say it themselves.
const selfPublished = 'Self-Published';

/// The publishers of [books] as the filter names them (the developer's, 25
/// Nov 2026), by what each book calls them: spellings differing in case,
/// hyphens, punctuation, a leading "The" or what a company's name ends in
/// ("Pub. Co.", "Media", "New York") are one, named by the shortest of them,
/// and a publisher who wrote what they publish is [selfPublished].
///
/// A name that also publishes others' books is a house that writes some of
/// its own, and stays.
Map<String, String> publisherNames(Iterable<Book> books) {
  final counts = <String, int>{};
  final written = <String>{};
  final houses = <String>{};
  for (final book in books) {
    final authors = {for (final author in book.authors) _person(author)};
    for (final name in book.publishers.toSet()) {
      counts[name] = (counts[name] ?? 0) + 1;
      (authors.contains(_person(name)) ? written : houses).add(_house(name));
    }
  }
  final spellings = <String, List<String>>{};
  for (final name in counts.keys) {
    (spellings[_house(name)] ??= []).add(name);
  }
  return {
    for (final MapEntry(key: house, value: names) in spellings.entries)
      for (final name in names)
        name:
            _selfPublished.contains(house) ||
                (written.contains(house) && !houses.contains(house))
            ? selfPublished
            : (names.toList()..sort(
                    (a, b) => switch (a.length.compareTo(b.length)) {
                      0 => switch (counts[b]!.compareTo(counts[a]!)) {
                        0 => a.compareTo(b),
                        final order => order,
                      },
                      final order => order,
                    },
                  ))
                  .first,
  };
}

/// [name] as any of its spellings has it: without a leading article and what
/// its company's name ends in, unless nothing else is left.
String _house(String name) {
  final words = _words(name);
  if (words.length > 1 && words.first == 'the') {
    words.removeAt(0);
  }
  while (words.length > 1) {
    if (_endings.contains(words.last)) {
      words.removeLast();
    } else if (words.length > 2 &&
        words.last == 'york' &&
        words[words.length - 2] == 'new') {
      words.length -= 2;
    } else {
      break;
    }
  }
  return words.join();
}

/// [name] with its parts in any order, as "Bader, Dan" and "Dan Bader".
String _person(String name) => (_words(name)..sort()).join(' ');

List<String> _words(String name) =>
    searchFolded(name)
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((word) => word.isNotEmpty)
        .toList();

const _selfPublished = {'selfpublished', 'independentlypublished'};

const _endings = {
  // What a company is.
  'ag', 'co', 'company', 'corp', 'corporation', 'gmbh', 'group', 'inc', //
  'incorporated', 'kg', 'l', 'limited', 'llc', 'ltd', 'p', 'pte', //
  // What it does.
  'account', 'books', 'ebooks', 'media', 'pub', 'publ', 'publication', //
  'publications', 'publisher', 'publishers', 'publishing', 'pubs', 'verl', //
  'verlag',
  // Where.
  'berlin', 'deutschland', 'heidelberg', 'international', 'singapore', 'usa', //
  // Between these.
  'and', 'und',
};
