import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/todays_practice.dart';

/// The top-level studysets with practice left today, each with how many
/// scenarios, for Home (ADR 0082, D6), through every change; null until
/// read.
class TodaysPracticeCubit(final TodaysPractice _today)
    extends Cubit<List<({Studyset studyset, int count})>?> {
  this : super(null);

  StreamSubscription<List<({Studyset studyset, int count})>>? _reading;

  /// Starts following today's practice.
  void start() {
    _reading ??= watchReads(
      _today.changes,
      _today.byTopLevel,
      what: "today's practice",
      logName: 'Practice',
    ).listen(emit, onError: (Object _) {});
  }

  @override
  Future<void> close() async {
    await _reading?.cancel();
    await super.close();
  }
}
