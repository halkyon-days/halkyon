import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_session.dart';

/// The strength session under way on this device (ADR 0035, D3), in the
/// person's `strength_session.json` after every change, so one cut off is
/// offered again; never synced. Without a file (widget tests), kept in
/// memory.
class StrengthSessionStore([final File? _file]) {
  String? _memory;

  StrengthSession? read() {
    final file = _file;
    final text = file == null
        ? _memory
        : (file.existsSync() ? file.readAsStringSync() : null);
    if (text == null) {
      return null;
    }
    try {
      return sessionOf(jsonDecode(text));
    } on Object catch (error) {
      log('A session not read: ${error.runtimeType}', name: 'Strength');
      return null;
    }
  }

  Future<void> write(StrengthSession session) async {
    final text = jsonEncode(sessionJson(session));
    final file = _file;
    if (file == null) {
      _memory = text;
      return;
    }
    // Written beside it and moved over it, so a cut-off write never leaves
    // half a session.
    final next = File('${file.path}.new');
    await next.writeAsString(text, flush: true);
    await next.rename(file.path);
  }

  Future<void> clear() async {
    _memory = null;
    final file = _file;
    if (file != null && file.existsSync()) {
      await file.delete();
    }
  }
}

/// [session] as JSON: its plan as a plan's payload writes it, times in UTC
/// milliseconds.
Map<String, Object?> sessionJson(StrengthSession session) => {
  'plan': utf8.decode(
    Uint8List.sublistView(encodeStrengthPlan(session.plan)),
  ),
  'placeName': ?session.placeName,
  'startedAt': session.startedAt.toUtc().millisecondsSinceEpoch,
  'done': [
    for (final each in session.done)
      {
        'block': each.at.block,
        'exercise': each.at.exercise,
        'set': each.at.set,
        'done': doneSetJson(each.set),
      },
  ],
  'skipped': [
    for (final at in session.skipped) [at.block, at.exercise, at.set],
  ],
  'swaps': {
    for (final MapEntry(:key, :value) in session.swaps.entries)
      key: exerciseJson(value),
  },
  'restUntil': ?session.restUntil?.toUtc().millisecondsSinceEpoch,
};

/// The session [json] holds; null where it can't be read whole, or where
/// what it names isn't in its plan.
StrengthSession? sessionOf(Object? json) {
  if (json is! Map<String, Object?>) {
    return null;
  }
  final plan = switch (json['plan']) {
    final String text => decodeStrengthPlan(
      ByteData.sublistView(Uint8List.fromList(utf8.encode(text))),
    ),
    _ => null,
  };
  final startedAt = json['startedAt'];
  if (plan == null || startedAt is! int) {
    return null;
  }
  final order = plan.order.toSet();
  final done = [
    for (final each in json['done'] as List<Object?>? ?? const [])
      if (each case {
        'block': final int block,
        'exercise': final int exercise,
        'set': final int set,
        'done': final Object done,
      })
        if (doneSetOf(done) case final done?)
          (at: (block: block, exercise: exercise, set: set), set: done),
  ];
  final skipped = {
    for (final at in json['skipped'] as List<Object?>? ?? const [])
      if (at case [final int block, final int exercise, final int set])
        (block: block, exercise: exercise, set: set),
  };
  if (!done.every((each) => order.contains(each.at)) ||
      !skipped.every(order.contains)) {
    return null;
  }
  return StrengthSession(
    plan: plan,
    placeName: json['placeName'] as String?,
    startedAt: DateTime.fromMillisecondsSinceEpoch(startedAt, isUtc: true),
    done: done,
    skipped: skipped,
    swaps: {
      if (json['swaps'] case final Map<String, Object?> swaps)
        for (final MapEntry(:key, :value) in swaps.entries)
          key: ?exerciseOf(value),
    },
    restUntil: switch (json['restUntil']) {
      final int at => DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      _ => null,
    },
  );
}
