import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';

/// Where a card rated, and due again within the day, comes again in its
/// round (decided 2026-10-16): the round goes in an order, cards done
/// first, then the one shown, then those to come, and a rating puts the
/// card back in it rather than waiting for its time to come.
sealed class const ComesBack() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// After [cards] more cards.
final class const ComesBackIn(final int cards) extends ComesBack {
  @override
  List<Object?> get props => [cards];
}

/// After every card still to come.
final class const ComesBackAtEnd() extends ComesBack;

/// At once: no card is left to come before it.
final class const ComesBackNow() extends ComesBack;

/// How many cards a card rated Bad waits for, when as many are to come.
const badCardsBefore = 4;

/// How many of the [behind] cards still to come a card rated [rating], due
/// again within the day, comes after: Bad [badCardsBefore], any other
/// rating every one of them.
int cardsBefore(Rating rating, int behind) =>
    math.min(rating == Rating.again ? badCardsBefore : behind, behind);

/// Where a card rated [rating], due again within the day, comes again with
/// [behind] cards still to come.
ComesBack comesBack(Rating rating, int behind) {
  final cards = cardsBefore(rating, behind);
  return behind == 0
      ? const ComesBackNow()
      : cards >= behind
      ? const ComesBackAtEnd()
      : ComesBackIn(cards);
}
