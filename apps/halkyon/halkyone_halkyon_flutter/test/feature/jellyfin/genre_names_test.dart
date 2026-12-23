import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/genre_names.dart';

void main() {
  Map<String, String> names(List<String> genres) => genreNames([
    for (final genre in genres) [genre],
  ]);

  test('what qualifies a genre, its case and accents make no other', () {
    final named = names([
      'Python (computer program language)',
      'Python (Langage de programmation)',
      'Python',
      'SQL (Computer program language)',
      'SQL (Computer language)',
      'Sql',
      'SCALA <Programm>',
      'Web applications',
      'Web applications -- Development',
      'Web applications--computer programs',
      'COMPUTERS',
      'COMPUTERS',
      'Computers',
      'Fiction',
      'fiction"',
      'C++ (Computer program language)',
      'C (Computer program language)',
      'C# (Computer program language)',
    ]);

    expect(named.values.toSet(), {
      'Python',
      'SQL',
      'SCALA',
      'Web applications',
      'Computers',
      'Fiction',
      'C++',
      'C',
      'C#',
    });
  });

  test('headings of other languages are their English, as books spell it', () {
    final named = names([
      'Algorithmentheorie',
      'Algorithmes',
      'Algorithmus',
      'Algoritmen',
      'Algorithms',
      'Ökologie',
      'Programmation Internet',
      'Internet Programming',
    ]);

    expect(named['Algorithmus'], 'Algorithms');
    expect(named['Algorithmentheorie'], 'Algorithms');
    expect(named['Algoritmen'], 'Algorithms');
    expect(named['Ökologie'], 'Ecology');
    expect(named['Programmation Internet'], 'Internet Programming');
  });

  test('different subjects stay apart, however alike they are spelled', () {
    final genres = [
      'Information science',
      'Information theory',
      'Genes',
      'Genetics',
      'Genomics',
      'Computer science',
      'Computers',
      'Fiction',
      'Science fiction',
      '(Unnamed)',
    ];
    final named = names(genres);

    for (final genre in genres) {
      expect(named[genre], genre);
    }
  });
}
