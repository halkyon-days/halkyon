import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:halkyone_core/halkyone_core.dart'
    show CoalescingRunner, StoredDocument;
import 'package:halkyone_halkyon_core/core/async/latest_value.dart';
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_gateway.dart'
    show CardRow;
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/model/practice_queue.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_study_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/kept_study_facts.dart';

/// The progress of every studyset of the person, by its id (decided
/// 2026-10-17): worked out once for all of them and kept while the person's
/// data is open, so the library, every studyset open and its topics show
/// it at once and share one working out, rather than each working out its
/// own after every change. It is worked out again after every change of
/// the studysets, their cards, notes, paths, PDFs, practice or reviews, or
/// of the study settings, one working out at a time, and when asked ([refresh]):
/// what is due moves on with the clock too.
///
/// What was last worked out is kept on the device too ([_kept]) and shown
/// as the app starts, until it is worked out anew, so that no tile is blank
/// meanwhile (6 Dec 2026).
///
/// Each card is counted on its study facts, kept on the device by its
/// revision ([KeptStudyFacts], ADR 0081, D3): a studyset whose cards are
/// all known is counted without reading them, one with a card changed or
/// new since is read whole, and its facts kept anew.
class StudysetProgressRepository({
  required final StudysetRepository _studysets,
  required final CardRepository _cards,
  required final NoteRepository _notes,
  required final LearningPathRepository _paths,
  required final PdfSourceRepository _pdfs,
  required final PracticeRepository _practice,
  required final ReviewRepository _reviews,
  required final SettingsRepository _settings,

  /// Where what was last worked out is kept on the device; nothing kept
  /// without.
  final StoredDocument? _kept,

  /// Where each card's study facts are kept on the device; in memory alone
  /// without.
  final StoredDocument? _facts,
}) {
  /// Each card's study facts, as last worked out.
  late final _studyFacts = KeptStudyFacts(_facts);

  /// The progress as last worked out, kept while anyone follows it;
  /// following it starts following what it is worked out from.
  late final _progress = LatestValue<Map<String, StudyProgress>>(_follow);

  /// What it follows, once something follows it.
  List<StreamSubscription<Object?>>? _following;

  /// The studysets and the study settings as last seen: following them
  /// anew anywhere hands every listener the same again, which changes
  /// nothing.
  List<Studyset>? _studysetsSeen;
  StudyOptions? _studySeen;

  /// What the progress was last worked out from, for [_showAtOnce].
  _Read? _lastRead;

  /// How often a change was shown at once ([_showAtOnce]): a working out
  /// begun before one is not shown.
  var _shownAtOnce = 0;

  /// Whether what was kept was shown, or need not be: only as the app
  /// starts, as later what is worked out is newer.
  var _keptDone = false;

  /// Works the progress out one run at a time: changes while it runs (a
  /// sync brings many) make one more run after it, not one each.
  late final _workOuts = CoalescingRunner(
    _workOut,
    // The last progress stands until the next change works it out.
    onError: (error, stackTrace) => reportError(
      'Working out the progress failed',
      name: 'Progress',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The progress of every studyset, by its id, now (once worked out) and
  /// after every change. A studyset deleted, or waiting in Recently
  /// deleted, has none.
  Stream<Map<String, StudyProgress>> watch() => _progress.stream;

  /// Works the progress out again: after studying, say, or as the day
  /// moves on.
  void refresh() => unawaited(_workOuts.run());

  /// Stops following changes.
  Future<void> dispose() async {
    for (final subscription
        in _following ?? const <StreamSubscription<Object?>>[]) {
      await subscription.cancel();
    }
    await _progress.close();
  }

  /// Follows what the progress is worked out from, whose first values work
  /// it out; already following, works it out again, as nothing is kept
  /// while nobody follows it.
  void _follow() {
    if (!_keptDone) {
      _keptDone = true;
      unawaited(_showKept());
    }
    if (_following != null) {
      refresh();
      return;
    }
    _following = [
      _studysets.watchAll().listen((studysets) {
        if (!_same(studysets, _studysetsSeen)) {
          _studysetsSeen = studysets;
          _showAtOnce(studysets);
          refresh();
        }
      }, onError: (Object _) {}),
      for (final changes in [
        _cards.changes,
        _notes.changes,
        _paths.changes,
        _pdfs.changes,
        _practice.changes,
        _reviews.changes,
      ])
        changes.listen((_) => refresh()),
      // The new cards a day of studysets without study options of their
      // own come from the settings.
      _settings.watch().listen((settings) {
        if (settings.study != _studySeen) {
          _studySeen = settings.study;
          refresh();
        }
      }, onError: (Object _) {}),
    ];
  }

  /// Works the progress out; nothing while nobody follows it.
  Future<void> _workOut() async {
    if (_progress.isClosed || !_progress.hasListener) {
      return;
    }
    final shownBefore = _shownAtOnce;
    final progress = await _progressNow();
    if (_shownAtOnce != shownBefore) {
      // Begun before a change shown at once since: the run after it,
      // already asked for, works it out with the change.
      return;
    }
    if (!_progress.isClosed && !_sameProgress(progress, _progress.value)) {
      _keptDone = true;
      _progress.add(progress);
      unawaited(_keep(progress));
    }
  }

  /// Shows the progress of [studysets] at once, from the cards and
  /// schedules last read, before it is worked out anew: a change of a
  /// studyset alone (its study options, where it sits, its archiving)
  /// changes none of them, and working it all out anew took 5 to 7 seconds
  /// on the developer's phone (F1 of their feedback, 18 Dec 2026). Nothing
  /// before anything was read.
  void _showAtOnce(List<Studyset> studysets) {
    final read = _lastRead;
    if (read == null || _progress.isClosed || !_progress.hasListener) {
      return;
    }
    _shownAtOnce++;
    final progress = _progressOf(studysets, read);
    if (!_sameProgress(progress, _progress.value)) {
      _keptDone = true;
      _progress.add(progress);
    }
  }

  /// Shows what was kept while nothing is worked out yet; nothing for what
  /// can't be read.
  Future<void> _showKept() async {
    final kept = await _readKept();
    if (kept != null &&
        !_progress.isClosed &&
        _progress.hasListener &&
        _progress.value == null) {
      _progress.add(kept);
    }
  }

  Future<Map<String, StudyProgress>?> _readKept() async {
    try {
      final text = await _kept?.read();
      if (text == null) {
        return null;
      }
      return switch (jsonDecode(text)) {
        {'format': 1, 'progress': final Map<String, Object?> progress} => {
          for (final MapEntry(:key, :value) in progress.entries)
            key: _decoded(value),
        },
        _ => null,
      };
    } on Object catch (error, st) {
      reportError(
        'The progress kept is unreadable',
        name: 'Progress',
        error: error,
        stackTrace: st,
      );
      return null;
    }
  }

  Future<void> _keep(Map<String, StudyProgress> progress) async {
    final kept = _kept;
    if (kept == null) {
      return;
    }
    try {
      await kept.write(
        jsonEncode({
          'format': 1,
          'progress': {
            for (final MapEntry(:key, :value) in progress.entries)
              key: _encoded(value),
          },
        }),
      );
    } on Object catch (error, st) {
      reportError(
        'Keeping the progress failed',
        name: 'Progress',
        error: error,
        stackTrace: st,
      );
    }
  }

  static Map<String, Object?> _encoded(StudyProgress p) => {
    'cards': p.cards,
    'due': p.due,
    'reviewsDue': p.reviewsDue,
    'mature': p.mature,
    'notes': p.notes,
    'paths': p.paths,
    'files': p.files,
    'practice': p.practice,
    'lastStudied': ?p.lastStudied?.microsecondsSinceEpoch,
  };

  static StudyProgress _decoded(Object? json) => switch (json) {
    {
      'cards': final int cards,
      'due': final int due,
      'reviewsDue': final int reviewsDue,
      'mature': final int mature,
      'notes': final int notes,
      'paths': final int paths,
      'files': final int files,
    } =>
      StudyProgress(
        cards: cards,
        due: due,
        reviewsDue: reviewsDue,
        mature: mature,
        notes: notes,
        paths: paths,
        files: files,
        // none in what was kept before practice was counted
        practice: switch (json['practice']) {
          final int practice => practice,
          _ => 0,
        },
        lastStudied: switch (json['lastStudied']) {
          final int us => DateTime.fromMicrosecondsSinceEpoch(us, isUtc: true),
          _ => null,
        },
      ),
    _ => throw FormatException("not a studyset's progress: $json"),
  };

  Future<Map<String, StudyProgress>> _progressNow() async {
    final all = _studysetsSeen = await _studysets.all();
    final notes = await _notes.countsByStudyset();
    final paths = await _paths.countsByStudyset();
    final files = await _pdfs.countsByStudyset();
    // Practice scenarios, in the order they come, of the few with any.
    final scenariosIn = {
      for (final id in (await _practice.scenarioCountsByStudyset()).keys)
        id: [for (final each in await _practice.scenariosOf(id)) each.id],
    };
    final study = _studySeen = (await _settings.read()).study;
    // Each studyset's cards counted once, though they count for every
    // studyset above them too; every schedule worked out at once.
    final known = await _studyFacts.read();
    final facts = <String, KeptFacts>{};
    final cardsIn = <String, List<_Counted>>{
      for (final studyset in all)
        studyset.id: await _counted(studyset.id, known, facts),
    };
    unawaited(_studyFacts.keep(facts));
    // Each on the schedule a session studies it on: a card written by hand
    // falls due as written.
    final schedules = await _reviews.schedulesInModes({
      for (final cards in cardsIn.values)
        for (final card in cards) card.id: studyModeOf(card.facts, study),
    });
    final practised = scenariosIn.isEmpty
        ? const <String, CardSchedule>{}
        : await _reviews.schedulesOf([
            for (final ids in scenariosIn.values) ...ids,
          ], mode: StudyMode.practice);
    final read = _lastRead = (
      cardsIn: cardsIn,
      schedules: schedules,
      notes: notes,
      paths: paths,
      files: files,
      scenariosIn: scenariosIn,
      practised: practised,
      study: study,
    );
    return _progressOf(all, read);
  }

  /// The progress of the studysets [all] from what was [read] of their
  /// cards, schedules and content, as things are now.
  static Map<String, StudyProgress> _progressOf(
    List<Studyset> all,
    _Read read,
  ) {
    final (
      :cardsIn,
      :schedules,
      :notes,
      :paths,
      :files,
      :scenariosIn,
      :practised,
      :study,
    ) = read;
    final now = clock.now().toUtc();
    final startOfToday = startOfLocalDay(now);
    final options = {
      for (final studyset in all)
        studyset.id:
            studyset.content.studyOptions ??
            StudysetStudyOptions(newPerDay: study.newPerDay),
    };
    final byId = {for (final studyset in all) studyset.id: studyset};
    final buried = {
      for (final cards in cardsIn.values)
        for (final card in cards)
          if (card.buriedAt case final at? when !at.isBefore(startOfToday))
            card.id,
    };
    return {
      for (final studyset in all)
        studyset.id: () {
          // What a session on the studyset would study; an archived one
          // rests, paused, and still counts all it holds.
          final studied = studyset.isArchived
              ? subtreeOf(studyset.id, all)
              : studiedIn(studyset.id, all);
          final groups = [
            for (final id in studied)
              [for (final card in cardsIn[id] ?? const <_Counted>[]) card.id],
          ];
          final scenarios = [
            for (final id in studied) scenariosIn[id] ?? const <String>[],
          ];
          return studyProgress(
            groups: groups,
            options: [for (final id in studied) options[id]!],
            schedules: schedules,
            now: now,
            startOfToday: startOfToday,
            setAside: buried,
          ).withContent(
            notes: studied.fold(0, (sum, id) => sum + (notes[id] ?? 0)),
            paths: studied.fold(0, (sum, id) => sum + (paths[id] ?? 0)),
            files: studied.fold(0, (sum, id) => sum + (files[id] ?? 0)),
            practice: scenarios.every((ids) => ids.isEmpty)
                ? 0
                : practiceQueue(
                    groups: scenarios,
                    options: [
                      for (final id in studied) byId[id]?.content.studyOptions,
                    ],
                    schedules: practised,
                    now: now,
                  ).length,
            lastPractised: _latestRating(scenarios, practised),
          );
        }(),
    };
  }

  /// When one of [scenarios] was last rated, by their [schedules]; null when
  /// none was.
  static DateTime? _latestRating(
    List<List<String>> scenarios,
    Map<String, CardSchedule> schedules,
  ) {
    DateTime? latest;
    for (final id in scenarios.expand((ids) => ids)) {
      final at = schedules[id]?.lastReviewedAt;
      if (at != null && (latest == null || at.isAfter(latest))) {
        latest = at;
      }
    }
    return latest;
  }

  /// The cards of [studysetId] to count, from their facts [known] where every
  /// one's revision is, else read whole; each one's facts put into [facts].
  /// A card that can't be read counts nowhere, as before.
  Future<List<_Counted>> _counted(
    String studysetId,
    Map<String, KeptFacts> known,
    Map<String, KeptFacts> facts,
  ) async {
    final rows = await _cards.rowsOf(studysetId);
    final fromKept = <_Counted>[];
    for (final row in rows) {
      final kept = known[row.id];
      if (row.heads case final heads?
          when kept != null && sameHeads(heads, kept.heads)) {
        if (kept.facts case final cardFacts?) {
          fromKept.add((id: row.id, buriedAt: row.buriedAt, facts: cardFacts));
        }
      } else {
        // one changed, new or diverged: the studyset read whole
        return await _readWhole(studysetId, rows, facts);
      }
    }
    for (final row in rows) {
      facts[row.id] = known[row.id]!;
    }
    return fromKept;
  }

  /// The cards of [studysetId] read whole, [rows] its rows as just read;
  /// each one's facts put into [facts].
  Future<List<_Counted>> _readWhole(
    String studysetId,
    List<CardRow> rows,
    Map<String, KeptFacts> facts,
  ) async {
    final cards = await _cards.cardsOf(studysetId);
    for (final row in rows) {
      // one that couldn't be read, known as such until it changes
      if (row.heads case final heads?) {
        facts[row.id] = (heads: heads, facts: null);
      }
    }
    final counted = <_Counted>[];
    for (final card in cards) {
      final cardFacts = studyFactsOf(card.content);
      facts[card.id] = (heads: card.heads, facts: cardFacts);
      counted.add((id: card.id, buriedAt: card.buriedAt, facts: cardFacts));
    }
    return counted;
  }

  /// Whether [a] and [b] hold the same progress of the same studysets.
  static bool _sameProgress(
    Map<String, StudyProgress> a,
    Map<String, StudyProgress>? b,
  ) =>
      b != null &&
      a.length == b.length &&
      a.entries.every((entry) => b[entry.key] == entry.value);

  /// Whether [a] and [b] hold the same studysets, alike, in the same order.
  static bool _same(List<Studyset> a, List<Studyset>? b) {
    if (b == null || a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

/// A card as the progress counts it: its id, when it was buried, and the
/// facts its study mode is worked out from.
typedef _Counted = ({String id, DateTime? buriedAt, CardStudyFacts facts});

/// What the progress is worked out from besides the studysets: each
/// studyset's cards, their schedules, how many notes, paths and files each
/// holds, each one's practice scenarios in order with their schedules, and
/// the study settings.
typedef _Read = ({
  Map<String, List<_Counted>> cardsIn,
  Map<String, CardSchedule> schedules,
  Map<String, int> notes,
  Map<String, int> paths,
  Map<String, int> files,
  Map<String, List<String>> scenariosIn,
  Map<String, CardSchedule> practised,
  StudyOptions study,
});
