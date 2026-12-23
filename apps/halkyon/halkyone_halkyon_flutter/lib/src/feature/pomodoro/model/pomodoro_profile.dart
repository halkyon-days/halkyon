import 'package:equatable/equatable.dart';

/// How a Pomodoro timer runs: how long focus and breaks last, after how
/// many focus phases a long break comes, which phases start by themselves,
/// and whether the device keeps quiet while focusing (decided 2026-10-07,
/// as Goodtime does).
final class const PomodoroProfile({
  /// Identifies it among the person's profiles.
  required final String id,

  /// The name the person gave it; null for a built-in profile, which the
  /// app names in its own language.
  final String? name,

  /// How long a focus phase lasts.
  final int focusMinutes = 25,

  /// How long a short break lasts.
  final int shortBreakMinutes = 5,

  /// How long a long break lasts; [noLongBreak] for none.
  final int longBreakMinutes = 15,

  /// After how many focus phases a long break comes.
  final int longBreakAfter = 4,

  /// Whether a focus phase starts by itself after a break.
  final bool autoStartFocus = false,

  /// Whether a break starts by itself after a focus phase.
  final bool autoStartBreaks = false,

  /// Whether the device keeps quiet (Do Not Disturb) while focusing.
  final bool doNotDisturb = false,
}) with Equatable {
  /// 25 minutes of focus, 5 of break, and 15 after four focus phases.
  static const classic = PomodoroProfile(id: 'classic');

  /// 52 minutes of focus and 17 of break, without long breaks.
  static const fiftyTwoSeventeen = PomodoroProfile(
    id: '52-17',
    focusMinutes: 52,
    shortBreakMinutes: 17,
    longBreakMinutes: noLongBreak,
  );

  /// [longBreakMinutes] for no long break.
  static const noLongBreak = 0;

  /// The shortest a phase lasts, in minutes.
  static const minMinutes = 1;

  /// The longest a phase lasts, in minutes.
  static const maxMinutes = 180;

  /// The most focus phases before a long break.
  static const maxLongBreakAfter = 12;

  /// Whether long breaks come at all.
  bool get hasLongBreak => longBreakMinutes != noLongBreak;

  /// This profile with some fields replaced, the numbers kept in range.
  PomodoroProfile copyWith({
    String? name,
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? longBreakAfter,
    bool? autoStartFocus,
    bool? autoStartBreaks,
    bool? doNotDisturb,
  }) => PomodoroProfile(
    id: id,
    name: name ?? this.name,
    focusMinutes: (focusMinutes ?? this.focusMinutes).clamp(
      minMinutes,
      maxMinutes,
    ),
    shortBreakMinutes: (shortBreakMinutes ?? this.shortBreakMinutes).clamp(
      minMinutes,
      maxMinutes,
    ),
    longBreakMinutes: (longBreakMinutes ?? this.longBreakMinutes).clamp(
      noLongBreak,
      maxMinutes,
    ),
    longBreakAfter: (longBreakAfter ?? this.longBreakAfter).clamp(
      2,
      maxLongBreakAfter,
    ),
    autoStartFocus: autoStartFocus ?? this.autoStartFocus,
    autoStartBreaks: autoStartBreaks ?? this.autoStartBreaks,
    doNotDisturb: doNotDisturb ?? this.doNotDisturb,
  );

  /// This profile as JSON, as the person's settings and the running timer
  /// keep it.
  Map<String, Object?> toJson() => {
    'id': id,
    'name': ?name,
    'focus': focusMinutes,
    'shortBreak': shortBreakMinutes,
    'longBreak': longBreakMinutes,
    'longBreakAfter': longBreakAfter,
    if (autoStartFocus) 'autoStartFocus': true,
    if (autoStartBreaks) 'autoStartBreaks': true,
    if (doNotDisturb) 'doNotDisturb': true,
  };

  /// The profile in [json]; a [FormatException] for anything else. Fields
  /// left out are as they come.
  static PomodoroProfile fromJson(Object? json) {
    if (json case {'id': final String id}) {
      T read<T>(String key, T fallback) => switch (json[key]) {
        null => fallback,
        final T value => value,
        _ => throw FormatException('A Pomodoro profile has a malformed $key.'),
      };
      return PomodoroProfile(id: id).copyWith(
        name: read<String?>('name', null),
        focusMinutes: read('focus', 25),
        shortBreakMinutes: read('shortBreak', 5),
        longBreakMinutes: read('longBreak', 15),
        longBreakAfter: read('longBreakAfter', 4),
        autoStartFocus: read('autoStartFocus', false),
        autoStartBreaks: read('autoStartBreaks', false),
        doNotDisturb: read('doNotDisturb', false),
      );
    }
    throw const FormatException('Not a Pomodoro profile.');
  }

  @override
  List<Object?> get props => [
    id,
    name,
    focusMinutes,
    shortBreakMinutes,
    longBreakMinutes,
    longBreakAfter,
    autoStartFocus,
    autoStartBreaks,
    doNotDisturb,
  ];
}

/// A person's Pomodoro profiles, which follow them to every device, and the
/// one chosen (decided 2026-10-07: the profiles synced, the running timer
/// each device's own).
final class const PomodoroSettings({
  /// The profiles, in the order the person sees them.
  final List<PomodoroProfile> profiles = const [
    PomodoroProfile.classic,
    PomodoroProfile.fiftyTwoSeventeen,
  ],

  /// The id of the chosen profile.
  final String selectedId = 'classic',
}) with Equatable {
  /// The chosen profile; the first if it is gone, Classic if none is left.
  PomodoroProfile get selected =>
      profiles.where((profile) => profile.id == selectedId).firstOrNull ??
      profiles.firstOrNull ??
      PomodoroProfile.classic;

  /// These settings with [profile] in place of the one with its id, or
  /// added after the others.
  PomodoroSettings withProfile(PomodoroProfile profile) => PomodoroSettings(
    profiles: [
      for (final each in profiles)
        if (each.id == profile.id) profile else each,
      if (!profiles.any((each) => each.id == profile.id)) profile,
    ],
    selectedId: selectedId,
  );

  /// These settings without the profile [id]; the first one left is chosen
  /// if it was.
  PomodoroSettings withoutProfile(String id) {
    final left = [
      for (final each in profiles)
        if (each.id != id) each,
    ];
    return PomodoroSettings(
      profiles: left,
      selectedId: selectedId == id && left.isNotEmpty
          ? left.first.id
          : selectedId,
    );
  }

  /// These settings with the profile [id] chosen.
  PomodoroSettings withSelected(String id) =>
      PomodoroSettings(profiles: profiles, selectedId: id);

  @override
  List<Object?> get props => [profiles, selectedId];
}
