import 'dart:math';

import 'package:equatable/equatable.dart';

/// What a practice works with (ADR 0038, D4): Explore's chips.
enum PracticeKind() {
  breathing,
  body,
  awareness,
  kindness,
  sleep,
  pause,
}

/// What a person may come for (ADR 0038, D10): Explore's tiles.
enum Goal() {
  calm,
  sleep,
  focus,
  begin,
}

/// One of Halkyon's own practices (ADR 0038, D4): guided by [cues], texts
/// shown one after the other, spread evenly over the length chosen among
/// [lengths] (minutes), a bell at the start and the end. Its title,
/// summary and cues are the app's texts, by its [id] (`practice_texts.dart`).
/// Recorded guidance comes later.
final class const Practice({
  /// Its ID in sittings and favourites: never changed once released.
  required final String id,
  required final PracticeKind kind,
  required final Set<Goal> goals,
  required final List<int> lengths,

  /// How many cues it has.
  required final int cues,
}) with Equatable {
  /// The cue shown once [fraction] of the sitting has passed: the first
  /// from the start, the last until the end.
  int cueAt(double fraction) =>
      min((fraction.clamp(0, 1) * cues).floor(), cues - 1);

  @override
  List<Object?> get props => [id, kind, goals, lengths, cues];
}

/// Halkyon's practices, in Explore's order (D4: those of v1; more to come,
/// and recorded guidance later).
const practices = [
  Practice(
    id: 'breath-counting',
    kind: PracticeKind.breathing,
    goals: {Goal.calm, Goal.focus, Goal.begin},
    lengths: [5, 10, 15, 20],
    cues: 4,
  ),
  Practice(
    id: 'three-minute-pause',
    kind: PracticeKind.pause,
    goals: {Goal.calm, Goal.focus, Goal.begin},
    lengths: [3],
    cues: 3,
  ),
  Practice(
    id: 'body-scan',
    kind: PracticeKind.body,
    goals: {Goal.calm, Goal.sleep},
    lengths: [10, 15, 20, 30],
    cues: 5,
  ),
  Practice(
    id: 'open-awareness',
    kind: PracticeKind.awareness,
    goals: {Goal.focus},
    lengths: [10, 15, 20, 30],
    cues: 4,
  ),
  Practice(
    id: 'loving-kindness',
    kind: PracticeKind.kindness,
    goals: {Goal.calm},
    lengths: [10, 15, 20],
    cues: 4,
  ),
  Practice(
    id: 'settling-for-sleep',
    kind: PracticeKind.sleep,
    goals: {Goal.sleep},
    lengths: [10, 15, 20],
    cues: 4,
  ),
];

/// The practice [id]; none for one this version doesn't have.
Practice? practiceById(String id) {
  for (final practice in practices) {
    if (practice.id == id) {
      return practice;
    }
  }
  return null;
}

/// The practice Today suggests on [day] (a date at midnight UTC): one after
/// the other, a day each, the same on every device.
Practice practiceOfDay(DateTime day) {
  final days = day.difference(DateTime.utc(2026)).inDays;
  return practices[days % practices.length];
}

/// [text] folded for search: lower case, without accents.
String foldForSearch(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_unaccented[char] ?? char);
  }
  return buffer.toString();
}

/// Whether every word of [query] is in [text], folded alike.
bool matchesSearch(String text, String query) {
  final folded = foldForSearch(text);
  return foldForSearch(
        query,
      )
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .every(folded.contains);
}

/// The Latin letters with accents the app's languages and their neighbours
/// write, each without.
const _unaccented = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'ā': 'a', //
  'ç': 'c', 'č': 'c', 'ć': 'c', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ě': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i', //
  'ñ': 'n', 'ń': 'n', 'ň': 'n', //
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', 'ō': 'o', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u', 'ů': 'u', //
  'ý': 'y', 'ÿ': 'y', 'ß': 'ss', 'š': 's', 'ś': 's', 'ž': 'z', 'ź': 'z', //
  'ż': 'z', 'ř': 'r', 'ł': 'l', 'đ': 'd', 'ď': 'd', 'ť': 't', //
};

/// The practices for [goal] (null: every one), those made for it above those
/// serving several: with those on top the same for every goal, a goal chosen
/// seemed to change nothing (the developer's review, 5 Nov 2026).
List<Practice> practicesFor(Goal? goal) {
  if (goal == null) {
    return practices;
  }
  return [...practices.where((practice) => practice.goals.contains(goal))]
    ..sort((a, b) => a.goals.length.compareTo(b.goals.length));
}
