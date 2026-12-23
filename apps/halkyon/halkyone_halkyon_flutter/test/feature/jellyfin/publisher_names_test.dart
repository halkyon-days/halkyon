import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/publisher_names.dart';

void main() {
  var next = 0;
  Book book(String publisher, {String author = 'Ann Lee'}) => Book(
    JellyfinItem(
      id: '${next++}',
      name: 'Book',
      kind: JellyfinItemKind.book,
      authors: [author],
      publishers: [publisher],
    ),
  );

  test('spellings of a publisher are one, named by the shortest', () {
    final names = publisherNames([
      book('Addison-Wesley'),
      book('Addison-Wesley'),
      book('Addison Wesley'),
      book('Addison-Wesley Pub. Co.'),
      book('ADDISON-WESLEY Publishing Company, Inc.'),
      book('Garland Science'),
      book('Garland Science Pub.'),
      book('Springer'),
      book('Springer'),
      book('Springer-Verlag GmbH & Co. KG'),
    ]);

    expect(names['Addison Wesley'], 'Addison-Wesley');
    expect(names['Addison-Wesley Pub. Co.'], 'Addison-Wesley');
    expect(
      names['ADDISON-WESLEY Publishing Company, Inc.'],
      'Addison-Wesley',
    );
    expect(names['Garland Science Pub.'], 'Garland Science');
    expect(names['Springer-Verlag GmbH & Co. KG'], 'Springer');
    expect(names['Addison-Wesley'], 'Addison-Wesley');
  });

  test('names of the same length are told apart by what most books have', () {
    final names = publisherNames([
      book('Addison Wesley'),
      book('Addison-Wesley'),
      book('Addison-Wesley'),
    ]);

    expect(names.values.toSet(), {'Addison-Wesley'});
  });

  test('what a Jellyfin library calls its publishers', () {
    final names = publisherNames([
      for (var i = 0; i < 3; i++) book("O'Reilly Media, Incorporated"),
      book("O'Reilly"),
      book('O’Reilly Media'),
      book("O'Reilly Media, Inc, USA"),
      for (var i = 0; i < 3; i++) book('Packt Publishing, Limited'),
      book('Packt Publishing'),
      book('Packt Publishing - ebooks Account'),
      book('Manning Publications Co. LLC'),
      book('Manning'),
      book('Springer'),
      book('Springer International Publishing AG'),
      book('Springer Berlin / Heidelberg'),
      book('Springer Singapore Pte. Limited'),
      book('Springer New York'),
      book('Springer-Verlag Berlin and Heidelberg GmbH &'),
      book('Springer Spektrum'),
      book('Springer Vieweg'),
      book('The MIT Press'),
      book('MIT Press'),
    ]);

    expect(names.values.toSet(), {
      "O'Reilly",
      'Packt Publishing',
      'Manning',
      'Springer',
      'Springer Spektrum',
      'Springer Vieweg',
      'MIT Press',
    });
  });

  test('different publishers stay apart', () {
    final names = publisherNames([
      book('S. Fischer'),
      book('Harry N. Abrams'),
      book('MIT Press'),
      book('Oxford University Press'),
      book('Garland'),
      book('Garland Science'),
      book('Verlag'),
      book('Publishing Co.'),
    ]);

    expect(names.entries.every((each) => each.key == each.value), isTrue);
  });

  test('who publishes their own book is self-published, in any spelling', () {
    final names = publisherNames([
      book('Dan Bader', author: 'Dan Bader'),
      book('Orr, Bo', author: 'Bo Orr'),
      book('Self-Published'),
      book('self published'),
      book('Independently published'),
    ]);

    expect(names.values.toSet(), {selfPublished});
  });

  test('a house that also wrote one of its books stays', () {
    final names = publisherNames([
      book('Lonely Maps', author: 'Lonely Maps'),
      book('Lonely Maps'),
    ]);

    expect(names['Lonely Maps'], 'Lonely Maps');
  });
}
