import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/author_name.dart';

void main() {
  for (final (name, listed) in [
    ('Donald E. Knuth', 'Knuth, Donald E.'),
    ('Ann Lee', 'Lee, Ann'),
    ('Guido van Rossum', 'van Rossum, Guido'),
    ('Ludwig von der Heide', 'von der Heide, Ludwig'),
    ('Martin Luther King Jr.', 'King, Martin Luther, Jr.'),
    ('Van Morrison', 'Morrison, Van'),
    ('de Gaulle', 'Gaulle, de'),
    ('Plato', 'Plato'),
    ('Knuth, Donald', 'Knuth, Donald'),
    ('村上 春樹', '村上 春樹'),
    ('  Ann   Lee ', 'Lee, Ann'),
    ('', ''),
  ]) {
    test('"$name" is listed as "$listed"', () {
      expect(authorByLastName(name), listed);
    });
  }
}
