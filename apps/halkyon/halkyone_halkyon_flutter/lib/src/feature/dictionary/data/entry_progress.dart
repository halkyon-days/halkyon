import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';

/// How far a studyset's words from the dictionary are learnt: the schedule
/// of each card made from an entry (front to back), by the entry, so a
/// word met again shows where its card stands, in the studyset or any of
/// its topics.
class EntryProgress(final ReviewRepository _reviews) {
  /// The schedules of the cards [cardOf] names, by their entry (as
  /// `DictionaryAdder.heldIn` gives them, the cards read once for both); a
  /// card never studied has one of no reviews.
  Future<Map<DictionaryRef, CardSchedule>> of(
    Map<DictionaryRef, String> cardOf,
  ) async {
    final schedules = await _reviews.schedulesOf(cardOf.values.toList());
    return {
      for (final MapEntry(key: entry, value: id) in cardOf.entries)
        entry: ?schedules[id],
    };
  }
}
