import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

/// A book's chapters (ADR 0079, D3, Q3): a book is a studyset, its PDF at
/// the top, and its cards tell their chapters apart by tags. So its
/// chapters are the tags its cards and its topics' cards have, but those
/// the app made for Jellyfin, in the order the chapters are numbered in.
class BookChapters(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final TagRepository _tags,
) {
  /// The chapters of the studyset [studysetId]; none for one gone.
  Future<List<Tag>> of(String studysetId) async {
    final all = await _studysets.all();
    if (!all.any((studyset) => studyset.id == studysetId)) {
      return const [];
    }
    final cards = await _cards.cardsIn(subtreeOf(studysetId, all));
    final tagging = await _tags.read();
    final used = {
      for (final card in cards) ...tagging.of(card.id),
    }.where((tag) => !tag.fromJellyfin);
    return [...used]..sort((a, b) => compareChapters(a.name, b.name));
  }
}

/// Orders [a] and [b] as chapters are numbered: runs of digits by their
/// value ("Ch. 2" before "Ch. 10", "3.2" before "3.10"), the rest as text,
/// case aside; ties as written.
int compareChapters(String a, String b) {
  final left = _parts(a.toLowerCase());
  final right = _parts(b.toLowerCase());
  for (var i = 0; i < left.length && i < right.length; i++) {
    final order = switch ((left[i], right[i])) {
      (final int x, final int y) => x.compareTo(y),
      (final int _, String _) => -1,
      (String _, final int _) => 1,
      (final x, final y) => '$x'.compareTo('$y'),
    };
    if (order != 0) {
      return order;
    }
  }
  final byLength = left.length.compareTo(right.length);
  return byLength != 0 ? byLength : a.compareTo(b);
}

final _run = RegExp(r'\d+|\D+');

/// [name] as runs of digits, read as numbers, and of the rest.
List<Object> _parts(String name) => [
  for (final match in _run.allMatches(name))
    int.tryParse(match[0]!) ?? match[0]!,
];
