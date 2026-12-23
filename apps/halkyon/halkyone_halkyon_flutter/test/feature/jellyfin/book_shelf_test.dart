import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_sheet.dart';

/// What the books browser shows of a book, and its search and filters
/// (Halkyon's ADR 0048, the amendment of 24 Nov 2026).
void main() {
  JellyfinItem item(
    String name, {
    List<String> authors = const [],
    List<String> publishers = const [],
    List<String> genres = const [],
    int? year,
    String? format = 'pdf',
  }) => JellyfinItem(
    id: name,
    name: name,
    kind: JellyfinItemKind.book,
    authors: authors,
    publishers: publishers,
    genres: genres,
    year: year,
    format: format,
  );

  group('a file named "Title - Author [ISBN-…]"', () {
    test('shows its title and author apart, the ISBN only found', () {
      final book = Book(item('Making Maps - Ann Lee [ISBN-9780306406157]'));

      expect(book.title, 'Making Maps');
      expect(book.authors, ['Ann Lee']);
      expect(book.hasMoreAuthors, isFalse);
      expect(book.isbn, '9780306406157');
    });

    test('keeps a hyphen of its title', () {
      final book = Book(
        item('Maps - A History - Ann Lee [ISBN-9780306406157]'),
      );

      expect(book.title, 'Maps - A History');
      expect(book.authors, ['Ann Lee']);
    });

    test('names several authors each', () {
      expect(
        Book(
          item('Maps - Ann Lee, Bo Orr & Cy Poe [ISBN-9780306406157]'),
        ).authors,
        ['Ann Lee', 'Bo Orr', 'Cy Poe'],
      );
    });

    test('reads "et al." as more authors, never as one', () {
      for (final others in ['et al.', 'et al', ', et al.', 'u. a.']) {
        final book = Book(item('Maps - Ann Lee $others [ISBN-9780306406157]'));
        expect(book.authors, ['Ann Lee'], reason: others);
        expect(book.hasMoreAuthors, isTrue, reason: others);
      }
    });

    test('gives way to the authors the server has, all of them', () {
      final book = Book(
        item(
          'Maps - Ann Lee et al. [ISBN-9780306406157]',
          authors: ['Ann Lee', 'Bo Orr'],
        ),
      );

      expect(book.title, 'Maps');
      expect(book.authors, ['Ann Lee', 'Bo Orr']);
      expect(book.hasMoreAuthors, isFalse);
    });

    test('a hyphen within a name is no author', () {
      final book = Book(item('Maps - A History'));
      expect(book.title, 'Maps - A History');
      expect(book.authors, isEmpty);
    });

    test('without an author is its title', () {
      final book = Book(item('Maps [ISBN-9780306406157]'));
      expect(book.title, 'Maps');
      expect(book.authors, isEmpty);
    });
  });

  group('a file named "Title - Author (Publisher)", without an ISBN', () {
    test('shows its title, author and publisher apart', () {
      final book = Book(item('Making Maps - Ann Lee (North Press)'));

      expect(book.title, 'Making Maps');
      expect(book.authors, ['Ann Lee']);
      expect(book.hasMoreAuthors, isFalse);
      expect(book.publishers, ['North Press']);
      expect(book.isbn, isNull);
    });

    test('keeps a hyphen of its title, and one of its publisher', () {
      final book = Book(item('Maps - A History - Ann Lee (North - South)'));

      expect(book.title, 'Maps - A History');
      expect(book.authors, ['Ann Lee']);
      expect(book.publishers, ['North - South']);
    });

    test('reads "et al." as more authors, never as one', () {
      final book = Book(item('Maps - Ann Lee et al. (North)'));

      expect(book.authors, ['Ann Lee']);
      expect(book.hasMoreAuthors, isTrue);
      expect(book.publishers, ['North']);
    });

    test('gives way to the authors and publishers the server has', () {
      final book = Book(
        item(
          'Maps - Ann Lee et al. (North)',
          authors: ['Ann Lee', 'Bo Orr'],
          publishers: ['South'],
        ),
      );

      expect(book.title, 'Maps');
      expect(book.authors, ['Ann Lee', 'Bo Orr']);
      expect(book.hasMoreAuthors, isFalse);
      expect(book.publishers, ['South']);
    });

    test('is taken apart only where the parentheses come last, after an '
        'author and a title', () {
      for (final name in [
        'Maps - A History (North) revised',
        'Maps (North)',
        'Maps (North) - A History',
        ' - Ann Lee (North)',
        'Maps - (North)',
        'Maps - Ann Lee ()',
      ]) {
        final book = Book(item(name));
        expect(book.title, name, reason: name);
        expect(book.authors, isEmpty, reason: name);
        expect(book.publishers, isEmpty, reason: name);
      }
    });

    test('is never taken apart by an edition, a volume or a year', () {
      for (final name in [
        'Maps - A History (2019)',
        'Maps - A History (2nd Edition)',
        'Maps - A History (Second Edition)',
        'Maps - Eine Geschichte (Neue Auflage)',
        'Maps - Eine Geschichte (Deutsche Ausgabe)',
        'Maps - A History (Volume One)',
        'Maps - Eine Geschichte (Band Eins)',
      ]) {
        final book = Book(item(name));
        expect(book.title, name, reason: name);
        expect(book.authors, isEmpty, reason: name);
        expect(book.publishers, isEmpty, reason: name);
      }
    });

    test('says its publisher among its details', () {
      expect(
        bookFacts(
          AppLocalizationsEn(),
          Book(item('Maps - Ann Lee (North Press)', year: 2019)),
        ).first,
        'North Press · 2019',
      );
    });

    test('is found and narrowed by its publisher', () {
      final book = Book(item('Maps - Ann Lee (North Press)'));

      expect(const BookFilter(query: 'north').takes(book), isTrue);
      expect(BookFacet.publisher.valuesOf([book, Book(item('Atlas'))]), [
        (value: 'North Press', count: 1),
      ]);
      expect(
        const BookFilter(
          chosen: {
            BookFacet.publisher: {'South'},
          },
        ).takes(book),
        isFalse,
      );
    });
  });

  group('the search', () {
    final book = Book(
      item(
        'Über Karten - Ánn Lee [ISBN-978-0-306-40615-7]',
        publishers: ['North Press'],
      ),
    );
    bool finds(String query) => BookFilter(query: query).takes(book);

    test('finds a title, an author, a publisher and the ISBN, without case, '
        'accents or hyphens', () {
      for (final query in [
        'karten',
        'uber',
        'ANN lee',
        'north',
        '9780306406157',
        '978-0-306',
        'lee karten',
        '',
      ]) {
        expect(finds(query), isTrue, reason: query);
      }
    });

    test('finds nothing else', () {
      expect(finds('atlas'), isFalse);
      expect(finds('karten atlas'), isFalse);
    });
  });

  group('the filters', () {
    final books = [
      Book(
        item(
          'A',
          authors: ['Ann Lee', 'Bo Orr'],
          publishers: ['North'],
          genres: ['Maps'],
          year: 2019,
        ),
      ),
      Book(item('B', authors: ['Bo Orr'], year: 2021, format: 'epub')),
      Book(item('C')),
    ];
    List<String> left(BookFilter filter) => [
      for (final book in books)
        if (filter.takes(book)) book.title,
    ];

    test('list authors by their last name', () {
      final shelf = [
        Book(item('A', authors: ['Donald Knuth', 'Zoe Abel'])),
        Book(item('B', authors: ['Ann Lee'])),
      ];
      expect(
        [
          for (final (:value, count: _) in BookFacet.author.valuesOf(shelf))
            BookFacet.author.labelOf(value),
        ],
        ['Abel, Zoe', 'Knuth, Donald', 'Lee, Ann'],
      );
      expect(BookFacet.publisher.labelOf('Garland Science'), 'Garland Science');
    });

    test('offer only what the books have, each with how many, the years '
        'newest first', () {
      expect(BookFacet.author.valuesOf(books), [
        (value: 'Ann Lee', count: 1),
        (value: 'Bo Orr', count: 2),
      ]);
      expect(BookFacet.publisher.valuesOf(books), [(value: 'North', count: 1)]);
      expect(BookFacet.year.valuesOf(books).map((each) => each.value), [
        '2021',
        '2019',
      ]);
      expect(BookFacet.format.valuesOf(books).map((each) => each.value), [
        'EPUB',
        'PDF',
      ]);
      expect(BookFacet.genre.valuesOf([books[1]]), isEmpty);
    });

    test('offer nothing every book has alone', () {
      final pdfs = [Book(item('A')), Book(item('B'))];
      expect(BookFacet.format.valuesOf(pdfs), isEmpty);
      expect(
        BookFacet.format.valuesOf([...pdfs, Book(item('C', format: null))]),
        [(value: 'PDF', count: 2)],
      );
      expect(
        BookFacet.genre.valuesOf([
          Book(item('A', genres: ['Maps'])),
          Book(item('B', genres: ['Maps', 'Atlas'])),
          Book(item('C', genres: ['Atlas'])),
        ]),
        hasLength(2),
      );
    });

    test('offer the genres several books have, in any of their spellings', () {
      final shelf = Book.booksOf([
        item('A', genres: ['Algorithmus', 'Python (Langage)']),
        item('B', genres: ['Algorithms', 'Bones']),
        item('C', genres: ['Maps']),
      ]);
      expect(BookFacet.genre.valuesOf(shelf), [
        (value: 'Algorithms', count: 2),
      ]);
      expect(
        [
          for (final book in shelf)
            if (const BookFilter(
              chosen: {
                BookFacet.genre: {'Algorithms'},
              },
            ).takes(book))
              book.title,
        ],
        ['A', 'B'],
      );
    });

    test('take a publisher in any of its spellings', () {
      final shelf = Book.booksOf([
        item('A', publishers: ['North-West']),
        item('B', publishers: ['North West Pub. Co.', 'North-West']),
        item('C', publishers: ['Dan Bader'], authors: ['Dan Bader']),
      ]);
      expect(BookFacet.publisher.valuesOf(shelf), [
        (value: 'North-West', count: 2),
        (value: 'Self-Published', count: 1),
      ]);
      expect(shelf[1].publishers, ['North West Pub. Co.', 'North-West']);
      expect(
        [
          for (final book in shelf)
            if (const BookFilter(
              chosen: {
                BookFacet.publisher: {'North-West'},
              },
            ).takes(book))
              book.title,
        ],
        ['A', 'B'],
      );
    });

    test('one takes any of its values, several together', () {
      const none = BookFilter();
      expect(left(none), ['A', 'B', 'C']);
      expect(none.narrows, isFalse);
      final byAuthor = none.choosing(BookFacet.author, {'Ann Lee', 'Bo Orr'});
      expect(left(byAuthor), ['A', 'B']);
      expect(byAuthor.narrows, isTrue);
      expect(left(byAuthor.choosing(BookFacet.year, {'2021'})), ['B']);
      expect(left(byAuthor.choosing(BookFacet.author, {})), ['A', 'B', 'C']);
    });

    test('keep to what Halkyon can open', () {
      expect(left(const BookFilter(onlyReadable: true)), ['A', 'C']);
    });
  });
}
