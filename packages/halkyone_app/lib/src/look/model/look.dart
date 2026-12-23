import 'package:equatable/equatable.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How the app looks: as the device does, or always light or dark.
enum Appearance() {
  device,
  light,
  dark,
}

/// A language a person can choose for the app: its BCP 47 `tag`, as the
/// device keeps it (`en-GB`, `de`), and its `name` in its own language (its
/// autonym), as language pickers name them: someone looking for their
/// language may not read the one the app speaks now.
typedef AppLanguage = ({String tag, String name});

/// The device's look of the app (Halkyon Learn's since 2026-10-07, every
/// app's since ADR 0014's amendment of 4 Nov 2026): its appearance, the
/// language it speaks, whether the rail is open into the sidebar from
/// expanded windows on (`NavigationFrame`, decided 10 Nov 2026), and which
/// of the sidebar's sections are folded (`SidebarSection`, decided 17 Nov
/// 2026), and how cards and notes are read: their typeface and spacing
/// (Halkyon's ADR 0060). It stays
/// on the device, follows nobody to another, and applies before anyone is
/// signed in.
final class const Look({
  /// Light, dark, or as the device.
  final Appearance appearance = Appearance.device,

  /// The language's BCP 47 tag, as `en-GB` or `de`; null for the device's.
  final String? language,

  /// Whether the rail is open into the sidebar.
  final bool sidebarOpen = false,

  /// The sidebar's sections folded, by the names the app gives them.
  final Set<String> foldedSidebarSections = const {},

  /// The typeface cards and notes are read in.
  final ReadingTypeface readingTypeface = ReadingTypeface.noto,

  /// Whether cards and notes are read with WCAG's wider text spacing.
  final bool widerSpacing = false,
}) with Equatable {
  /// This look with [appearance] instead.
  Look withAppearance(Appearance appearance) => _copy(appearance: appearance);

  /// This look speaking [language] instead; null for the device's.
  Look withLanguage(String? language) => _copy(language: language);

  /// This look with the sidebar [open] or closed.
  Look withSidebar({required bool open}) => _copy(sidebarOpen: open);

  /// This look with the sidebar's [section] [folded] or not.
  Look withSidebarSection(String section, {required bool folded}) => _copy(
    foldedSidebarSections: folded
        ? {...foldedSidebarSections, section}
        : ({...foldedSidebarSections}..remove(section)),
  );

  /// This look reading cards and notes in [typeface].
  Look withReadingTypeface(ReadingTypeface typeface) =>
      _copy(readingTypeface: typeface);

  /// This look reading cards and notes with wider spacing [on] or off.
  Look withWiderSpacing({required bool on}) => _copy(widerSpacing: on);

  Look _copy({
    Appearance? appearance,
    Object? language = _keep,
    bool? sidebarOpen,
    Set<String>? foldedSidebarSections,
    ReadingTypeface? readingTypeface,
    bool? widerSpacing,
  }) => Look(
    appearance: appearance ?? this.appearance,
    language: identical(language, _keep) ? this.language : language as String?,
    sidebarOpen: sidebarOpen ?? this.sidebarOpen,
    foldedSidebarSections: foldedSidebarSections ?? this.foldedSidebarSections,
    readingTypeface: readingTypeface ?? this.readingTypeface,
    widerSpacing: widerSpacing ?? this.widerSpacing,
  );

  /// How cards and notes are read, for `ReadingLookScope`.
  ReadingLook get reading =>
      ReadingLook(typeface: readingTypeface, widerSpacing: widerSpacing);

  /// The app's theme mode.
  ThemeMode get themeMode => switch (appearance) {
    Appearance.device => ThemeMode.system,
    Appearance.light => ThemeMode.light,
    Appearance.dark => ThemeMode.dark,
  };

  /// The app's locale; null for the device's.
  Locale? get locale => switch (language) {
    final language? => localeOfTag(language),
    null => null,
  };

  /// What this package's own screens follow of it while no person's app
  /// shows.
  LookSettings get settings => (themeMode: themeMode, locale: locale);

  @override
  List<Object?> get props => [
    appearance,
    language,
    sidebarOpen,
    foldedSidebarSections,
    readingTypeface,
    widerSpacing,
  ];
}

/// [Look._copy]'s mark for a value left as it is, null being one to set.
const _keep = Object();

/// The locale of the BCP 47 [tag], as `en-GB`: its language and, where it
/// has one, its region.
Locale localeOfTag(String tag) => switch (tag.split('-')) {
  [final language, final region, ...] => Locale(language, region),
  [final language] => Locale(language),
  // `split` always gives at least one part.
  [] => const Locale('en', 'GB'),
};
