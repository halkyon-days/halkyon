import 'package:equatable/equatable.dart';

/// A line of subtitles: its [text] (lines joined by a newline), shown from
/// [start] until [end].
final class const SubtitleCue({
  required final Duration start,
  required final Duration end,
  required final String text,
}) with Equatable {
  @override
  List<Object?> get props => [start, end, text];
}

/// The cues of a WebVTT or SubRip file, in the order they start; cues
/// without text left out. Markup goes: tags (`<i>`, `<c.yellow>`,
/// `<00:00:01.000>`), and what an ASS file converted to either keeps of its
/// overrides (`{\an8}`).
List<SubtitleCue> parseSubtitles(String file) {
  final cues = <SubtitleCue>[];
  final blocks = file
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceFirst('﻿', '')
      .split(RegExp(r'\n{2,}'));
  for (final block in blocks) {
    final lines = block.split('\n');
    final at = lines.indexWhere((line) => line.contains('-->'));
    if (at < 0) {
      continue;
    }
    final times = _times.firstMatch(lines[at]);
    if (times == null) {
      continue;
    }
    final text = [
      for (final line in lines.skip(at + 1))
        if (_clean(line) case final clean when clean.isNotEmpty) clean,
    ].join('\n');
    if (text.isEmpty) {
      continue;
    }
    cues.add(
      SubtitleCue(
        start: _duration(times[1]!),
        end: _duration(times[2]!),
        text: text,
      ),
    );
  }
  cues.sort((a, b) => a.start.compareTo(b.start));
  return cues;
}

/// The cue shown at [position] in [cues] (as [parseSubtitles] gives them);
/// of cues that overlap, the one that started last. Null between cues.
SubtitleCue? cueAt(List<SubtitleCue> cues, Duration position) {
  // The last cue starting at or before the position, then back through
  // those still running.
  var low = 0;
  var high = cues.length;
  while (low < high) {
    final middle = (low + high) ~/ 2;
    if (cues[middle].start <= position) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  for (var index = low - 1; index >= 0 && index >= low - 8; index--) {
    if (cues[index].end > position) {
      return cues[index];
    }
  }
  return null;
}

/// The index of the last cue of [cues] (as [parseSubtitles] gives them)
/// that started at or before [position]; null before the first. Between
/// cues, the one shown last, as a reader keeps a line in view until the
/// next.
int? lastCueIndex(List<SubtitleCue> cues, Duration position) {
  var low = 0;
  var high = cues.length;
  while (low < high) {
    final middle = (low + high) ~/ 2;
    if (cues[middle].start <= position) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  return low == 0 ? null : low - 1;
}

/// The cues of [cues] that run while [cue] does, joined: the translation of
/// a line, from the other language's subtitles.
String? textDuring(List<SubtitleCue> cues, SubtitleCue cue) {
  final middle = cue.start + (cue.end - cue.start) ~/ 2;
  final during = [
    for (final other in cues)
      if (other.start < cue.end && other.end > cue.start) other,
  ];
  if (during.isEmpty) {
    return null;
  }
  // When several overlap, those running at the line's middle; else all.
  final atMiddle = [
    for (final other in during)
      if (other.start <= middle && other.end > middle) other,
  ];
  return [
    for (final other in atMiddle.isEmpty ? during : atMiddle) other.text,
  ].join('\n');
}

final _times = RegExp(
  r'((?:\d+:)?\d{1,2}:\d{2}[.,]\d{1,3})\s*-->\s*((?:\d+:)?\d{1,2}:\d{2}[.,]\d{1,3})',
);

Duration _duration(String time) {
  final parts = time.replaceAll(',', '.').split(':');
  final seconds = double.parse(parts.last);
  final minutes = int.parse(parts[parts.length - 2]);
  final hours = parts.length > 2 ? int.parse(parts.first) : 0;
  return Duration(
    hours: hours,
    minutes: minutes,
    milliseconds: (seconds * 1000).round(),
  );
}

String _clean(String line) => line
    .replaceAll(RegExp('<[^>]*>'), '')
    .replaceAll(RegExp(r'\{\\[^}]*\}'), '')
    .replaceAll(r'\N', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .trim();
