import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/core/chinese/pinyin_input.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_study_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/example_word.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/round_order.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/vocabulary_quiz.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/exam_coverage.dart';

/// A study session over a studyset with everything inside it, but for
/// archived studysets (`studiedIn`), and of those cards the ones with any of
/// the tags the person's settings choose for the studyset; in rounds of the
/// settings' cards per round.
///
/// Spaced repetition takes a round from the study queue, in the order the
/// settings ask for, and shows its cards until each is a day or more away:
/// a card rated lower comes back when due in this round. Cramming walks
/// every card once, round after round, its ratings moving no schedule.
/// Cards that ask their back (settings) use their schedule back to front.
class StudySessionBloc(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final CardDeletions _deletions,
  final ReviewRepository _reviews,
  final TagRepository _tags,
  final LearningPathRepository _paths,
  final SettingsRepository _settings,
  final String _studysetId, {

  /// Shuffles a random order; given for tests.
  math.Random? random,

  /// What a study button asks of this session; the settings alone without.
  StudyFocus? focus,
}) extends Bloc<StudySessionEvent, StudySessionState> {
  this : super(const StudySessionStateLoading()) {
    on<StudySessionEventStarted>((event, emit) => _startSession(emit));
    on<StudySessionEventSettingsChanged>((event, emit) => _startSession(emit));
    on<StudySessionEventContinued>((event, emit) => _startRound(emit));
    on<StudySessionEventRetried>((event, emit) => _startSession(emit));
    on<StudySessionEventReviewFirstChosen>((event, emit) {
      _clearingBacklog = true;
      return _startRound(emit);
    });
    // A round's worth at a time, offered again once it is done (the
    // developer's, 18 Dec 2026).
    on<StudySessionEventMoreNewChosen>((event, emit) {
      _extraNew = _options.cardsPerRound;
      return _startRound(emit);
    });
    on<StudySessionEventReviewAheadChosen>((event, emit) {
      _aheadUntil = _aheadHorizon(clock.now().toUtc());
      return _startRound(emit);
    });
    on<StudySessionEventLearnAnywayChosen>((event, emit) {
      _learnAnyway = true;
      return _startRound(emit);
    });
    on<StudySessionEventAnswerShown>(
      (event, emit) => _showAnswer(emit, shown: true),
    );
    on<StudySessionEventAnswerToggled>(
      (event, emit) => _showAnswer(emit, toggle: true),
    );
    on<StudySessionEventRated>(_onRated);
    on<StudySessionEventMoved>(_onMoved);
    on<StudySessionEventTagsChanged>(_onTagsChanged);
    on<StudySessionEventLockToggled>(_onLockToggled);
    on<StudySessionEventUndone>(_onUndone);
    on<StudySessionEventBuried>(_onBuried);
    on<StudySessionEventUnburied>(
      (event, emit) =>
          _undoStepOn(emit, event.cardId, (step) => step is _Buried),
    );
    on<StudySessionEventCardEdited>(_onCardEdited);
    on<StudySessionEventReported>(_onReported);
    on<StudySessionEventCardDeleted>(_onCardDeleted);
    on<StudySessionEventDeleteUndone>(
      (event, emit) =>
          _undoStepOn(emit, event.cardId, (step) => step is _Deleted),
    );
    on<StudySessionEventBackFirstToggled>(_onBackFirstToggled);
  }

  final math.Random _random = random ?? math.Random();

  /// Past the day's limits, for this session alone, the studyset's options
  /// as they are (the developer's list of 17 Dec 2026, as Anki's custom
  /// study): how many more new cards, and until when reviews come early,
  /// a round's worth for the round they bring, which its end takes back,
  /// offering them again (the developer's, 18 Dec 2026).
  var _extraNew = 0;
  DateTime? _aheadUntil;

  /// The cards that came only past the limits, whose pills show it.
  final _extras = <String>{};

  StudyFocus? _focus = focus;

  // The round under way.
  var _options = const StudyOptions();
  var _round = <String>[];
  var _cardsById = <String, Card>{};

  /// The words of the studied studysets, whatever the tags chosen: the
  /// examples a character's answer shows.
  var _words = <ExampleWord>[];

  /// The studyset each card of the session is in.
  final _studysetOf = <String, String>{};

  /// The language of the studied studyset's fronts (BCP 47), its own or
  /// inherited, as its screen is set in: only a Chinese word's reading is
  /// pinyin.
  String? _frontLanguage;

  /// The tags of the session's cards.
  var _tagging = Tagging.empty;

  /// The cards set aside for the day: they aren't studied.
  var _setAside = <String>{};

  /// What wrong answers are drawn from, while words are quizzed.
  var _pools = const QuizPools(meanings: [], readings: [], expressions: []);

  /// The regions the round's map questions point at, which a map opens
  /// around: on Japan when they are all prefectures.
  var _mapRegions = <String>{};

  final _ratings = <String, Rating>{};
  final _graduated = <String>{};
  var _cramIndex = 0;
  var _tagFilterCount = 0;

  /// The cards crammed in earlier rounds of this session.
  final _crammed = <String>{};

  /// Whether the session studies the reviews due across every tag first,
  /// as the person chose, the tags chosen applying again once none is.
  var _clearingBacklog = false;

  /// Whether the person chose to learn new cards of the tags chosen while
  /// reviews of others are due.
  var _learnAnyway = false;

  /// The steps of the session that can be taken back, the last on top:
  /// every rating, burial and deletion since the screen opened. A card
  /// deleted waits until the session ends ([close]).
  final _steps = <_Step>[];

  /// Counts the sessions and rounds begun, so that a step knows whether it
  /// was taken in the one under way.
  var _sessionNumber = 0;
  var _roundNumber = 0;

  // How the session goes, over all its rounds: when it began, every rating
  // given, and the cards done.
  var _startedAt = DateTime.utc(0);

  /// Since when the screen is locked; null while it isn't. Time locked
  /// doesn't count to the session's.
  DateTime? _lockedAt;
  final _given = <Rating>[];
  final _done = <String>{};

  // Each studyset's cards in the round under way, in tree order, with each
  // one's study options, and the order the studied studyset asks for.
  var _groupIds = <List<String>>[];
  var _groupOptions = <StudysetStudyOptions>[];
  var _order = NewCardOrder.reviewsFirst;

  /// The settings' write of the side last turned to, while under way: a
  /// round read meanwhile waits for it.
  Future<void> _turnSaved = Future.value();

  /// The round being worked out anew after a turn, while under way.
  Future<void> _turnRebuilt = Future.value();

  /// Counts the turns, so that a round worked out for one turned again
  /// since is dropped.
  var _turns = 0;

  /// Once the round worked out after a turn is in place: what changes the
  /// round waits for it.
  Future<void> _roundSettled() async {
    while (true) {
      final rebuilt = _turnRebuilt;
      await rebuilt;
      if (identical(rebuilt, _turnRebuilt)) {
        return;
      }
    }
  }

  /// Asks the back first, or the front again: at once, as Vaia does (the
  /// developer's, 17 Nov 2026). The card on screen turns, asking its other
  /// side anew and rated on that side's schedule, as every card asked so
  /// is; the settings are written meanwhile, and the rest of the round is
  /// worked out anew on those schedules behind it, what the round did kept. A session focused on a
  /// side turns for itself, the settings staying as they are.
  Future<void> _onBackFirstToggled(
    StudySessionEventBackFirstToggled event,
    Emitter<StudySessionState> emit,
  ) async {
    await _roundSettled();
    final showing = state;
    if (showing is! StudySessionStateShowing) {
      // No card on screen to turn: read anew, the settings turned first.
      await _turnSaved;
      if (_focus case final focus? when focus.backFirst != null) {
        _focus = focus.turned();
      } else {
        await _settings.update(
          (settings) => settings.withStudy(
            settings.study.copyWith(backFirst: !settings.study.backFirst),
          ),
        );
      }
      await _startSession(emit);
      return;
    }
    final backFirst = !_options.backFirst;
    if (_focus case final focus? when focus.backFirst != null) {
      _focus = focus.turned();
    } else {
      _turnSaved = _turnSaved.then((_) => _saveBackFirst(backFirst));
    }
    _options = _options.copyWith(backFirst: backFirst);
    final id = showing.card.id;
    final now = clock.now().toUtc();
    if (_options.mode == LearnMode.cram) {
      // Cramming begins again with every card, the other way round: but
      // for this round's, those crammed before are new to the session.
      _crammed
        ..clear()
        ..addAll(_round);
      emit(_showing(id, now, schedule: null));
      return;
    }
    final turn = ++_turns;
    final round = _roundNumber;
    final rebuilt = Completer<void>();
    _turnRebuilt = rebuilt.future;
    try {
      emit(_showing(id, now, schedule: (await _schedules([id]))[id]));
    } on Exception catch (error) {
      log('Turning the card failed', name: 'Study', error: error);
      emit(const StudySessionStateFailed());
      rebuilt.complete();
      return;
    }
    try {
      final schedules = await _schedules([..._cardsById.keys]);
      if (isClosed || turn != _turns || round != _roundNumber) {
        return;
      }
      var queue = _queue(schedules, now);
      if (_clearingBacklog) {
        queue = [
          for (final each in queue)
            if (!(schedules[each]?.isNew ?? true)) each,
        ];
      }
      // The round goes on (the developer's, 1 Dec 2026: it had started
      // afresh, its progress gone): the cards done stay done, the card on
      // screen comes next, then those rated to come again, then the new
      // side's queue fills what is left of the round.
      final done = _round.where(_graduated.contains).toList();
      final again = [
        for (final each in _round)
          if (each != id &&
              !_graduated.contains(each) &&
              _ratings.containsKey(each))
            each,
      ];
      final taken = {...done, id, ...again};
      _round = [
        ...done,
        id,
        ...again,
        ...queue
            .where((each) => !taken.contains(each))
            .take(
              math.max(
                0,
                _options.cardsPerRound - done.length - 1 - again.length,
              ),
            ),
      ];
      if (state case final StudySessionStateShowing shown
          when shown.card.id == id) {
        _reshow(emit, shown);
      }
    } on Exception catch (error) {
      // The round goes on as it was, the card on screen turned.
      log('Working out the round turned failed', name: 'Study', error: error);
    } finally {
      rebuilt.complete();
    }
  }

  /// Keeps in the settings whether cards ask their back first.
  Future<void> _saveBackFirst(bool backFirst) async {
    try {
      await _settings.update(
        (settings) =>
            settings.withStudy(settings.study.copyWith(backFirst: backFirst)),
      );
    } on Exception catch (error) {
      log('Keeping the side turned to failed', name: 'Study', error: error);
    }
  }

  /// Begins the session anew: from now, with nothing rated yet.
  Future<void> _startSession(Emitter<StudySessionState> emit) {
    _sessionNumber++;
    _startedAt = clock.now().toUtc();
    _lockedAt = null;
    _clearingBacklog = false;
    _learnAnyway = false;
    _given.clear();
    _done.clear();
    // Cramming begins again with every card: turned to the other side, or
    // with other settings, those crammed before are new to this session.
    _crammed.clear();
    return _startRound(emit);
  }

  /// Starts a round, or says that it couldn't be read.
  Future<void> _startRound(Emitter<StudySessionState> emit) async {
    try {
      await _readRound(emit);
    } on Exception catch (error) {
      log('Starting a round failed', name: 'Study', error: error);
      emit(const StudySessionStateFailed());
    }
  }

  Future<void> _readRound(Emitter<StudySessionState> emit) async {
    emit(StudySessionStateLoading(backFirst: _options.backFirst));
    // A side turned to is in the settings first.
    await _turnSaved;
    _options = (await _settings.read()).study;
    if (_focus case final focus?) {
      _options = _options.copyWith(
        backFirst: focus.backFirst,
        mode: focus.cram ? LearnMode.cram : null,
      );
    }
    _roundNumber++;
    _ratings.clear();
    _graduated.clear();
    _cramIndex = 0;
    final groups = await _groups(filtered: !_clearingBacklog);
    _cardsById = {
      for (final group in groups)
        for (final card in group) card.id: card,
    };
    _tagging = await _tags.read();
    _frontLanguage = languagesOf(_studysetId, await _studysets.all()).front;
    final now = clock.now().toUtc();
    _pools = QuizPools.of([for (final card in _cardsById.values) card.content]);
    _mapRegions = {
      for (final card in _cardsById.values) ?card.content.mapRegion,
    };
    _setAside = _buriedOf(_cardsById.values, now);
    if (_options.mode == LearnMode.cram) {
      _clearingBacklog = false;
      final all = [
        for (final group in groups)
          for (final card in group)
            if (!_crammed.contains(card.id) && !_setAside.contains(card.id))
              card.id,
      ];
      _round = _ordered(all).take(_options.cardsPerRound).toList();
      if (_round.isEmpty) {
        emit(
          StudySessionStateNothing(
            backFirst: _options.backFirst,
            canUndo: _steps.isNotEmpty,
          ),
        );
        return;
      }
      _crammed.addAll(_round);
      emit(_showing(_round.first, now, schedule: null));
      return;
    }
    final schedules = await _schedules([..._cardsById.keys]);
    _groupIds = [
      for (final group in groups) [for (final card in group) card.id],
    ];
    var queue = _queue(schedules, now);
    if (_extraNew > 0 || _aheadUntil != null) {
      final within = _queue(schedules, now, pastLimits: false).toSet();
      _extras.addAll(queue.where((id) => !within.contains(id)));
    }
    bool isNew(String id) => schedules[id]?.isNew ?? true;
    if (_clearingBacklog) {
      queue = [
        for (final id in queue)
          if (!isNew(id)) id,
      ];
      if (queue.isEmpty) {
        // The backlog is clear: the tags chosen apply again.
        _clearingBacklog = false;
        await _readRound(emit);
        return;
      }
    } else if (_tagFilterCount > 0 && !_learnAnyway) {
      final news = queue.where(isNew).length;
      if (news > 0) {
        final reviews = await _reviewsDueAcrossTags(now);
        if (reviews.any((id) => !_cardsById.containsKey(id))) {
          emit(
            StudySessionStateReviewsDue(
              reviews: reviews.length,
              news: news,
              backFirst: _options.backFirst,
            ),
          );
          return;
        }
      }
    }
    _round = queue.take(_options.cardsPerRound).toList();
    if (_round.isEmpty) {
      final upcoming = [
        for (final schedule in schedules.values) ?schedule.due,
      ]..sort();
      final past = _pastLimits(schedules, now);
      emit(
        StudySessionStateNothing(
          next: upcoming.firstOrNull,
          backFirst: _options.backFirst,
          canUndo: _steps.isNotEmpty,
          moreNew: past.moreNew,
          ahead: past.ahead,
        ),
      );
      return;
    }
    await _showNext(emit, now);
  }

  /// The cards due for review in the studysets studied at [now], whatever
  /// their tags.
  Future<List<String>> _reviewsDueAcrossTags(DateTime now) async {
    final all = await _studysets.all();
    final studied = _focus?.topics == false
        ? [_studysetId]
        : studiedIn(_studysetId, all);
    final groups = [
      for (final id in studied)
        [
          for (final card in await _cards.cardsOf(id))
            if (!_deletions.pending.contains(card.id)) card,
        ],
    ];
    final ids = [
      for (final group in groups)
        for (final card in group) card.id,
    ];
    final schedules = await _reviews.schedulesOf(ids);
    return [
      for (final id in studyQueue(
        groups: [
          for (final group in groups) [for (final card in group) card.id],
        ],
        options: _groupOptions,
        schedules: schedules,
        now: now,
        startOfToday: startOfLocalDay(now),
        setAside: _buriedOf([for (final group in groups) ...group], now),
      ))
        if (!(schedules[id]?.isNew ?? true)) id,
    ];
  }

  /// Of [cards], those buried for the local day [now] is in.
  static Set<String> _buriedOf(Iterable<Card> cards, DateTime now) {
    final startOfToday = startOfLocalDay(now);
    return {
      for (final card in cards)
        if (card.isBuried(startOfToday)) card.id,
    };
  }

  /// The study queue of the round's studysets with their [schedules] at
  /// [now]; past the day's limits as far as the person chose, unless
  /// [pastLimits] is false.
  List<String> _queue(
    Map<String, CardSchedule> schedules,
    DateTime now, {
    bool pastLimits = true,
    int extraNew = 0,
    DateTime? aheadUntil,
  }) => studyQueue(
    groups: _groupIds,
    options: _groupOptions,
    order: _order,
    // Shuffled within reviews and new cards, so that the studyset's
    // order between them holds.
    shuffle: _options.effectiveOrder == StudyOrder.random ? _random : null,
    schedules: schedules,
    now: now,
    startOfToday: startOfLocalDay(now),
    setAside: _setAside,
    extraNew: pastLimits ? _extraNew + extraNew : 0,
    reviewAheadUntil: pastLimits ? aheadUntil ?? _aheadUntil : null,
    reviewAheadMost: _options.cardsPerRound,
  );

  /// What going on past the day's limits would bring once nothing is left
  /// within them: how many more new cards, and how many reviews ahead;
  /// none while cramming, which knows no limits.
  ({int moreNew, int ahead}) _pastLimits(
    Map<String, CardSchedule> schedules,
    DateTime now,
  ) {
    if (_options.mode == LearnMode.cram) {
      return (moreNew: 0, ahead: 0);
    }
    bool isNew(String id) => schedules[id]?.isNew ?? true;
    return (
      moreNew: _queue(
        schedules,
        now,
        extraNew: _options.cardsPerRound,
      ).where(isNew).length,
      ahead: _queue(
        schedules,
        now,
        aheadUntil: _aheadHorizon(now),
      ).where((id) => !isNew(id)).length,
    );
  }

  /// How far reviewing ahead reaches: the end of the local tomorrow.
  static DateTime _aheadHorizon(DateTime now) {
    final local = now.toLocal();
    return DateTime(local.year, local.month, local.day + 2).toUtc();
  }

  /// The cards of every studyset studied, each studyset's in order, with
  /// the tags chosen for the studyset applied: by the focus, if any, else
  /// by the settings. Takes each one's study options along: its own, else
  /// the settings' new cards a day.
  Future<List<List<Card>>> _groups({bool filtered = true}) async {
    if (_focus?.exam ?? false) {
      if (await _examGroups() case final groups?) {
        return groups;
      }
    }
    final tagged = filtered ? await _cardsWithChosenTags() : null;
    if (!filtered) {
      _tagFilterCount = 0;
    }
    final all = await _studysets.all();
    final studied = _focus?.topics == false
        ? [_studysetId]
        : studiedIn(_studysetId, all);
    StudysetStudyOptions? optionsOf(String id) =>
        all.where((each) => each.id == id).firstOrNull?.content.studyOptions;
    _groupOptions = [
      for (final id in studied)
        optionsOf(id) ?? StudysetStudyOptions(newPerDay: _options.newPerDay),
    ];
    _order = optionsOf(_studysetId)?.order ?? NewCardOrder.reviewsFirst;
    _studysetOf.clear();
    final groups = <List<Card>>[];
    final words = <ExampleWord>[];
    for (final studysetId in studied) {
      final read = [
        for (final card in await _cards.cardsOf(studysetId))
          if (!_deletions.pending.contains(card.id)) card,
      ];
      words.addAll([
        for (final card in read)
          if (card.content.type == CardType.vocabulary)
            (cardId: card.id, studysetId: studysetId, content: card.content),
      ]);
      final group = [
        for (final card in read)
          if (tagged == null || tagged.contains(card.id)) card,
      ];
      for (final card in group) {
        _studysetOf[card.id] = studysetId;
      }
      groups.add(group);
    }
    _words = words;
    return groups;
  }

  /// For a session studying for the exam the person prepares for in the
  /// studyset: what the exam's plan covers, as one group whose new cards
  /// a day are the pace that gets them through by the exam (`examPace`);
  /// null without an exam, with one whose day is over, or with one its
  /// studyset no longer plans for: the session then studies as usual.
  Future<List<List<Card>>?> _examGroups() async {
    final all = await _studysets.all();
    final choice = all
        .where((each) => each.id == _studysetId)
        .firstOrNull
        ?.content
        .exam;
    if (choice == null || choice.isPastAt(clock.now())) {
      return null;
    }
    final coverage = ExamCoverage(
      studysets: _studysets,
      cards: _cards,
      tags: _tags,
      paths: _paths,
    );
    final plan = await coverage.planOf(_studysetId, choice.plan);
    if (plan == null) {
      return null;
    }
    final covered = [
      for (final each in await coverage.cardsOf(_studysetId, plan))
        if (!_deletions.pending.contains(each.card.id)) each,
    ];
    final schedules = await _reviews.schedulesOf([
      for (final (studysetId: _, :card) in covered) card.id,
    ]);
    final now = clock.now();
    final startOfToday = startOfLocalDay(now);
    // The pace as the day began: the new cards started today count among
    // those it spreads, and against the day's limit.
    final pace = examPace(
      today: now,
      examDate: choice.date,
      newCards: covered.where((each) {
        final schedule = schedules[each.card.id];
        return (schedule?.isNew ?? true) ||
            schedule?.firstReviewedAt?.isBefore(startOfToday) == false;
      }).length,
      stepsLeft: 0,
      pagesLeft: 0,
    );
    _tagFilterCount = 0;
    _groupOptions = [
      // Reviews as many as are due ([StudysetStudyOptions.reviewsPerDay]'s
      // default); no new cards left asks for no limit, which starts none.
      StudysetStudyOptions(newPerDay: pace.newPerDay),
    ];
    _order =
        all
            .where((each) => each.id == _studysetId)
            .firstOrNull
            ?.content
            .studyOptions
            ?.order ??
        NewCardOrder.reviewsFirst;
    _studysetOf.clear();
    for (final (:studysetId, :card) in covered) {
      _studysetOf[card.id] = studysetId;
    }
    _words = [
      for (final (:studysetId, :card) in covered)
        if (card.content.type == CardType.vocabulary)
          (cardId: card.id, studysetId: studysetId, content: card.content),
    ];
    return [
      [for (final (studysetId: _, :card) in covered) card],
    ];
  }

  /// [ids] in the order the settings ask for.
  List<String> _ordered(List<String> ids) => switch (_options.effectiveOrder) {
    StudyOrder.oldestFirst => ids,
    StudyOrder.newestFirst => ids.reversed.toList(),
    StudyOrder.random => [...ids]..shuffle(_random),
  };

  /// The ids of the cards with any of the tags chosen for the studyset, or
  /// null to study every card: when none are chosen, or none of those chosen
  /// exists any more.
  Future<Set<String>?> _cardsWithChosenTags() async {
    final chosen = switch (_focus?.tag) {
      final tag? => [tag],
      null => (await _settings.read()).studyTagsOf(_studysetId),
    };
    _tagFilterCount = 0;
    if (chosen.isEmpty) {
      return null;
    }
    final tagging = await _tags.read();
    final ids = tagging.idsOf(chosen);
    _tagFilterCount = ids.length;
    if (ids.isEmpty) {
      return null;
    }
    return {for (final id in ids) ...tagging.cardsWith(id)};
  }

  /// Whether [card] is written by hand in this session.
  bool _writes(Card card) => writtenByHand(card.content, _options);

  /// Whether [card] asks its back in this session.
  bool _asksBack(Card card) => asksBack(card.content, _options);

  /// How [card] is studied in this session.
  StudyMode _modeOf(Card card) => _options.mode == LearnMode.cram
      ? StudyMode.cram
      : scheduleModeOf(card.content, _options);

  /// The schedules of [ids], each in the direction its card is studied:
  /// written by hand, back first or front first.
  Future<Map<String, CardSchedule>> _schedules(
    List<String> ids, {
    Iterable<Review> pending = const [],
  }) => _reviews.schedulesAsStudied(
    [for (final id in ids) _cardsById[id]!],
    _options,
    pending: pending,
  );

  /// Shows the round's next card: the first of those to come, in the
  /// round's order, whether or not its time has come (decided 2026-10-16);
  /// with none, the round is done.
  Future<void> _showNext(Emitter<StudySessionState> emit, DateTime now) async {
    final next = _round.where((id) => !_graduated.contains(id)).firstOrNull;
    if (next == null) {
      emit(await _roundDone());
      return;
    }
    emit(_showing(next, now, schedule: (await _schedules([next]))[next]));
  }

  /// Whether [card]'s reading is to be typed: a word with Han characters
  /// read in kana (Japanese) or in pinyin (a studyset in Chinese; a
  /// Japanese word's romaji isn't typed), asked front first, while the
  /// person types readings and isn't quizzed. A Korean word's reading, its
  /// pronunciation in Hangul, isn't typed.
  bool _typesReading(Card card) =>
      _options.typeReadings &&
      !_options.quizVocabulary &&
      !_writes(card) &&
      card.content.type == CardType.vocabulary &&
      card.content.reading.trim().isNotEmpty &&
      (_kana.hasMatch(card.content.reading) ||
          isPinyin(card.content.reading, language: _frontLanguage)) &&
      // A word written in kana (テレビ) is its own reading.
      _kanji.hasMatch(card.content.front.plainText) &&
      !card.content.usuallyKana &&
      !_asksBack(card);

  /// A Han character, as kanji are written.
  static final _kanji = RegExp(r'[\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]');

  /// Hiragana or katakana, as Japanese readings are written.
  static final _kana = RegExp(r'[\u3041-\u30FF]');

  /// How far away a card's next review is when the round is done with it.
  static const _roundsDay = Duration(days: 1);

  StudySessionStateShowing _showing(
    String id,
    DateTime now, {
    required CardSchedule? schedule,
  }) {
    final card = _cardsById[id]!;
    final nextDue = switch (schedule) {
      final schedule? => nextDueDates(card.id, schedule, now),
      null => const <Rating, DateTime>{},
    };
    // The cards still to come in the round, this one with them.
    final toCome = _round.where((each) => !_graduated.contains(each)).length;
    return StudySessionStateShowing(
      card: card,
      // The same question each time the word comes, its order shuffled.
      quiz: _options.quizVocabulary && !_writes(card)
          ? vocabularyQuiz(
              card.content,
              aspect: _options.quizAspect,
              pools: _pools,
              random: math.Random(card.id.hashCode),
            )
          : null,
      typesReading: _typesReading(card),
      writes: _writes(card),
      examples: card.content.type == CardType.character
          ? exampleWordsOf(
              card.content.front.plainText.trim(),
              _words,
              exceptId: card.id,
            )
          : const [],
      mapRegions: card.content.map == null ? const {} : _mapRegions,
      studysetId: _studysetOf[id] ?? _studysetId,
      tags: _tagging.of(id),
      asksBack: _asksBack(card),
      schedule: schedule,
      shownAt: now,
      nextDue: nextDue,
      comesBack: {
        for (final MapEntry(key: rating, value: due) in nextDue.entries)
          if (due.isBefore(now.add(_roundsDay)))
            rating: comesBack(rating, toCome - 1),
      },
      cram: _options.mode == LearnMode.cram,
      pills: _pills(id),
      cramTally: _tally(),
      cramUnrated: _round.length - _ratings.length,
      // Cramming goes round the round: back from the first card is the
      // last, and skipping is always there.
      canGoBack: _options.mode == LearnMode.cram && _round.length > 1,
      canGoForward: _options.mode == LearnMode.cram,
      canUndo: _steps.isNotEmpty,
      tagFilterCount: _tagFilterCount,
      backFirst: _options.backFirst,
      locked: _lockedAt != null,
      clearingBacklog: _clearingBacklog,
    );
  }

  /// The round's cards as its progress shows them, in round order.
  List<RoundPill> _pills(String active) => [
    for (final id in _round)
      (
        id: id,
        state: id == active
            ? PillState.active
            : _graduated.contains(id)
            ? PillState.done
            : _ratings.containsKey(id)
            ? PillState.again
            : PillState.pending,
        rating: _ratings[id],
        extra: _extras.contains(id),
      ),
  ];

  Map<Rating, int> _tally() => {
    for (final rating in Rating.values)
      rating: _ratings.values.where((each) => each == rating).length,
  };

  Future<StudySessionStateRoundDone> _roundDone() async {
    final now = clock.now().toUtc();
    // What went past the limits went for this round alone.
    _extraNew = 0;
    _aheadUntil = null;
    final int left;
    var past = (moreNew: 0, ahead: 0);
    if (_options.mode == LearnMode.cram) {
      left = _cardsById.keys.where((id) => !_crammed.contains(id)).length;
    } else {
      final schedules = await _schedules([..._cardsById.keys]);
      left = _queue(schedules, now).length;
      if (left == 0) {
        past = _pastLimits(schedules, now);
      }
    }
    return StudySessionStateRoundDone(
      moreNew: past.moreNew,
      ahead: past.ahead,
      tally: _tally(),
      more: left > 0,
      reviewed: _done.length,
      total: _done.length + left,
      accuracy: _given.isEmpty
          ? 0
          : _given.map(_credit).reduce((a, b) => a + b) / _given.length,
      duration: now.difference(_startedAt),
      backFirst: _options.backFirst,
      canUndo: _steps.isNotEmpty,
    );
  }

  /// How much [rating] counts towards the session's accuracy: recalled
  /// fully for Good and Perfect, half for OK, not for Bad.
  static double _credit(Rating rating) => switch (rating) {
    Rating.again => 0,
    Rating.hard => 0.5,
    Rating.good || Rating.easy => 1,
  };

  /// Shows the answer of the card on screen, or hides it again when
  /// [toggle] asks to.
  void _showAnswer(
    Emitter<StudySessionState> emit, {
    bool shown = false,
    bool toggle = false,
  }) {
    if (state case final StudySessionStateShowing showing) {
      final answer = toggle ? !showing.answerShown : shown;
      if (answer != showing.answerShown) {
        emit(showing.withAnswerShown(answer));
      }
    }
  }

  Future<void> _onRated(
    StudySessionEventRated event,
    Emitter<StudySessionState> emit,
  ) async {
    await _roundSettled();
    // A card may be rated before its answer shows: whoever knows it needn't
    // look.
    if (state case final StudySessionStateShowing showing) {
      final card = showing.card;
      final now = clock.now().toUtc();
      final review = Review(
        id: '',
        cardId: card.id,
        rating: event.rating,
        reviewedAt: now,
        duration: now.difference(showing.shownAt),
        mode: _modeOf(card),
      );
      // The next card shows at once, while the rating is being kept
      // (optimistic state); should keeping it fail, the card comes back.
      final step = _Rated(
        _standOf(card),
        at: now,
        mode: review.mode,
        kept: _keep(review),
      );
      _steps.add(step);
      _ratings[card.id] = event.rating;
      _given.add(event.rating);
      await _showAfterRating(emit, card, review);
      if (!await step.kept) {
        await _ratingNotKept(emit, step, event.rating);
      }
    }
  }

  /// Keeps [review], saying whether that went through.
  Future<bool> _keep(Review review) async {
    try {
      await _reviews.record(
        cardId: review.cardId,
        rating: review.rating,
        reviewedAt: review.reviewedAt,
        duration: review.duration,
        mode: review.mode,
      );
      return true;
    } on Exception catch (error) {
      log('Keeping a rating failed', name: 'Study', error: error);
      return false;
    }
  }

  /// Shows what comes after [card] was rated as [review] says, which may
  /// still be being kept.
  Future<void> _showAfterRating(
    Emitter<StudySessionState> emit,
    Card card,
    Review review,
  ) async {
    final now = review.reviewedAt;
    if (_options.mode == LearnMode.cram) {
      _done.add(card.id);
      // The next card not rated yet, after this one and then from the
      // start; the round is done once every card has a rating.
      final next = [
        for (var i = 1; i <= _round.length; i++)
          (_cramIndex + i) % _round.length,
      ].where((i) => !_ratings.containsKey(_round[i])).firstOrNull;
      if (next == null) {
        emit(await _roundDone());
        return;
      }
      _cramIndex = next;
      emit(_showing(_round[next], now, schedule: null));
      return;
    }
    final schedule = (await _schedules(
      [card.id],
      pending: [review],
    ))[card.id]!;
    // The round goes in an order (decided 2026-10-16): the cards done,
    // then the one shown, then those to come. A day or more away, the
    // card is done for this round, the last of those done; else it goes
    // back among those to come, where the rating puts it.
    _round.remove(card.id);
    final firstToCome = _round.where(_graduated.contains).length;
    if (!schedule.due!.isBefore(now.add(_roundsDay))) {
      _graduated.add(card.id);
      _done.add(card.id);
      _round.insert(firstToCome, card.id);
    } else {
      _round.insert(
        firstToCome + cardsBefore(review.rating, _round.length - firstToCome),
        card.id,
      );
    }
    await _showNext(emit, now);
  }

  /// Puts the session back as it was before [step], whose rating [rating]
  /// couldn't be kept: the card shows again, to be rated again, saying so.
  /// Nothing to do once the step was taken back (Undo brought the card
  /// back already).
  Future<void> _ratingNotKept(
    Emitter<StudySessionState> emit,
    _Rated step,
    Rating rating,
  ) async {
    if (isClosed || !_steps.remove(step)) {
      return;
    }
    if (step.before.session == _sessionNumber) {
      _given.remove(rating);
    }
    // While another round is being read, it reads the card as unrated.
    if (!_offersUndo) {
      return;
    }
    await _bringBack(emit, step.before, show: true);
    if (state case final StudySessionStateShowing showing) {
      emit(showing.withRatingFailed());
    }
  }

  Future<void> _onTagsChanged(
    StudySessionEventTagsChanged event,
    Emitter<StudySessionState> emit,
  ) async {
    if (state case final StudySessionStateShowing showing) {
      _tagging = await _tags.setTagsOf(showing.card.id, event.tagIds);
      _reshow(emit, showing);
    }
  }

  Future<void> _onCardEdited(
    StudySessionEventCardEdited event,
    Emitter<StudySessionState> emit,
  ) async {
    await _roundSettled();
    if (state case final StudySessionStateShowing showing) {
      final id = showing.card.id;
      final studysetId = _studysetOf[id] ?? _studysetId;
      final edited = (await _cards.cardsOf(
        studysetId,
      )).where((card) => card.id == id).firstOrNull;
      if (edited == null) {
        await _leave(emit, id);
        return;
      }
      _cardsById[id] = edited;
      _tagging = await _tags.read();
      _reshow(emit, showing);
    }
  }

  Future<void> _onReported(
    StudySessionEventReported event,
    Emitter<StudySessionState> emit,
  ) async {
    if (state case final StudySessionStateShowing showing) {
      final card = showing.card;
      await _cards.saveEdit(
        card.id,
        card.content.withField(CardField.report, event.report),
        basedOn: card.heads,
      );
      await _onCardEdited(const StudySessionEventCardEdited(), emit);
    }
  }

  Future<void> _onCardDeleted(
    StudySessionEventCardDeleted event,
    Emitter<StudySessionState> emit,
  ) async {
    await _roundSettled();
    if (state case final StudySessionStateShowing showing) {
      final card = showing.card;
      final before = _standOf(card);
      // Deleted for good once the session ends; until then it can be undone.
      _deletions.hold(card.id);
      _steps.add(_Deleted(before));
      await _leave(emit, card.id);
    }
  }

  Future<void> _onBuried(
    StudySessionEventBuried event,
    Emitter<StudySessionState> emit,
  ) async {
    await _roundSettled();
    if (state case final StudySessionStateShowing showing) {
      final card = showing.card;
      final before = _standOf(card);
      final now = clock.now().toUtc();
      await _cards.bury(card.id, now);
      _setAside.add(card.id);
      _steps.add(_Buried(before));
      await _leave(emit, card.id);
    }
  }

  /// Takes back the last step: the card it was taken on shows again.
  Future<void> _onUndone(
    StudySessionEventUndone event,
    Emitter<StudySessionState> emit,
  ) async {
    await _roundSettled();
    if (!_offersUndo || _steps.isEmpty) {
      return;
    }
    final step = _steps.removeLast();
    await _takeBack(step);
    await _bringBack(emit, step.before, show: true);
  }

  /// Takes back the last step [matches] on the card [cardId], wherever it is
  /// among the steps: the Undo on the message the step showed. The card on
  /// screen stays; with none, the card comes back on screen.
  Future<void> _undoStepOn(
    Emitter<StudySessionState> emit,
    String cardId,
    bool Function(_Step) matches,
  ) async {
    await _roundSettled();
    final step = _steps.reversed
        .where((step) => matches(step) && step.before.card.id == cardId)
        .firstOrNull;
    // Taken back already, from the header.
    if (step == null) {
      return;
    }
    _steps.remove(step);
    await _takeBack(step);
    if (_offersUndo) {
      await _bringBack(
        emit,
        step.before,
        show: state is! StudySessionStateShowing,
      );
    }
  }

  /// Whether what is on screen offers to undo: a card, or the end of a
  /// round or of what there is to study.
  bool get _offersUndo => switch (state) {
    StudySessionStateShowing() ||
    StudySessionStateRoundDone() ||
    StudySessionStateNothing() => true,
    _ => false,
  };

  /// Takes back what [step] did to what is kept: its review or burial goes,
  /// its deletion is undone.
  Future<void> _takeBack(_Step step) async {
    final id = step.before.card.id;
    switch (step) {
      case _Rated(:final at, :final mode, :final kept):
        // Ratings are taken back last first: it was the last given.
        if (step.before.session == _sessionNumber && _given.isNotEmpty) {
          _given.removeLast();
        }
        // One still being kept is taken back once it is; one that couldn't
        // be has nothing to take back.
        if (await kept) {
          await _reviews.undo(cardId: id, reviewedAt: at, mode: mode);
        }
      case _Buried():
        await _cards.unbury(id);
        _setAside.remove(id);
      case _Deleted():
        _deletions.undo(id);
    }
  }

  /// Puts the card of a step taken back into the round under way: as it
  /// stood before, if the step was taken in this round, else before the card
  /// on screen. Shows it if [show] asks to, else the card on screen again.
  Future<void> _bringBack(
    Emitter<StudySessionState> emit,
    _Stand before, {
    required bool show,
  }) async {
    final id = before.card.id;
    _cardsById[id] ??= before.card;
    _studysetOf[id] ??= before.studysetId;
    if (before.session == _sessionNumber && !before.done) {
      _done.remove(id);
    }
    final onScreen = switch (state) {
      StudySessionStateShowing(:final card) => card.id,
      _ => null,
    };
    if (before.round == _roundNumber) {
      // Where it stood: a rating may have moved it on.
      _round.remove(id);
      _round.insert(before.index.clamp(0, _round.length), id);
      if (before.rating case final rating?) {
        _ratings[id] = rating;
      } else {
        _ratings.remove(id);
      }
      if (before.graduated) {
        _graduated.add(id);
      } else {
        _graduated.remove(id);
      }
    } else if (!_round.contains(id)) {
      final at = onScreen == null ? -1 : _round.indexOf(onScreen);
      _round.insert(at < 0 ? _round.length : at, id);
    }
    final cram = _options.mode == LearnMode.cram;
    if (!show) {
      if (state case final StudySessionStateShowing showing) {
        if (cram) {
          _cramIndex = _round.indexOf(showing.card.id);
        }
        _reshow(emit, showing);
        return;
      }
    }
    final now = clock.now().toUtc();
    if (cram) {
      _cramIndex = _round.indexOf(id);
      emit(_showing(id, now, schedule: null));
      return;
    }
    emit(_showing(id, now, schedule: (await _schedules([id]))[id]));
  }

  /// How [card] stands in the session before a step is taken on it.
  _Stand _standOf(Card card) => (
    card: card,
    studysetId: _studysetOf[card.id] ?? _studysetId,
    session: _sessionNumber,
    round: _roundNumber,
    index: _round.indexOf(card.id),
    rating: _ratings[card.id],
    graduated: _graduated.contains(card.id),
    done: _done.contains(card.id),
  );

  void _onLockToggled(
    StudySessionEventLockToggled event,
    Emitter<StudySessionState> emit,
  ) {
    if (state case final StudySessionStateShowing showing) {
      final now = clock.now().toUtc();
      if (_lockedAt case final lockedAt?) {
        _startedAt = _startedAt.add(now.difference(lockedAt));
        _lockedAt = null;
      } else {
        _lockedAt = now;
      }
      _reshow(emit, showing);
    }
  }

  /// Shows the card on screen again as it now is, its answer as it was.
  void _reshow(
    Emitter<StudySessionState> emit,
    StudySessionStateShowing showing,
  ) => emit(
    _showing(
      showing.card.id,
      showing.shownAt,
      schedule: showing.schedule,
    ).withAnswerShown(showing.answerShown),
  );

  /// Takes the card [id] out of the session, and shows the next.
  Future<void> _leave(Emitter<StudySessionState> emit, String id) async {
    final at = _round.indexOf(id);
    _round.remove(id);
    _cardsById.remove(id);
    _ratings.remove(id);
    _graduated.remove(id);
    final now = clock.now().toUtc();
    if (_options.mode != LearnMode.cram) {
      await _showNext(emit, now);
      return;
    }
    if (_round.isEmpty || _round.every(_ratings.containsKey)) {
      emit(await _roundDone());
      return;
    }
    // The card after it, which moved into its place.
    _cramIndex = (at < 0 ? _cramIndex : at) % _round.length;
    emit(_showing(_round[_cramIndex], now, schedule: null));
  }

  void _onMoved(StudySessionEventMoved event, Emitter<StudySessionState> emit) {
    if (_options.mode != LearnMode.cram || state is! StudySessionStateShowing) {
      return;
    }
    // Round the round: back from the first card is the last.
    _cramIndex = (_cramIndex + event.by) % _round.length;
    final index = _cramIndex;
    emit(_showing(_round[index], clock.now().toUtc(), schedule: null));
  }

  @override
  Future<void> close() {
    // The session ends: what it deleted goes, once the time to undo that is
    // over, so that the message offering it still can.
    for (final step in _steps) {
      if (step is _Deleted) {
        _deletions.delete(step.before.card.id);
      }
    }
    return super.close();
  }
}

/// What happens during a study session.
sealed class const StudySessionEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The session begins.
final class const StudySessionEventStarted() extends StudySessionEvent;

/// The person's settings changed: a new round with them.
final class const StudySessionEventSettingsChanged() extends StudySessionEvent;

/// Asked about the reviews due beyond the tags chosen, study those first,
/// across every tag.
final class const StudySessionEventReviewFirstChosen()
    extends StudySessionEvent;

/// Asked about the reviews due beyond the tags chosen, learn the new cards
/// of the tags chosen all the same.
/// Past the day's limits, a round of new cards, for this session alone.
final class const StudySessionEventMoreNewChosen() extends StudySessionEvent;

/// Past the day's limits, a round of the cards due by the end of
/// tomorrow, now.
final class const StudySessionEventReviewAheadChosen()
    extends StudySessionEvent;

final class const StudySessionEventLearnAnywayChosen()
    extends StudySessionEvent;

/// The session couldn't be read: try again, from the start.
final class const StudySessionEventRetried() extends StudySessionEvent;

/// The round is done and the person goes on: the next round.
final class const StudySessionEventContinued() extends StudySessionEvent;

/// Show the answer of the card on screen; for a question to choose or sort,
/// whether it was right.
final class const StudySessionEventAnswerShown() extends StudySessionEvent;

/// Set the card on screen aside until the next local day, and go on.
final class const StudySessionEventBuried() extends StudySessionEvent;

/// Take back setting the card [cardId] aside: it is studied again.
final class const StudySessionEventUnburied(
  /// The card set aside.
  final String cardId,
) extends StudySessionEvent {
  @override
  List<Object?> get props => [cardId];
}

/// Take back the last step of the session: a rating, a burial or a
/// deletion.
final class const StudySessionEventUndone() extends StudySessionEvent;

/// Lock the screen against stray touches, or unlock it.
final class const StudySessionEventLockToggled() extends StudySessionEvent;

/// Show the answer of the card on screen, or hide it again: a tap on the
/// card.
final class const StudySessionEventAnswerToggled() extends StudySessionEvent;

/// The person rated the card on screen.
final class const StudySessionEventRated(
  /// How well they recalled it.
  final Rating rating,
) extends StudySessionEvent {
  @override
  List<Object?> get props => [rating];
}

/// Tag the card on screen with the tags of [tagIds], and those alone.
final class const StudySessionEventTagsChanged(
  /// The ids of its tags.
  final Set<String> tagIds,
) extends StudySessionEvent {
  @override
  List<Object?> get props => [tagIds];
}

/// The card on screen was edited elsewhere: show it as saved.
final class const StudySessionEventCardEdited() extends StudySessionEvent;

/// Mark the card on screen as having something wrong, with [report]; it
/// stays to be studied.
final class const StudySessionEventReported(
  /// What is wrong.
  final CardReport report,
) extends StudySessionEvent {
  @override
  List<Object?> get props => [report];
}

/// Take back deleting the card [cardId]: it is studied again.
final class const StudySessionEventDeleteUndone(
  /// The card deleted.
  final String cardId,
) extends StudySessionEvent {
  @override
  List<Object?> get props => [cardId];
}

/// Delete the card on screen, and go on with the next.
final class const StudySessionEventCardDeleted() extends StudySessionEvent;

/// Ask the back of cards first, or the front again: a new round so.
final class const StudySessionEventBackFirstToggled() extends StudySessionEvent;

/// Cramming, go [by] cards on (back when negative), round the round, to
/// skip or revisit.
final class const StudySessionEventMoved(
  /// How many cards on.
  final int by,
) extends StudySessionEvent {
  @override
  List<Object?> get props => [by];
}

/// How a card of the round stands, as its pill shows it.
enum PillState() {
  /// Not shown yet.
  pending,

  /// On screen.
  active,

  /// Rated and coming back in this round.
  again,

  /// Done for this round.
  done,
}

/// A card of the round in its pill: the card's id, which the progress
/// follows as the card moves in the round, how it stands, its last
/// rating, and whether it came only past the day's limits.
typedef RoundPill = ({String id, PillState state, Rating? rating, bool extra});

/// A study session, as the study screen shows it.
sealed class const StudySessionState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Working out what to study.
final class const StudySessionStateLoading({
  /// Whether cards ask their back first, as far as known yet.
  final bool backFirst = false,
}) extends StudySessionState {
  @override
  List<Object?> get props => [backFirst];
}

/// The session couldn't be read.
final class const StudySessionStateFailed() extends StudySessionState;

/// The tags chosen have new cards to learn while reviews of others are due:
/// review first, or learn anyway?
final class const StudySessionStateReviewsDue({
  /// How many cards are due for review, whatever their tags.
  required final int reviews,

  /// How many new cards of the tags chosen the round would start.
  required final int news,

  /// Whether cards ask their back first.
  final bool backFirst = false,
}) extends StudySessionState {
  @override
  List<Object?> get props => [reviews, news, backFirst];
}

/// Nothing to study now.
final class const StudySessionStateNothing({
  /// When the next card is due; null without any studied card.
  final DateTime? next,

  /// Whether cards ask their back first.
  final bool backFirst = false,

  /// Whether a step of the session can be taken back.
  final bool canUndo = false,

  /// How many more new cards going on past the day's limit would start.
  final int moreNew = 0,

  /// How many cards reviewing ahead would bring.
  final int ahead = 0,
}) extends StudySessionState {
  @override
  List<Object?> get props => [next, backFirst, canUndo, moreNew, ahead];
}

/// A card on screen.
final class const StudySessionStateShowing({
  /// The card.
  required final Card card,

  /// A word asked as multiple choice: the question made of it; null for
  /// a card asked as it is.
  final CardContent? quiz,

  /// Whether the word's reading is to be typed, in kana or in pinyin.
  final bool typesReading = false,

  /// Whether the character, or the word, is to be written by hand.
  final bool writes = false,

  /// A character's words in the studyset, to show with its answer.
  final List<ExampleWord> examples = const [],

  /// For a map question, the regions the round's map questions point at,
  /// which its map opens around.
  final Set<String> mapRegions = const {},

  /// The studyset it is in.
  required final String studysetId,

  /// Its tags.
  required final List<Tag> tags,

  /// Whether it asks its back, to recall the front.
  required final bool asksBack,

  /// Its schedule in the direction studied; null while cramming.
  required final CardSchedule? schedule,

  /// When it appeared, for how long answering took.
  required final DateTime shownAt,

  /// Whether the session crams.
  required final bool cram,

  /// The round's cards, in round order.
  required final List<RoundPill> pills,

  /// Cramming, how many cards of the round got each rating.
  required final Map<Rating, int> cramTally,

  /// Cramming, how many cards of the round have no rating yet.
  required final int cramUnrated,

  /// Cramming, whether there is a card before this one.
  required final bool canGoBack,

  /// Cramming, whether there is a card after this one.
  required final bool canGoForward,

  /// Whether a step of the session can be taken back.
  final bool canUndo = false,

  /// How many chosen tags narrow the session.
  required final int tagFilterCount,

  /// Whether cards ask their back first in this session.
  required final bool backFirst,

  /// Whether the answer shows.
  final bool answerShown = false,

  /// When the card would be due after each rating; empty while cramming.
  final Map<Rating, DateTime> nextDue = const {},

  /// Where the card would come again in the round after each rating that
  /// has it due within the day; the others end its round.
  final Map<Rating, ComesBack> comesBack = const {},

  /// Whether the last rating of the card couldn't be kept.
  final bool ratingFailed = false,

  /// Whether the screen is locked against stray touches.
  final bool locked = false,

  /// Whether the session studies the reviews due across every tag first,
  /// the tags chosen not applying until then.
  final bool clearingBacklog = false,
}) extends StudySessionState {
  /// This state with the answer [shown] or hidden.
  StudySessionStateShowing withAnswerShown(bool shown) =>
      _copy(answerShown: shown);

  /// This state saying that the card's rating couldn't be kept.
  StudySessionStateShowing withRatingFailed() => _copy(ratingFailed: true);

  StudySessionStateShowing _copy({bool? answerShown, bool? ratingFailed}) =>
      StudySessionStateShowing(
        card: card,
        quiz: quiz,
        typesReading: typesReading,
        writes: writes,
        examples: examples,
        mapRegions: mapRegions,
        studysetId: studysetId,
        tags: tags,
        asksBack: asksBack,
        schedule: schedule,
        shownAt: shownAt,
        cram: cram,
        pills: pills,
        cramTally: cramTally,
        cramUnrated: cramUnrated,
        canGoBack: canGoBack,
        canGoForward: canGoForward,
        canUndo: canUndo,
        tagFilterCount: tagFilterCount,
        backFirst: backFirst,
        answerShown: answerShown ?? this.answerShown,
        nextDue: nextDue,
        comesBack: comesBack,
        ratingFailed: ratingFailed ?? this.ratingFailed,
        locked: locked,
        clearingBacklog: clearingBacklog,
      );

  @override
  List<Object?> get props => [
    card,
    quiz,
    typesReading,
    writes,
    examples,
    mapRegions,
    studysetId,
    tags,
    asksBack,
    schedule,
    shownAt,
    cram,
    pills,
    cramTally,
    cramUnrated,
    canGoBack,
    canGoForward,
    canUndo,
    tagFilterCount,
    backFirst,
    answerShown,
    nextDue,
    comesBack,
    ratingFailed,
    locked,
    clearingBacklog,
  ];
}

/// The round is done, and how the session went over all its rounds.
final class const StudySessionStateRoundDone({
  /// How many cards of the round got each rating, last ratings counted.
  required final Map<Rating, int> tally,

  /// Whether another round has cards.
  required final bool more,

  /// How many cards the session is done with: a day or more away, or
  /// crammed.
  final int reviewed = 0,

  /// How many cards the session had to study: those done and those still
  /// due.
  final int total = 0,

  /// How well the cards were recalled, from 0 to 1, over every rating
  /// given: Good and Perfect fully, OK half, Bad not.
  final double accuracy = 0,

  /// How long the session took so far.
  final Duration duration = Duration.zero,

  /// Whether cards ask their back first.
  final bool backFirst = false,

  /// Whether a step of the session can be taken back.
  final bool canUndo = false,

  /// Once nothing is left within the day's limits: how many more new cards
  /// going on past them would start.
  final int moreNew = 0,

  /// Once nothing is left within them: how many cards reviewing ahead
  /// would bring.
  final int ahead = 0,
}) extends StudySessionState {
  @override
  List<Object?> get props => [
    moreNew,
    ahead,
    tally,
    more,
    reviewed,
    total,
    accuracy,
    duration,
    backFirst,
    canUndo,
  ];
}

/// How a card stood in the session just before a step was taken on it: in
/// which session and round, where in the round, its rating there, whether it
/// was done with for the round and for the session.
typedef _Stand = ({
  Card card,
  String studysetId,
  int session,
  int round,
  int index,
  Rating? rating,
  bool graduated,
  bool done,
});

/// A step of the session that can be taken back, and how its card stood
/// [before].
sealed class const _Step(final _Stand before);

/// The card was rated [at], studied as [mode]; [kept] says whether the
/// review was kept, once it is known.
final class const _Rated(
  super.before, {
  required final DateTime at,
  required final StudyMode mode,
  required final Future<bool> kept,
}) extends _Step;

/// The card was buried: set aside for the day.
final class const _Buried(super.before) extends _Step;

/// The card was deleted; the deletion is held until the session ends.
final class const _Deleted(super.before) extends _Step;
