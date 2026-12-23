import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/round_order.dart';

void main() {
  test('Bad brings a card back 4 cards on: at the end with fewer behind '
      'it, at once with none', () {
    expect(cardsBefore(Rating.again, 7), 4);
    expect(comesBack(Rating.again, 7), const ComesBackIn(4));
    expect(cardsBefore(Rating.again, 4), 4);
    expect(comesBack(Rating.again, 4), const ComesBackAtEnd());
    expect(cardsBefore(Rating.again, 2), 2);
    expect(comesBack(Rating.again, 2), const ComesBackAtEnd());
    expect(comesBack(Rating.again, 0), const ComesBackNow());
  });

  test('any other rating that has the card due again within the day brings '
      'it back at the end', () {
    for (final rating in [Rating.hard, Rating.good, Rating.easy]) {
      expect(cardsBefore(rating, 7), 7);
      expect(comesBack(rating, 7), const ComesBackAtEnd());
      expect(comesBack(rating, 0), const ComesBackNow());
    }
  });
}
