import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/hangul.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

/// How a studyset is studied: the person's study options, and the tags its
/// study session narrows to, among those its cards have (with everything
/// inside it, as studied). Changes are kept until saved, into the person's
/// settings.
class StudySettingsBloc(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final TagRepository _tags,
  final SettingsRepository _settings,
  final String _studysetId,
) extends Bloc<StudySettingsEvent, StudySettingsState> {
  this : super(const StudySettingsStateLoading()) {
    on<StudySettingsEventStarted>(_onStarted);
    on<StudySettingsEventTagToggled>((event, emit) {
      if (state case final StudySettingsStateLoaded loaded) {
        final chosen = {...loaded.chosen};
        if (!chosen.remove(event.tagId)) {
          chosen.add(event.tagId);
        }
        emit(loaded.copyWith(chosen: chosen));
      }
    });
    on<StudySettingsEventOptionsChanged>((event, emit) {
      if (state case final StudySettingsStateLoaded loaded) {
        emit(loaded.copyWith(options: event.options));
      }
    });
    on<StudySettingsEventResetRequested>((event, emit) {
      if (state case final StudySettingsStateLoaded loaded) {
        emit(loaded.copyWith(chosen: const {}));
      }
    });
    on<StudySettingsEventSaveRequested>(_onSaveRequested);
  }

  Future<void> _onStarted(
    StudySettingsEventStarted event,
    Emitter<StudySettingsState> emit,
  ) async {
    try {
      final studied = studiedIn(_studysetId, await _studysets.all());
      final tagging = await _tags.read();
      final inUse = <String>{};
      var words = false;
      var drawn = false;
      for (final studysetId in studied) {
        for (final card in await _cards.cardsOf(studysetId)) {
          inUse.addAll([for (final tag in tagging.of(card.id)) tag.id]);
          final content = card.content;
          words |= content.type == CardType.vocabulary;
          // What Write by hand takes: characters, and words of a script
          // whose strokes are drawn.
          drawn |=
              (content.type == CardType.character ||
                  content.type == CardType.vocabulary) &&
              hasDrawnScript(content.front.plainText);
        }
      }
      final settings = await _settings.read();
      final chosen = tagging.idsOf(settings.studyTagsOf(_studysetId));
      emit(
        StudySettingsStateLoaded(
          // A chosen tag no card has any more stays, to be taken away.
          tags: [
            for (final tag in tagging.all)
              if (inUse.contains(tag.id) || chosen.contains(tag.id)) tag,
          ],
          chosen: chosen,
          saved: chosen,
          options: settings.study,
          savedOptions: settings.study,
          holdsWords: words,
          holdsDrawnScript: drawn,
        ),
      );
    } on Object {
      emit(const StudySettingsStateFailed());
    }
  }

  Future<void> _onSaveRequested(
    StudySettingsEventSaveRequested event,
    Emitter<StudySettingsState> emit,
  ) async {
    if (state case final StudySettingsStateLoaded loaded) {
      await _settings.update(
        (settings) => settings
            .withStudyTags(_studysetId, [
              for (final tag in loaded.tags)
                if (loaded.chosen.contains(tag.id)) tag.ref,
            ])
            .withStudy(loaded.options),
      );
      emit(loaded.copyWith(isDone: true));
    }
  }
}

/// What happens to how a studyset is studied.
sealed class const StudySettingsEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The settings open: read the tags and what is chosen.
final class const StudySettingsEventStarted() extends StudySettingsEvent;

/// Choose the tag [tagId], or take it away.
final class const StudySettingsEventTagToggled(
  /// The tag's id.
  final String tagId,
) extends StudySettingsEvent {
  @override
  List<Object?> get props => [tagId];
}

/// Study with [options].
final class const StudySettingsEventOptionsChanged(
  /// The options chosen.
  final StudyOptions options,
) extends StudySettingsEvent {
  @override
  List<Object?> get props => [options];
}

/// Choose no tags: study every card.
final class const StudySettingsEventResetRequested() extends StudySettingsEvent;

/// Store what is chosen.
final class const StudySettingsEventSaveRequested() extends StudySettingsEvent;

/// How a studyset is studied, as its settings sheet shows it.
sealed class const StudySettingsState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Reading the settings.
final class const StudySettingsStateLoading() extends StudySettingsState;

/// The settings couldn't be read.
final class const StudySettingsStateFailed() extends StudySettingsState;

/// The tags to choose from and those chosen.
final class const StudySettingsStateLoaded({
  /// The tags the studied cards have, by name.
  required final List<Tag> tags,

  /// The ids of the tags chosen; none to study every card.
  required final Set<String> chosen,

  /// The ids of the tags chosen as stored.
  required final Set<String> saved,

  /// The study options chosen.
  final StudyOptions options = const StudyOptions(),

  /// The study options as stored.
  final StudyOptions savedOptions = const StudyOptions(),

  /// Saved; the sheet closes then.
  final bool isDone = false,

  /// Whether the session studies vocabulary, which the quiz options are
  /// for.
  final bool holdsWords = false,

  /// Whether it studies characters or words of a script whose strokes are
  /// drawn, which Write by hand is for.
  final bool holdsDrawnScript = false,
}) extends StudySettingsState {
  /// Whether saving would change something.
  bool get canSave =>
      chosen.length != saved.length ||
      !chosen.containsAll(saved) ||
      options != savedOptions;

  /// This state with some fields replaced.
  StudySettingsStateLoaded copyWith({
    Set<String>? chosen,
    StudyOptions? options,
    bool? isDone,
  }) => StudySettingsStateLoaded(
    tags: tags,
    chosen: chosen ?? this.chosen,
    saved: saved,
    options: options ?? this.options,
    savedOptions: savedOptions,
    isDone: isDone ?? this.isDone,
    holdsWords: holdsWords,
    holdsDrawnScript: holdsDrawnScript,
  );

  @override
  List<Object?> get props => [
    tags,
    chosen,
    saved,
    options,
    savedOptions,
    isDone,
    holdsWords,
    holdsDrawnScript,
  ];
}
