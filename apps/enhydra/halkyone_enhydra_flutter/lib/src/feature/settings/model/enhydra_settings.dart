import 'package:equatable/equatable.dart';

/// The bells a sitting rings (ADR 0038, D5): Enhydra's own sounds,
/// synthesised by `apps/enhydra/tool/bells.py`.
enum Bell(
  /// The file in `assets/bells/`.
  final String asset,
) {
  /// A singing bowl's long hum.
  bowl('bells/bowl.wav'),

  /// A small bell's bright ring.
  smallBell('bells/small_bell.wav'),

  /// A wooden block's knock.
  woodBlock('bells/wood_block.wav'),
}

/// The person's settings of Enhydra's (ADR 0038, D11), the same on each of
/// their devices: the bell, whether a sitting starts with it, how often it
/// rings between (0: never), whether the screen stays on while sitting, the
/// silent timer's length, the favourite practices, whether the streak
/// shows, and whether Today asks for last night's dream in the morning
/// (D14).
final class const EnhydraSettings({
  final Bell bell = Bell.bowl,
  final bool startBell = true,
  final int intervalMinutes = 0,
  final bool keepScreenOn = true,
  final int timerMinutes = 10,
  final List<String> favourites = const [],
  final bool showStreak = true,
  final bool dreamPrompt = true,

  /// The spoken languages the library shows, by primary language (`en`, `de`);
  /// empty for every one.
  final List<String> libraryLanguages = const [],
}) with Equatable {
  /// The silent timer's shortest length, in minutes.
  static const minTimerMinutes = 1;

  /// The silent timer's longest length, in minutes.
  static const maxTimerMinutes = 120;

  /// How often the bell may ring between, in minutes; 0 for never.
  static const intervalChoices = [0, 1, 2, 3, 5, 10, 15, 20, 30];

  /// Whether the practice [id] is among the favourites.
  bool isFavourite(String id) => favourites.contains(id);

  /// The practice [id] made a favourite, or taken off them.
  EnhydraSettings toggleFavourite(String id) => copyWith(
    favourites: isFavourite(id)
        ? [
            for (final favourite in favourites)
              if (favourite != id) favourite,
          ]
        : [...favourites, id],
  );

  EnhydraSettings copyWith({
    Bell? bell,
    bool? startBell,
    int? intervalMinutes,
    bool? keepScreenOn,
    int? timerMinutes,
    List<String>? favourites,
    bool? showStreak,
    bool? dreamPrompt,
    List<String>? libraryLanguages,
  }) => EnhydraSettings(
    bell: bell ?? this.bell,
    startBell: startBell ?? this.startBell,
    intervalMinutes: intervalMinutes ?? this.intervalMinutes,
    keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    timerMinutes: timerMinutes ?? this.timerMinutes,
    favourites: favourites ?? this.favourites,
    showStreak: showStreak ?? this.showStreak,
    dreamPrompt: dreamPrompt ?? this.dreamPrompt,
    libraryLanguages: libraryLanguages ?? this.libraryLanguages,
  );

  @override
  List<Object?> get props => [
    bell,
    startBell,
    intervalMinutes,
    keepScreenOn,
    timerMinutes,
    favourites,
    showStreak,
    dreamPrompt,
    libraryLanguages,
  ];
}
