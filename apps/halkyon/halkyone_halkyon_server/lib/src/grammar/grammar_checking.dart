import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/grammar/language_tool.dart';
import 'package:serverpod/serverpod.dart';

/// Checking spelling and grammar on this instance (ADR 0024), through its
/// LanguageTool where it has one: which languages it checks, and checks for
/// a person, as often as [perMinute] allows. Neither the text nor what was
/// found is kept or logged; the counts live in memory alone.
class GrammarChecking {
  GrammarChecking({this.languageTool});

  /// The checking of [pod], made the first time it is asked for, from the
  /// operator's `LANGUAGETOOL_URL` (empty: none). Tests set their own.
  factory GrammarChecking.of(Serverpod pod) => _ofPod[pod] ??= GrammarChecking(
    languageTool: switch (Platform.environment['LANGUAGETOOL_URL']?.trim()) {
      final url? when url.isNotEmpty => LanguageTool(Uri.parse(url)),
      _ => null,
    },
  );
  static final _ofPod = Expando<GrammarChecking>('Grammar checking');

  /// Makes [checking] the one of [pod].
  static void use(Serverpod pod, GrammarChecking checking) =>
      _ofPod[pod] = checking;

  /// The instance's LanguageTool; none: it checks nothing.
  final LanguageTool? languageTool;

  /// The longest text one check takes, in UTF-16 code units: a paragraph
  /// of a note at most, as the app checks one at a time.
  static const maxText = 20000;

  /// The most checks a person may ask for in a minute. The app checks a
  /// paragraph once its writer pauses, and only those that changed.
  static const perMinute = 60;

  List<String>? _codes;
  DateTime? _lookedAt;
  Future<void>? _looking;
  Timer? _again;
  final _asked = HashMap<UuidValue, Queue<DateTime>>();

  /// How long a look at the languages counts.
  static const _fresh = Duration(hours: 1);

  /// How soon a look LanguageTool didn't answer is tried again: it takes
  /// a minute to start, and a server started beside it looks at once, and
  /// apps keep the languages they were told.
  static const _retry = Duration(minutes: 1);

  /// The languages checked here (`de`, `ja`); null without a LanguageTool,
  /// or while it hasn't answered. Looks again in the background once the
  /// last look is an hour old, and never waits.
  List<String>? get languages {
    if (_lookedAt case final lookedAt?
        when clock.now().difference(lookedAt) > _fresh) {
      unawaited(look());
    }
    return switch (_codes) {
      final codes? => checkedLanguages(codes),
      null => null,
    };
  }

  /// Asks LanguageTool which languages it checks; one look at a time. A
  /// failed look forgets none it knew, and looks again after [_retry],
  /// until LanguageTool answers.
  Future<void> look() => _looking ??= () async {
    _again?.cancel();
    try {
      _codes = await languageTool?.languages() ?? _codes;
    } on LanguageToolFailed {
      _again = Timer(_retry, () => unawaited(look()));
    } finally {
      _lookedAt = clock.now();
      _looking = null;
    }
  }();

  /// What LanguageTool finds in [text] of [person], checked in [language]
  /// (a language tag, `de` or `en-GB`; none: the one it recognises).
  /// Refused without a LanguageTool or when it fails (`unavailable`), for a
  /// language it lacks, a text longer than [maxText] and more than
  /// [perMinute] checks in the last minute; an empty text needs no check.
  Future<GrammarCheck> check(
    UuidValue person,
    String text, {
    String? language,
  }) async {
    final languageTool = this.languageTool;
    if (languageTool == null) {
      throw GrammarRefusedException(reason: GrammarRefusal.unavailable);
    }
    if (text.length > maxText) {
      throw GrammarRefusedException(reason: GrammarRefusal.tooLong);
    }
    if (text.trim().isEmpty) {
      return GrammarCheck(
        matches: const [],
        language: language ?? '',
        truncated: false,
      );
    }
    if (_codes == null) {
      await look();
    }
    final codes = _codes;
    if (codes == null) {
      throw GrammarRefusedException(reason: GrammarRefusal.unavailable);
    }
    final code = languageToolCode(language, codes);
    if (code == null) {
      throw GrammarRefusedException(reason: GrammarRefusal.unknownLanguage);
    }
    _count(person);
    try {
      return await languageTool.check(text, code);
    } on LanguageToolFailed {
      throw GrammarRefusedException(reason: GrammarRefusal.unavailable);
    }
  }

  /// Counts a check of [person]'s, refusing it beyond [perMinute] in the
  /// last minute.
  void _count(UuidValue person) {
    final now = clock.now();
    final asked = _asked.putIfAbsent(person, Queue.new);
    while (asked.isNotEmpty &&
        now.difference(asked.first) >= const Duration(minutes: 1)) {
      asked.removeFirst();
    }
    if (asked.length >= perMinute) {
      throw GrammarRefusedException(reason: GrammarRefusal.tooOften);
    }
    asked.addLast(now);
    // Those who checked nothing for a minute are forgotten.
    _asked.removeWhere(
      (_, times) =>
          times.isEmpty ||
          now.difference(times.last) >= const Duration(minutes: 1),
    );
  }
}
