import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_gateway.dart';

/// Spelling and grammar checked by the instance's LanguageTool (ADR 0024)
/// for the person signed in: the checks themselves, and which languages it
/// checks, asked once ([look]).
class GrammarChecks(
  /// Where the checks go.
  final GrammarGateway gateway,
  final Future<List<String>?> Function() _ask,
) {
  final _languages = ValueNotifier<Set<String>?>(null);
  Future<void>? _asking;

  /// The languages checked (`de`, `ja`), once known: none where the
  /// instance checks none; null before it said.
  ValueListenable<Set<String>?> get languages => _languages;

  final _answers = ValueNotifier<Map<String, bool>>(const {});

  /// The answers just given for private studysets, by the studyset, until
  /// they are stored: storing may wait for a sync, and what was answered
  /// holds at once.
  ValueListenable<Map<String, bool>> get answers => _answers;

  /// Answers for the private studyset [top], whether to [check] in it,
  /// until [store] has kept it; taken back if it can't.
  Future<void> answer(
    String top, {
    required bool check,
    required Future<void> Function() store,
  }) async {
    _answers.value = {..._answers.value, top: check};
    try {
      await store();
    } on Object catch (error, st) {
      log(
        'Storing the answer failed',
        name: 'Grammar',
        error: error,
        stackTrace: st,
      );
    } finally {
      _answers.value = {..._answers.value}..remove(top);
    }
  }

  /// Asks the instance, unless asked already; asks again after a failure.
  Future<void> look() => _asking ??= () async {
    try {
      _languages.value = (await _ask())?.toSet() ?? const {};
    } on Object catch (error) {
      log(
        'Asking which languages are checked failed',
        name: 'Grammar',
        error: error,
      );
      _asking = null;
    }
  }();

  /// Whether text in [language] (a tag, `de-AT`; none: recognised) can be
  /// checked: one of [languages] by its language alone, or any where none
  /// is said.
  bool checks(String? language) => switch (_languages.value) {
    null => false,
    final known when known.isEmpty => false,
    final known => switch (language?.trim()) {
      null || '' => true,
      final tag => known.contains(
        tag.split(RegExp('[-_]')).first.toLowerCase(),
      ),
    },
  };
}
