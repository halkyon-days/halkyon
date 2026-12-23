import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/pick_up.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

void main() {
  Studyset studyset(String id, {String? parent, DateTime? archivedAt}) =>
      Studyset(
        id: id,
        content: StudysetContent.titled(id),
        parentId: parent,
        archivedAt: archivedAt,
      );

  Review rated(String card, DateTime at, {StudyMode mode = StudyMode.review}) =>
      Review(
        id: '$card-$at',
        cardId: card,
        rating: Rating.good,
        reviewedAt: at,
        duration: Duration.zero,
        mode: mode,
      );

  test('the studysets studied, the one studied last first, each counting '
      'what was studied in its topics; one never studied is left out', () {
    final studysets = [
      studyset('japanese'),
      studyset('kana', parent: 'japanese'),
      studyset('latin'),
      studyset('psychology'),
    ];
    final picked = pickUpOf(
      studysets,
      {'neko': 'japanese', 'a': 'kana', 'amo': 'latin'},
      [
        rated('neko', DateTime.utc(2026)),
        rated('amo', DateTime.utc(2026, 10)),
        // Studied in a topic: the studyset counts as studied then.
        rated('a', DateTime.utc(2026, 11)),
      ],
    );

    expect(
      [for (final each in picked) each.studyset.id],
      [
        'japanese',
        'latin',
      ],
    );
    expect(picked.first.lastStudied, DateTime.utc(2026, 11));
  });

  test('a fresh start is no studying, and an archived studyset rests', () {
    final picked = pickUpOf(
      [
        studyset('japanese'),
        studyset('latin', archivedAt: DateTime.utc(2026, 5)),
      ],
      {'neko': 'japanese', 'amo': 'latin'},
      [
        rated('neko', DateTime.utc(2026, 11), mode: StudyMode.reset),
        rated('amo', DateTime.utc(2026, 11)),
      ],
    );

    expect(picked, isEmpty);
  });
}
