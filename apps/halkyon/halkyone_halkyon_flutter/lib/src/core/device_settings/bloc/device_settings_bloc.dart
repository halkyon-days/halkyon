import 'dart:developer';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// The device's own settings, starting at what it kept: a choice applies at
/// once and is kept for the next start.
class DeviceSettingsBloc(
  final DeviceSettingsStore _store,
  super.initialState,
) extends Bloc<DeviceSettingsEvent, DeviceSettings> {
  this {
    on<DeviceSettingsEventAppearanceChosen>(
      (event, emit) => _apply(emit, state.withAppearance(event.appearance)),
    );
    on<DeviceSettingsEventLanguageChosen>(
      (event, emit) => _apply(emit, state.withLanguage(event.language)),
    );
    on<DeviceSettingsEventCitationStyleChosen>(
      (event, emit) => _apply(emit, state.withCitationStyle(event.style)),
    );
    on<DeviceSettingsEventPomodoroWhileStudyingChosen>(
      (event, emit) =>
          _apply(emit, state.withPomodoroWhileStudying(event.shown)),
    );
    on<DeviceSettingsEventFavouritesOnRailChosen>(
      (event, emit) => _apply(emit, state.withFavouritesOnRail(event.shown)),
    );
    on<DeviceSettingsEventAssistantChosen>(
      (event, emit) => _apply(emit, state.withAssistant(event.on)),
    );
    on<DeviceSettingsEventSearchEngineChosen>(
      (event, emit) => _apply(
        emit,
        state.withSearchEngine(event.name, customUrl: event.customUrl),
      ),
    );
    on<DeviceSettingsEventAskedWith>(
      (event, emit) => _apply(emit, state.withAskWith(event.key)),
    );
    on<DeviceSettingsEventEffortChosen>(
      (event, emit) =>
          _apply(emit, state.withAskEffort(event.key, event.effort)),
    );
    on<DeviceSettingsEventCheckGrammarChosen>(
      (event, emit) => _apply(emit, state.withCheckGrammar(event.on)),
    );
    on<DeviceSettingsEventLibrarySubjectChosen>(
      (event, emit) => _apply(emit, state.withLibrarySubject(event.subject)),
    );
    on<DeviceSettingsEventLibrarySetsChosen>(
      (event, emit) => _apply(emit, state.withLibrarySets(event.sets)),
    );
    on<DeviceSettingsEventLibraryKindChosen>(
      (event, emit) => _apply(emit, state.withLibraryKind(event.kind)),
    );
    on<DeviceSettingsEventShelfFolded>(
      (event, emit) =>
          _apply(emit, state.withShelf(event.shelf, folded: event.folded)),
    );
    on<DeviceSettingsEventReadingTypefaceChosen>(
      (event, emit) => _apply(emit, state.withReadingTypeface(event.typeface)),
    );
    on<DeviceSettingsEventWiderSpacingChosen>(
      (event, emit) => _apply(emit, state.withWiderSpacing(on: event.on)),
    );
    on<DeviceSettingsEventHintReadingsChosen>(
      (event, emit) => _apply(emit, state.withHintReadings(shown: event.shown)),
    );
    on<DeviceSettingsEventQuietWhileStudyingChosen>(
      (event, emit) => _apply(emit, state.withQuietWhileStudying(on: event.on)),
    );
    on<DeviceSettingsEventBookSuggestionsHidden>(
      (event, emit) =>
          _apply(emit, state.withBookSuggestionsHidden(event.studysetId)),
    );
    on<DeviceSettingsEventSidebarChosen>(
      (event, emit) => _apply(emit, state.withSidebar(open: event.open)),
    );
    on<DeviceSettingsEventSidebarSectionFolded>(
      (event, emit) => _apply(
        emit,
        state.withSidebarSection(event.section, folded: event.folded),
      ),
    );
    on<DeviceSettingsEventAssistantPaneResized>(
      (event, emit) => _apply(emit, state.withAssistantPaneWidth(event.width)),
    );
    on<DeviceSettingsEventPdfSidebarDragged>(
      (event, emit) => _apply(emit, state.withPdfSidebarShare(event.share)),
    );
    on<DeviceSettingsEventBrowserViewChosen>(
      (event, emit) => _apply(
        emit,
        state.withBrowserView(event.studysetId, detailed: event.detailed),
      ),
    );
  }

  Future<void> _apply(
    Emitter<DeviceSettings> emit,
    DeviceSettings settings,
  ) async {
    emit(settings);
    try {
      await _store.write(settings);
    } on FileSystemException catch (error) {
      // It still applies until the app closes.
      log('Keeping the device settings failed', name: 'Settings', error: error);
    }
  }
}

/// What the person does with the device's settings.
sealed class const DeviceSettingsEvent() with Equatable;

/// The person chose how the app looks.
final class const DeviceSettingsEventAppearanceChosen(
  final Appearance appearance,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [appearance];
}

/// The person chose the app's language: a BCP 47 tag, or null for the
/// device's.
final class const DeviceSettingsEventLanguageChosen(final String? language)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [language];
}

/// The person chose how sources are cited.
final class const DeviceSettingsEventCitationStyleChosen(
  final CitationStyle style,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [style];
}

/// The person chose whether studying shows the Pomodoro timer.
final class const DeviceSettingsEventPomodoroWhileStudyingChosen(
  final bool shown,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [shown];
}

/// The person chose whether the closed rail lists the favourites
/// ([shown]).
final class const DeviceSettingsEventFavouritesOnRailChosen(
  final bool shown,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [shown];
}

/// The person turned keeping the device quiet while studying [on] or off.
final class const DeviceSettingsEventQuietWhileStudyingChosen(
  final bool on,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [on];
}

/// The person sent away the suggestions from their Jellyfin for the
/// studyset [studysetId].
final class const DeviceSettingsEventBookSuggestionsHidden(
  final String studysetId,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [studysetId];
}

/// The person turned searching the web from the app [on] or off.
final class const DeviceSettingsEventAssistantChosen(final bool on)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [on];
}

/// The person chose the search engine [name] (null for the platform's
/// default), at [customUrl] for a custom one.
final class const DeviceSettingsEventSearchEngineChosen(
  final String? name, {
  final String? customUrl,
}) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [name, customUrl];
}

/// [key] was picked in the field, or asked there (`DeviceSettings.askWith`).
final class const DeviceSettingsEventAskedWith(final String key)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [key];
}

/// The person chose to ask the assistant [key] (`DeviceSettings.askWith`)
/// at [effort].
final class const DeviceSettingsEventEffortChosen(
  final String key,
  final LlmEffort effort,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [key, effort];
}

/// The person turned checking writing as it is written [on] or off.
final class const DeviceSettingsEventCheckGrammarChosen(final bool on)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [on];
}

/// The person narrows the library to the subject [subject] (its ID), or
/// shows all subjects again (null).
final class const DeviceSettingsEventLibrarySubjectChosen(final String? subject)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [subject];
}

/// The person narrows the library to the sets [sets] (their name).
final class const DeviceSettingsEventLibrarySetsChosen(final String sets)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [sets];
}

/// The person has the library list the kind [kind] (its name).
final class const DeviceSettingsEventLibraryKindChosen(final String kind)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [kind];
}

/// The person folded the library's shelf [shelf] (its name), or opened it
/// again.
final class const DeviceSettingsEventShelfFolded(
  final String shelf, {
  required final bool folded,
}) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [shelf, folded];
}

/// The person chose the typeface cards and notes are read in (ADR 0060).
final class const DeviceSettingsEventReadingTypefaceChosen(
  final ReadingTypeface typeface,
) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [typeface];
}

/// The person turned wider spacing in cards and notes on or off (ADR 0060).
final class const DeviceSettingsEventWiderSpacingChosen({
  required final bool on,
}) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [on];
}

/// The person shows hints' readings from the start, or hides them
/// ([shown]).
final class const DeviceSettingsEventHintReadingsChosen(final bool shown)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [shown];
}

/// The person opens the rail into the sidebar, or closes it ([open]).
final class const DeviceSettingsEventSidebarChosen(final bool open)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [open];
}

/// The person folds the sidebar's [section] (its name), or unfolds it
/// ([folded]).
final class const DeviceSettingsEventSidebarSectionFolded(
  final String section, {
  required final bool folded,
}) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [section, folded];
}

/// The person dragged the assistant's pane to be [width] wide.
final class const DeviceSettingsEventAssistantPaneResized(final double width)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [width];
}

/// The person shows the card browser of [studysetId] one card at a time
/// ([detailed]) or as a grid.
final class const DeviceSettingsEventBrowserViewChosen(
  final String studysetId, {
  required final bool detailed,
}) extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [studysetId, detailed];
}

/// The person dragged the editor beside a PDF to take [share] of the room.
final class const DeviceSettingsEventPdfSidebarDragged(final double share)
    extends DeviceSettingsEvent {
  @override
  List<Object?> get props => [share];
}
