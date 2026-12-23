import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// The hours of the morning Today asks for last night's dream (ADR 0038,
/// D14): from 4 o'clock, until 12.
const dreamPromptHours = (from: 4, until: 12);

/// The night a dream written at [now] (the wall clock) belongs to: last
/// night, named by the morning after it, so today's date at every hour (a
/// dream written at 1 o'clock woke the person from the night before
/// today's morning too).
DateTime defaultNight(DateTime now) => dayOf(now);

/// Whether Today asks for last night's dream at [now] (the wall clock):
/// where the person has it [on], in the morning ([dreamPromptHours]), while
/// none of [dreams] belongs to last night.
bool dreamPromptDue({
  required DateTime now,
  required bool on,
  required Iterable<Dream> dreams,
}) {
  if (!on ||
      now.hour < dreamPromptHours.from ||
      now.hour >= dreamPromptHours.until) {
    return false;
  }
  final night = defaultNight(now);
  return !dreams.any((dream) => dream.night == night);
}

/// The [dreams] whose title, text or labels hold every word of [query]
/// (without case or accents, as Explore searches) and which carry every
/// one of [marks], in their order.
List<StoredDream> findDreams(
  List<StoredDream> dreams, {
  String query = '',
  Set<DreamMark> marks = const {},
}) => [
  for (final stored in dreams)
    if (stored.dream.marks.containsAll(marks) &&
        matchesSearch(
          [
            stored.dream.title,
            stored.dream.text,
            ...stored.dream.labels,
          ].join(' '),
          query,
        ))
      stored,
];

/// A month of the journal: its first day (midnight UTC) and its dreams.
typedef DreamMonth = ({DateTime month, List<StoredDream> dreams});

/// [dreams] by the month of their night, the newest month first, each
/// month's dreams the newest night first (the latest written first within
/// a night).
List<DreamMonth> dreamsByMonth(List<StoredDream> dreams) {
  final sorted = [...dreams]..sort(newestDreamFirst);
  final months = <DreamMonth>[];
  for (final stored in sorted) {
    final month = DateTime.utc(
      stored.dream.night.year,
      stored.dream.night.month,
    );
    if (months.isEmpty || months.last.month != month) {
      months.add((month: month, dreams: []));
    }
    months.last.dreams.add(stored);
  }
  return months;
}

/// Orders dreams the newest night first, the latest written first within
/// a night.
int newestDreamFirst(StoredDream a, StoredDream b) {
  final byNight = b.dream.night.compareTo(a.dream.night);
  return byNight != 0
      ? byNight
      : b.dream.writtenAt.compareTo(a.dream.writtenAt);
}

/// Profile's figures of the journal (D14): the dreams of [today]'s month
/// and the lucid ones of all.
({int thisMonth, int lucid}) journalFigures(
  Iterable<Dream> dreams, {
  required DateTime today,
}) => (
  thisMonth: dreams
      .where(
        (dream) =>
            dream.night.year == today.year && dream.night.month == today.month,
      )
      .length,
  lucid: dreams.where((dream) => dream.has(DreamMark.lucid)).length,
);

/// The labels [dreams] carry, each once whatever its case (as first met),
/// the most used first: the ones the editor offers.
List<String> labelsUsed(Iterable<Dream> dreams) {
  final first = <String, String>{};
  final counts = <String, int>{};
  for (final dream in dreams) {
    for (final label in dream.labels) {
      final key = label.toLowerCase();
      first.putIfAbsent(key, () => label);
      counts[key] = (counts[key] ?? 0) + 1;
    }
  }
  // Those used alike keep the order first met: Dart's sort isn't stable, so
  // the order met breaks ties.
  final keys = first.keys.toList();
  final order = {for (final (index, key) in keys.indexed) key: index};
  keys.sort((a, b) {
    final byCount = counts[b]!.compareTo(counts[a]!);
    return byCount != 0 ? byCount : order[a]!.compareTo(order[b]!);
  });
  return [for (final key in keys) first[key]!];
}

/// [labels] with [label] added, trimmed, unless it is empty or there
/// already, whatever its case.
List<String> withLabel(List<String> labels, String label) {
  final trimmed = label.trim();
  if (trimmed.isEmpty ||
      labels.any((known) => known.toLowerCase() == trimmed.toLowerCase())) {
    return labels;
  }
  return [...labels, trimmed];
}
