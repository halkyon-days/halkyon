import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/radical.dart';

/// The groups a dictionary's characters are added by, each under its
/// name ([CharacterGroup]).
enum CharacterGroup() {
  kana,
  jlpt,
  grades,
  hsk,
  common,
  hongKongGrades,
  hangul,
  educationHanja,
  greek,
}

/// [dictionary]'s characters' groups, each with its labels in the order
/// offered: Japanese's kana, JLPT levels and school grades; Chinese's HSK
/// levels and the characters in common use, traditional ones with Hong
/// Kong's school grades; Korean's Hangul letters and the Hanja taught in
/// schools; Greek's alphabet.
List<({CharacterGroup group, List<String> labels})> characterGroupsOf(
  Dictionary dictionary,
) => switch (primaryLanguageOf(dictionary.language)) {
  'zh' => [
    (group: CharacterGroup.hsk, labels: _hskLabels),
    (group: CharacterGroup.common, labels: const ['common']),
    if (isTraditionalChinese(dictionary.language))
      (
        group: CharacterGroup.hongKongGrades,
        labels: const [
          'grade:1',
          'grade:2',
          'grade:3',
          'grade:4',
          'grade:5',
          'grade:6',
        ],
      ),
  ],
  'ko' => const [
    (group: CharacterGroup.hangul, labels: ['hangul']),
    (group: CharacterGroup.educationHanja, labels: ['education']),
  ],
  'el' => const [
    (group: CharacterGroup.greek, labels: ['greek']),
  ],
  _ => const [
    (group: CharacterGroup.kana, labels: ['hiragana', 'katakana']),
    (
      group: CharacterGroup.jlpt,
      labels: ['jlpt:n5', 'jlpt:n4', 'jlpt:n3', 'jlpt:n2', 'jlpt:n1'],
    ),
    (
      group: CharacterGroup.grades,
      labels: [
        'grade:1',
        'grade:2',
        'grade:3',
        'grade:4',
        'grade:5',
        'grade:6',
        'grade:secondary',
      ],
    ),
  ],
};

/// The HSK levels of 2025, the last for 7 to 9.
const _hskLabels = [
  'hsk:1',
  'hsk:2',
  'hsk:3',
  'hsk:4',
  'hsk:5',
  'hsk:6',
  'hsk:7',
];

/// The labels a whole level is added by, in the order offered: for
/// Japanese words the JLPT levels, easiest first, then the other common
/// words; for characters their groups' ([characterGroupsOf]); for Chinese
/// words the HSK levels, for Korean words KRDict's, then the other common
/// words; for any other language its common words.
List<String> levelLabelsOf(Dictionary dictionary) => switch (dictionary) {
  Dictionary(kind: DictionaryKind.characters) => [
    for (final (group: _, :labels) in characterGroupsOf(dictionary)) ...labels,
  ],
  Dictionary(language: 'ja') => const [
    'jlpt:n5',
    'jlpt:n4',
    'jlpt:n3',
    'jlpt:n2',
    'jlpt:n1',
    'common',
  ],
  Dictionary(:final language) when language.startsWith('zh') => const [
    ..._hskLabels,
    'common',
  ],
  Dictionary(:final language) when language.startsWith('ko') => const [
    ...koreanLevelLabels,
    'common',
  ],
  _ => const ['common'],
};

/// Looking words up in [_dictionary] and adding them to the studyset
/// [_studysetId] as flashcards: one by one from a search or from a
/// radical's kanji, or a whole level at once. Knows which words the
/// studyset holds already.
class DictionaryBloc(
  final DictionaryRepository _dictionaries,
  final DictionaryAdder _adder,
  final Dictionary _dictionary,
  final String _studysetId,
) extends Bloc<DictionaryEvent, DictionaryState> {
  this : super(const DictionaryState()) {
    on<DictionaryEventStarted>(_onStarted);
    on<DictionaryEventQueryChanged>(_onQueryChanged);
    on<DictionaryEventWordAdded>(_onWordAdded);
    on<DictionaryEventLevelChosen>(
      (event, emit) => emit(state.copyWith(level: event.label)),
    );
    on<DictionaryEventLevelAdded>(_onLevelAdded);
    on<DictionaryEventRadicalChosen>(_onRadicalChosen);
  }

  Future<void> _onStarted(
    DictionaryEventStarted event,
    Emitter<DictionaryState> emit,
  ) async {
    try {
      emit(state.copyWith(inStudyset: await _adder.entriesIn(_studysetId)));
      final labels = levelLabelsOf(_dictionary);
      final counts = {
        for (final label in labels)
          label: await _dictionaries.countLabelled(_dictionary, label),
      };
      emit(
        state.copyWith(
          levelCounts: counts,
          level: labels.firstWhere(
            (label) => counts[label]! > 0,
            orElse: () => labels.first,
          ),
        ),
      );
    } on Object catch (error) {
      log('Counting levels failed', name: 'Dictionary', error: error);
      emit(state.copyWith(unreachable: true));
    }
  }

  Future<void> _onQueryChanged(
    DictionaryEventQueryChanged event,
    Emitter<DictionaryState> emit,
  ) async {
    final query = event.query.trim();
    emit(state.copyWith(query: query, searching: query.isNotEmpty));
    if (query.isEmpty) {
      emit(state.copyWith(results: const []));
      return;
    }
    try {
      final results = await _dictionaries.search(_dictionary, query);
      // A later query's results win, whichever comes back first.
      if (state.query == query) {
        emit(
          state.copyWith(
            results: results,
            searching: false,
            unreachable: false,
          ),
        );
      }
    } on Object catch (error) {
      log('Searching failed', name: 'Dictionary', error: error);
      if (state.query == query) {
        emit(state.copyWith(searching: false, unreachable: true));
      }
    }
  }

  /// The word counts as in the studyset at once, so a second tap adds
  /// nothing; should adding it fail, it doesn't.
  Future<void> _onWordAdded(
    DictionaryEventWordAdded event,
    Emitter<DictionaryState> emit,
  ) async {
    final ref = event.word.ref;
    if (state.inStudyset.contains(ref)) {
      return;
    }
    emit(state.copyWith(inStudyset: {...state.inStudyset, ref}));
    try {
      final added = await _adder.add(_studysetId, [event.word]);
      emit(state.copyWith(outcome: (added: added, word: event.word.headword)));
    } on Object catch (error) {
      log('Adding a word failed', name: 'Dictionary', error: error);
      emit(
        state.copyWith(
          inStudyset: {...state.inStudyset}..remove(ref),
          failed: true,
        ),
      );
    }
  }

  Future<void> _onLevelAdded(
    DictionaryEventLevelAdded event,
    Emitter<DictionaryState> emit,
  ) async {
    final label = state.level;
    final count = state.levelCounts[label];
    if (label == null || count == null || state.adding != null) {
      return;
    }
    emit(state.copyWith(adding: (done: 0, count: count)));
    try {
      final words = await _dictionaries.allLabelled(
        _dictionary,
        label,
        onProgress: (done) =>
            emit(state.copyWith(adding: (done: done, count: count))),
      );
      // Every word has come; the cards are being made.
      emit(state.copyWith(adding: (done: count, count: count)));
      final added = await _adder.add(_studysetId, words);
      emit(
        state.copyWith(
          inStudyset: await _adder.entriesIn(_studysetId),
          outcome: (added: added, word: null),
          adding: null,
        ),
      );
    } on Object catch (error) {
      log('Adding a level failed', name: 'Dictionary', error: error);
      emit(state.copyWith(adding: null, failed: true));
      try {
        // What did get added before it failed.
        emit(state.copyWith(inStudyset: await _adder.entriesIn(_studysetId)));
      } on Object catch (error) {
        log(
          'Reading the entries held failed',
          name: 'Dictionary',
          error: error,
        );
      }
    }
  }

  Future<void> _onRadicalChosen(
    DictionaryEventRadicalChosen event,
    Emitter<DictionaryState> emit,
  ) async {
    final number = event.number;
    emit(
      state.copyWith(radical: number, radicalKanji: null, radicalFailed: false),
    );
    if (number == null) {
      return;
    }
    try {
      final kanji = await _dictionaries.allLabelled(
        _dictionary,
        radicalLabel(number),
      );
      // A radical chosen since wins, whichever comes back first.
      if (state.radical == number) {
        emit(state.copyWith(radicalKanji: kanji));
      }
    } on Object catch (error) {
      log('Listing a radical failed', name: 'Dictionary', error: error);
      if (state.radical == number) {
        emit(state.copyWith(radicalFailed: true));
      }
    }
  }
}

/// What adding words came to, and the word when it was one.
typedef DictionaryOutcome = ({DictionaryAdded added, String? word});

/// The dictionary screen: the search and what it found, which words the
/// studyset holds, the levels and how many words each has, the level
/// chosen, how far adding one is, the radical chosen with its kanji, and
/// what the last adding came to.
final class const DictionaryState({
  final String query = '',
  final List<DictionaryItem> results = const [],
  final bool searching = false,
  final bool unreachable = false,
  final Set<DictionaryRef> inStudyset = const {},
  final Map<String, int> levelCounts = const {},
  final String? level,
  final ({int done, int count})? adding,
  final DictionaryOutcome? outcome,

  /// Adding words failed just now; cleared by the next change, as
  /// [outcome] is.
  final bool failed = false,

  /// The radical chosen (its number, 1 to 214); null showing them all.
  final int? radical,

  /// The chosen radical's kanji, in the dictionary's order; null until
  /// they come.
  final List<DictionaryItem>? radicalKanji,

  /// Whether listing the chosen radical's kanji failed.
  final bool radicalFailed = false,
}) with Equatable {
  /// This state with some fields replaced; [adding], [radical] and
  /// [radicalKanji] can be cleared by passing null on purpose, [outcome]
  /// and [failed] are replaced each time.
  DictionaryState copyWith({
    String? query,
    List<DictionaryItem>? results,
    bool? searching,
    bool? unreachable,
    Set<DictionaryRef>? inStudyset,
    Map<String, int>? levelCounts,
    String? level,
    Object? adding = _keep,
    DictionaryOutcome? outcome,
    bool failed = false,
    Object? radical = _keep,
    Object? radicalKanji = _keep,
    bool? radicalFailed,
  }) => DictionaryState(
    query: query ?? this.query,
    results: results ?? this.results,
    searching: searching ?? this.searching,
    unreachable: unreachable ?? this.unreachable,
    inStudyset: inStudyset ?? this.inStudyset,
    levelCounts: levelCounts ?? this.levelCounts,
    level: level ?? this.level,
    adding: identical(adding, _keep)
        ? this.adding
        : adding as ({int done, int count})?,
    outcome: outcome,
    failed: failed,
    radical: identical(radical, _keep) ? this.radical : radical as int?,
    radicalKanji: identical(radicalKanji, _keep)
        ? this.radicalKanji
        : radicalKanji as List<DictionaryItem>?,
    radicalFailed: radicalFailed ?? this.radicalFailed,
  );

  @override
  List<Object?> get props => [
    query,
    results,
    searching,
    unreachable,
    inStudyset,
    levelCounts,
    level,
    adding,
    outcome,
    failed,
    radical,
    radicalKanji,
    radicalFailed,
  ];
}

const _keep = Object();

/// What happens on the dictionary screen.
sealed class const DictionaryEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The screen opens: which words the studyset holds, how many each level
/// has.
final class const DictionaryEventStarted() extends DictionaryEvent;

/// The person searches for [query].
final class const DictionaryEventQueryChanged(final String query)
    extends DictionaryEvent {
  @override
  List<Object?> get props => [query];
}

/// The person adds [word] (or a character) to the studyset.
final class const DictionaryEventWordAdded(final DictionaryItem word)
    extends DictionaryEvent {
  @override
  List<Object?> get props => [word];
}

/// The person chooses the level [label] (`jlpt:n5`).
final class const DictionaryEventLevelChosen(final String label)
    extends DictionaryEvent {
  @override
  List<Object?> get props => [label];
}

/// The person adds every word of the level chosen.
final class const DictionaryEventLevelAdded() extends DictionaryEvent;

/// The person chooses the radical [number] (1 to 214) to see its kanji;
/// null goes back to them all.
final class const DictionaryEventRadicalChosen(final int? number)
    extends DictionaryEvent {
  @override
  List<Object?> get props => [number];
}
