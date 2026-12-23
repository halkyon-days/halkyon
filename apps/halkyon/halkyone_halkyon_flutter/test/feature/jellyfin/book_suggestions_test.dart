import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_suggestions.dart';

/// The books on the person's Jellyfin a new studyset's title fits (the
/// developer's list of 27 Nov 2026: a studyset called "Bioinformatics"
/// proposing Bioinformatics books).
void main() {
  Book book(String name, {String format = 'pdf'}) => Book(
    JellyfinItem(
      id: name,
      name: name,
      kind: JellyfinItemKind.book,
      format: format,
    ),
  );
  List<String> fitting(String title, List<Book> books) => [
    for (final book in booksFitting(title, books)) book.title,
  ];

  final shelf = [
    book(
      'Bioinformatics with Python Cookbook - Tiago Antao [ISBN-9781803236421]',
    ),
    book('Bioinformatics - David W. Mount (Cold Spring Harbor)'),
    book('Python Crash Course'),
    book('Rust Atomics and Locks'),
    book('Rust in Action'),
    book('Genki I'),
    book('Bioinformatics notes', format: 'epub'),
    book('한국어 문법'),
  ];

  test("the books whose title holds the studyset's words, whatever their "
      'case or accents, the best first; only those Halkyon can open', () {
    expect(fitting('bioinformatics', shelf), [
      'Bioinformatics',
      'Bioinformatics with Python Cookbook',
    ]);
    expect(fitting('Bioinformatics with Python', shelf), [
      'Bioinformatics with Python Cookbook',
      'Bioinformatics',
      'Python Crash Course',
    ]);
  });

  test("a title of several words needs at least half of them: Rust's "
      "atomics aren't Rust in general", () {
    expect(fitting('Rust Atomics and Locks', shelf), [
      'Rust Atomics and Locks',
    ]);
  });

  test('little words, numbers and editions count for nothing, so a title '
      'of nothing else proposes nothing', () {
    expect(fitting('Japanese, 2nd Edition', [book('Japanese Grammar')]), [
      'Japanese Grammar',
    ]);
    expect(fitting('The 2nd Edition', shelf), isEmpty);
    expect(fitting('', shelf), isEmpty);
  });

  test('a title without spaces between its words, as Korean or Japanese '
      'writes, fits a book holding it', () {
    expect(fitting('문법', shelf), ['한국어 문법']);
    expect(fitting('日本語', [book('日本語の文法')]), ['日本語の文法']);
  });

  // The developer's list of 17 Dec 2026: "The Linux Command Line" twice,
  // two files on the server whose names read as one book.
  test('one book once, however many of its files the server holds', () {
    Book file(String id, String name, {String format = 'pdf'}) => Book(
      JellyfinItem(
        id: id,
        name: name,
        kind: JellyfinItemKind.book,
        format: format,
      ),
    );
    final twice = [
      file('a', 'The Linux Command Line', format: 'md'),
      file('b', 'The Linux Command Line - William Shotts (No Starch Press)'),
      file('c', 'The Linux Command Line - William Shotts (No Starch Press)'),
      file('c', 'The Linux Command Line - William Shotts (No Starch Press)'),
      file('d', 'The linux command line - Someone Else (Other Press)'),
      file('e', 'Linux Basics [ISBN-978-1-59327-855-7]'),
      file('f', 'Linux Basics, second print [ISBN-9781593278557]'),
    ];
    final found = booksFitting('Linux Command Line', twice);
    expect([
      for (final book in found) book.item.id,
    ], unorderedEquals(['b', 'd']));
    expect(
      [
        for (final book in booksFitting('Linux Basics', twice))
          if (book.title.startsWith('Linux Basics')) book.item.id,
      ],
      ['e'],
    );
  });

  test('at most eight', () {
    expect(
      booksFitting('Python', [
        for (var i = 0; i < 12; i++) book('Python $i'),
      ]),
      hasLength(8),
    );
  });
}
