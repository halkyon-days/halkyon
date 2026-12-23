import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin_book.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart'
    show FileKind;
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart'
    show searchFolded;
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';

/// How many books a studyset is offered at most.
const bookSuggestionsMax = 8;

/// The books among [books] a studyset titled [title] fits, the best first,
/// at most [bookSuggestionsMax] (the developer's list of 27 Nov 2026: a
/// studyset called "Bioinformatics" proposing Bioinformatics books): those
/// Halkyon can open whose title holds at least half of the title's words,
/// whatever their case or accents, more of them first, then the shorter
/// title, as the closer. Little words, numbers and editions count for
/// nothing. A word of a script written without spaces (Han, kana) fits
/// where the book's title holds it anywhere, as Korean's and the others'
/// fit as whole words.
List<Book> booksFitting(String title, Iterable<Book> books) {
  final words = booksFittingWords(title);
  if (words.isEmpty) {
    return const [];
  }
  final needed = (words.length / 2).ceil();
  final scored = <(Book, int)>[];
  for (final book in books) {
    if (!book.isReadable) {
      continue;
    }
    final folded = searchFolded(book.title);
    final own = _wordsOf(book.title).toSet();
    final score = words
        .where(
          (word) => _unspaced.hasMatch(word)
              ? folded.contains(word)
              : own.contains(word),
        )
        .length;
    if (score >= needed) {
      scored.add((book, score));
    }
  }
  scored.sort(
    (a, b) => switch (b.$2.compareTo(a.$2)) {
      0 => a.$1.title.length.compareTo(b.$1.title.length),
      final order => order,
    },
  );
  final kept = <Book>[];
  for (final (book, _) in scored) {
    final same = kept.indexWhere((other) => _sameBook(book, other));
    if (same < 0) {
      kept.add(book);
    } else if (bookKindOf(book.item) == FileKind.pdf &&
        bookKindOf(kept[same].item) != FileKind.pdf) {
      kept[same] = book;
    }
  }
  return kept.take(bookSuggestionsMax).toList();
}

/// Whether [a] and [b] are one book in two files (the developer's list of
/// 17 Dec 2026: one title shown twice): one ISBN, or without two ISBNs one
/// title by one author, or by someone and a name that names nobody.
bool _sameBook(Book a, Book b) {
  if (a.item.id == b.item.id) {
    return true;
  }
  if ((a.isbn, b.isbn) case (final x?, final y?)) {
    return x == y;
  }
  if (searchFolded(a.title) != searchFolded(b.title)) {
    return false;
  }
  return a.authors.isEmpty ||
      b.authors.isEmpty ||
      searchFolded(a.authors.first) == searchFolded(b.authors.first);
}

/// The words of [title] that [booksFitting] looks for: none where it says
/// nothing a book could be about, so nothing need be asked.
Set<String> booksFittingWords(String title) =>
    _wordsOf(title).where(_counts).toSet();

/// [text]'s words, folded as the searches fold them.
Iterable<String> _wordsOf(String text) =>
    _word.allMatches(searchFolded(text)).map((match) => match.group(0)!);

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// A script written without spaces between its words.
final _unspaced = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
  unicode: true,
);

/// Whether [word] says what a studyset is about: not a number, an
/// edition's ordinal, or a little word of English, German, French or
/// Spanish; a Latin word of three letters at least.
bool _counts(String word) =>
    !word.contains(RegExp('[0-9]')) &&
    !_little.contains(word) &&
    (word.length >= 3 || !RegExp(r'^[a-z]+$').hasMatch(word));

const _little = {
  // English.
  'the', 'and', 'for', 'with', 'from', 'into', 'your', 'about', 'edition',
  'volume', 'vol', 'part', 'book', 'books', 'notes',
  // German.
  'der', 'die', 'das', 'und', 'mit', 'von', 'für', 'fur', 'ein', 'eine',
  'auflage', 'band', 'teil',
  // French and Spanish.
  'les', 'des', 'une', 'pour', 'avec', 'del', 'los', 'las', 'con', 'para',
  'edicion', 'tome',
};
