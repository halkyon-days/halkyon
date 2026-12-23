import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// The tasks of [tasks] each word of [query] is found in (ADR 0033, D2):
/// in its title, its description or one of its labels' names
/// ([labelNames], by ID), whatever the case and the accents; open ones
/// first, by their date, the nearest first, the undated after them; done
/// ones last. Nothing for a query of no words. On the device alone: the
/// instance reads no task (D5).
List<OpenTask> searchTasks(
  List<OpenTask> tasks,
  String query, {
  Map<String, String> labelNames = const {},
}) {
  final words = folded(query).split(RegExp(r'\s+'))
    ..removeWhere((word) => word.isEmpty);
  if (words.isEmpty) {
    return const [];
  }
  final found = [
    for (final task in tasks)
      if (folded(
            [
              task.content.title,
              task.content.description.text,
              for (final id in task.content.labelIds) ?labelNames[id],
            ].join('\n'),
          )
          case final text when words.every(text.contains))
        task,
  ];
  int rank(OpenTask task) => task.content.completed
      ? 2
      : task.content.date == null
      ? 1
      : 0;
  return found..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) {
      return byRank;
    }
    final (ad, bd) = (a.content.date?.day, b.content.date?.day);
    if (ad != null && bd != null && ad != bd) {
      return ad.compareTo(bd);
    }
    return byTime(a, b);
  });
}

/// [text] in lower case without its accents, so that "Café" is found by
/// "cafe" and "Straße" by "strasse".
String folded(String text) {
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    out.write(_plain[char] ?? char);
  }
  return out.toString();
}

/// The Latin letters with diacritics Todo's languages and their neighbours
/// write, and what they are searched as.
const _plain = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ą': 'a',
  'æ': 'ae',
  'ç': 'c',
  'ć': 'c',
  'č': 'c',
  'ď': 'd',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ę': 'e',
  'ě': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ł': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ň': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'œ': 'oe',
  'ř': 'r',
  'ś': 's',
  'š': 's',
  'ß': 'ss',
  'ť': 't',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ů': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
};
