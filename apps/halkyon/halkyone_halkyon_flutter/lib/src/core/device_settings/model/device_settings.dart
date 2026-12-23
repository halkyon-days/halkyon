import 'package:equatable/equatable.dart';
import 'package:halkyone_app/halkyone_app.dart' show Appearance;
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart' show ReadingTypeface;

// How the app looks: halkyone_app's, as every Halkyon app's (ADR 0014's
// amendment of 4 Nov 2026); kept here, among the device's own settings, as
// are the reading typeface and spacing (ADR 0060).
export 'package:halkyone_app/halkyone_app.dart' show Appearance;
export 'package:halkyone_ui/halkyone_ui.dart' show ReadingTypeface;

/// The settings of one device, which stay on it (decided 2026-10-07): how the
/// app looks, the language it speaks, the style it cites sources in,
/// whether studying shows the Pomodoro timer, which studysets' card
/// browsers show one card at a time, whether and how the person searches
/// the web from the app, who answered the field last and at which effort,
/// whether writing is checked as it is written, whether the rail is
/// open into the sidebar and which of its sections are folded, how wide
/// the assistant's pane is, which of the library's shelves are folded, and
/// whether hints show their readings.
/// Unlike the person's settings, they don't follow anyone to other devices,
/// and they apply before anyone is signed in.
final class const DeviceSettings({
  /// Light, dark, or as the device.
  final Appearance appearance = Appearance.device,

  /// The language's BCP 47 tag, as `en-GB` or `de`; null for the device's.
  final String? language,

  /// How sources and bibliographies are cited.
  final CitationStyle citationStyle = CitationStyle.apa,

  /// Whether a study session shows the Pomodoro timer's countdown.
  final bool pomodoroWhileStudying = true,

  /// Whether the closed rail lists the favourite studysets below its tabs
  /// (the developer's, 19 Dec 2026, in place of the rail's own toggle,
  /// which added to what it should keep quiet); the open sidebar lists
  /// them whatever this says, under a heading that folds.
  final bool favouritesOnRail = true,

  /// The studysets whose card browser shows one card at a time beside the
  /// list (detail) rather than a grid, as last left.
  final Set<String> detailedBrowsers = const {},

  /// Whether the app offers to search the web (decided 2026-10-10): a
  /// field on Home, a button in the Library, on a studyset and while
  /// studying. Off unless the person turns it on. It also asked an AI
  /// assistant outside the app until ADR 0022, hence its name.
  final bool assistant = false,

  /// The search engine a web search uses, by its name in the assistant's
  /// list; null for the platform's default (the device's own search on
  /// Android, Brave Search elsewhere).
  final String? searchEngine,

  /// The address a custom search engine searches, with `%s` for the
  /// question; null without.
  final String? customSearchUrl,

  /// How much of the room beside a PDF its editor takes, from 0 to 1, as
  /// last dragged; null for the reader's default width.
  final double? pdfSidebarShare,

  /// Who answers the field's next question, picked there or asked last,
  /// kept as soon as it is picked so that every field, the sidebar's and
  /// the rail's button name it (the developer's review, 17 Nov 2026): `web`
  /// for the web search, `assistant:<id>` for an assistant the operator
  /// granted, `own:<id>` for one with the person's own key (ADR 0021);
  /// null before the first.
  final String? askWith,

  /// The effort each assistant was last asked at from the field, by its
  /// key as [askWith] names it (ADR 0021, D63); one the operator no longer
  /// allows counts as none chosen.
  final Map<String, LlmEffort> askEfforts = const {},

  /// Whether the rail is open into the sidebar from expanded windows on
  /// (decided 10 Nov 2026), halkyone_app's `Look.sidebarOpen` kept here.
  final bool sidebarOpen = false,

  /// The open sidebar's sections folded (halkyone_ui's `SidebarSection`,
  /// the developer's, 17 Nov 2026), by their names: `favourites`.
  final Set<String> foldedSidebarSections = const {},

  /// How wide the assistant's pane is, as its border was last dragged
  /// (the developer's, 17 Nov 2026); null for halkyone_ui's default.
  final double? assistantPaneWidth,

  /// The ID of the subject the library is narrowed to (ADR 0041, D8,
  /// decided 10 Nov 2026); null for all subjects.
  final String? librarySubject,

  /// Whose studysets the library shows, `all`, `yours` or `saved` (the
  /// developer's, 16 Nov 2026 as tabs, 17 Nov a dropdown beside the
  /// subjects'); null for all. Kept under a name of its own, so the tab
  /// kept before shows nothing narrowed after the update.
  final String? librarySets,

  /// What the library lists, `all`, `studysets` or `courses` (the
  /// developer's, 19 Dec 2026); null for all.
  final String? libraryKind,

  /// The library's shelves folded on this device (decided 17 Nov 2026),
  /// by their names (`starred`, `lastWeek`, `lastMonth`, `older`); all
  /// open at first. The favourites' shelf, `starred`, was gone from 17 to 21
  /// Nov 2026, and folds again as it was kept.
  final Set<String> foldedShelves = const {},

  /// Whether the editors underline what the instance's LanguageTool finds
  /// as the person writes (ADR 0024, Settings › Writing): on unless turned
  /// off; nothing is checked where the instance checks nothing.
  final bool checkGrammar = true,

  /// Whether the hints sheet shows readings over its sentences (furigana,
  /// pinyin) from the start, as its switch was last left (decided 10 Nov
  /// 2026): on unless turned off.
  final bool hintReadings = true,

  /// The typeface cards and notes are read in (ADR 0060), halkyone_app's
  /// `Look.readingTypeface` kept here.
  final ReadingTypeface readingTypeface = ReadingTypeface.noto,

  /// Whether cards and notes are read with WCAG's wider text spacing (ADR
  /// 0060), `Look.widerSpacing` kept here.
  final bool widerSpacing = false,

  /// Whether a study session keeps the device quiet while it is open (Do
  /// Not Disturb on Android, no banners on GNOME; the developer's list of
  /// 17 Dec 2026): the device's, as the leave to is.
  final bool quietWhileStudying = false,

  /// The studysets whose suggestions from the person's Jellyfin were sent
  /// away (the developer's list of 17 Dec 2026), by their ids.
  final Set<String> hiddenBookSuggestions = const {},
}) with Equatable {
  /// These settings with [appearance] instead.
  DeviceSettings withAppearance(Appearance appearance) =>
      _copy(appearance: appearance);

  /// These settings with [language] instead; null for the device's.
  DeviceSettings withLanguage(String? language) => _copy(language: language);

  /// These settings with [citationStyle] instead.
  DeviceSettings withCitationStyle(CitationStyle citationStyle) =>
      _copy(citationStyle: citationStyle);

  /// These settings with [shown] for the Pomodoro timer while studying.
  DeviceSettings withPomodoroWhileStudying(bool shown) =>
      _copy(pomodoroWhileStudying: shown);

  /// These settings with the favourites listed on the closed rail ([shown])
  /// or not.
  DeviceSettings withFavouritesOnRail(bool shown) =>
      _copy(favouritesOnRail: shown);

  /// These settings with the card browser of [studysetId] showing one card
  /// at a time ([detailed]) or a grid.
  DeviceSettings withBrowserView(String studysetId, {required bool detailed}) =>
      _copy(
        detailedBrowsers: detailed
            ? {...detailedBrowsers, studysetId}
            : ({...detailedBrowsers}..remove(studysetId)),
      );

  /// These settings with searching the web from the app [on] or off.
  DeviceSettings withAssistant(bool on) => _copy(assistant: on);

  /// These settings searching with the engine [name] (null for the
  /// platform's default), at [customUrl] for a custom one.
  DeviceSettings withSearchEngine(String? name, {String? customUrl}) =>
      _copy(searchEngine: name, customSearchUrl: customUrl);

  /// These settings with the editor beside a PDF taking [share] of the
  /// room.
  DeviceSettings withPdfSidebarShare(double share) =>
      _copy(pdfSidebarShare: share);

  /// These settings with [key] picked in the field or asked last ([askWith]).
  DeviceSettings withAskWith(String key) => _copy(askWith: key);

  /// These settings with the assistant [key] asked at [effort].
  DeviceSettings withAskEffort(String key, LlmEffort effort) =>
      _copy(askEfforts: {...askEfforts, key: effort});

  /// These settings with the sidebar [open] or closed.
  DeviceSettings withSidebar({required bool open}) => _copy(sidebarOpen: open);

  /// These settings with the sidebar's [section] [folded] or not.
  DeviceSettings withSidebarSection(String section, {required bool folded}) =>
      _copy(
        foldedSidebarSections: folded
            ? {...foldedSidebarSections, section}
            : ({...foldedSidebarSections}..remove(section)),
      );

  /// These settings with the assistant's pane [width] wide.
  DeviceSettings withAssistantPaneWidth(double width) =>
      _copy(assistantPaneWidth: width);

  /// These settings with the library narrowed to the subject [id]; null
  /// for all subjects.
  DeviceSettings withLibrarySubject(String? id) => _copy(librarySubject: id);

  /// These settings with the library showing the sets [name]d.
  DeviceSettings withLibrarySets(String name) => _copy(librarySets: name);

  /// These settings with the library listing the kind [name]d.
  DeviceSettings withLibraryKind(String name) => _copy(libraryKind: name);

  /// These settings with the library's shelf [shelf] [folded] or open.
  DeviceSettings withShelf(String shelf, {required bool folded}) => _copy(
    foldedShelves: folded
        ? {...foldedShelves, shelf}
        : ({...foldedShelves}..remove(shelf)),
  );

  /// These settings with writing checked as it is written [on] or off.
  DeviceSettings withCheckGrammar(bool on) => _copy(checkGrammar: on);

  /// These settings with hints' readings [shown] from the start or not.
  DeviceSettings withHintReadings({required bool shown}) =>
      _copy(hintReadings: shown);

  /// These settings reading cards and notes in [typeface].
  DeviceSettings withReadingTypeface(ReadingTypeface typeface) =>
      _copy(readingTypeface: typeface);

  /// These settings reading cards and notes with wider spacing [on] or off.
  DeviceSettings withWiderSpacing({required bool on}) =>
      _copy(widerSpacing: on);

  /// These settings with the device kept quiet while studying [on] or not.
  DeviceSettings withQuietWhileStudying({required bool on}) =>
      _copy(quietWhileStudying: on);

  /// These settings with the suggestions for [studysetId] sent away.
  DeviceSettings withBookSuggestionsHidden(String studysetId) =>
      _copy(hiddenBookSuggestions: {...hiddenBookSuggestions, studysetId});

  DeviceSettings _copy({
    Appearance? appearance,
    Object? language = _keep,
    CitationStyle? citationStyle,
    bool? pomodoroWhileStudying,
    bool? favouritesOnRail,
    Set<String>? detailedBrowsers,
    bool? assistant,
    Object? searchEngine = _keep,
    Object? customSearchUrl = _keep,
    double? pdfSidebarShare,
    Object? askWith = _keep,
    Map<String, LlmEffort>? askEfforts,
    bool? checkGrammar,
    bool? sidebarOpen,
    Set<String>? foldedSidebarSections,
    double? assistantPaneWidth,
    Object? librarySubject = _keep,
    String? librarySets,
    String? libraryKind,
    Set<String>? foldedShelves,
    bool? hintReadings,
    ReadingTypeface? readingTypeface,
    bool? widerSpacing,
    bool? quietWhileStudying,
    Set<String>? hiddenBookSuggestions,
  }) => DeviceSettings(
    appearance: appearance ?? this.appearance,
    language: identical(language, _keep) ? this.language : language as String?,
    citationStyle: citationStyle ?? this.citationStyle,
    pomodoroWhileStudying: pomodoroWhileStudying ?? this.pomodoroWhileStudying,
    favouritesOnRail: favouritesOnRail ?? this.favouritesOnRail,
    detailedBrowsers: detailedBrowsers ?? this.detailedBrowsers,
    assistant: assistant ?? this.assistant,
    searchEngine: identical(searchEngine, _keep)
        ? this.searchEngine
        : searchEngine as String?,
    customSearchUrl: identical(customSearchUrl, _keep)
        ? this.customSearchUrl
        : customSearchUrl as String?,
    pdfSidebarShare: pdfSidebarShare ?? this.pdfSidebarShare,
    askWith: identical(askWith, _keep) ? this.askWith : askWith as String?,
    askEfforts: askEfforts ?? this.askEfforts,
    checkGrammar: checkGrammar ?? this.checkGrammar,
    sidebarOpen: sidebarOpen ?? this.sidebarOpen,
    foldedSidebarSections: foldedSidebarSections ?? this.foldedSidebarSections,
    assistantPaneWidth: assistantPaneWidth ?? this.assistantPaneWidth,
    librarySubject: identical(librarySubject, _keep)
        ? this.librarySubject
        : librarySubject as String?,
    librarySets: librarySets ?? this.librarySets,
    libraryKind: libraryKind ?? this.libraryKind,
    foldedShelves: foldedShelves ?? this.foldedShelves,
    hintReadings: hintReadings ?? this.hintReadings,
    readingTypeface: readingTypeface ?? this.readingTypeface,
    widerSpacing: widerSpacing ?? this.widerSpacing,
    quietWhileStudying: quietWhileStudying ?? this.quietWhileStudying,
    hiddenBookSuggestions: hiddenBookSuggestions ?? this.hiddenBookSuggestions,
  );

  @override
  List<Object?> get props => [
    appearance,
    language,
    citationStyle,
    pomodoroWhileStudying,
    favouritesOnRail,
    detailedBrowsers,
    assistant,
    searchEngine,
    customSearchUrl,
    pdfSidebarShare,
    askWith,
    askEfforts,
    checkGrammar,
    sidebarOpen,
    foldedSidebarSections,
    assistantPaneWidth,
    librarySubject,
    librarySets,
    libraryKind,
    foldedShelves,
    hintReadings,
    readingTypeface,
    widerSpacing,
    quietWhileStudying,
    hiddenBookSuggestions,
  ];
}

/// What `DeviceSettings._copy` keeps as it is.
const _keep = Object();
