import 'package:equatable/equatable.dart';

/// What the person chose for reminders to move and suggested workouts (ADR
/// 0037, D3): both off until turned on; reminded after [idleMinutes] still,
/// between [from] and [until] (minutes of the day), not between [breakFrom]
/// and [breakUntil], on [days] (1 Monday to 7 Sunday).
final class const MovementSettings({
  final bool remind = false,
  final int idleMinutes = 30,
  final int from = 9 * 60,
  final int until = 18 * 60,
  final int breakFrom = 12 * 60,
  final int breakUntil = 13 * 60,
  final Set<int> days = const {1, 2, 3, 4, 5},
  final bool suggest = false,
}) with Equatable {
  /// The settings [json] holds; the defaults where it holds none.
  factory of(Object? json) {
    if (json is! Map<String, Object?>) {
      return const MovementSettings();
    }
    const fallback = MovementSettings();
    int minutes(String key, int otherwise) => switch (json[key]) {
      final int value when value >= 0 && value <= 24 * 60 => value,
      _ => otherwise,
    };
    return MovementSettings(
      remind: json['remind'] == true,
      idleMinutes: switch (json['idleMinutes']) {
        final int value when idleChoices.contains(value) => value,
        _ => fallback.idleMinutes,
      },
      from: minutes('from', fallback.from),
      until: minutes('until', fallback.until),
      breakFrom: minutes('breakFrom', fallback.breakFrom),
      breakUntil: minutes('breakUntil', fallback.breakUntil),
      days: switch (json['days']) {
        final List<Object?> days => {
          for (final day in days)
            if (day case final int day when day >= 1 && day <= 7) day,
        },
        _ => fallback.days,
      },
      suggest: json['suggest'] == true,
    );
  }

  /// The idle times offered, in minutes.
  static const idleChoices = [15, 20, 30, 45, 60, 90, 120];

  /// Whether the job runs at all.
  bool get on => remind || suggest;

  MovementSettings copyWith({
    bool? remind,
    int? idleMinutes,
    int? from,
    int? until,
    int? breakFrom,
    int? breakUntil,
    Set<int>? days,
    bool? suggest,
  }) => MovementSettings(
    remind: remind ?? this.remind,
    idleMinutes: idleMinutes ?? this.idleMinutes,
    from: from ?? this.from,
    until: until ?? this.until,
    breakFrom: breakFrom ?? this.breakFrom,
    breakUntil: breakUntil ?? this.breakUntil,
    days: days ?? this.days,
    suggest: suggest ?? this.suggest,
  );

  /// As the job and the person's `movement.json` hold it.
  Map<String, Object?> toJson() => {
    'remind': remind,
    'idleMinutes': idleMinutes,
    'from': from,
    'until': until,
    'breakFrom': breakFrom,
    'breakUntil': breakUntil,
    'days': [...days.toList()..sort()],
    'suggest': suggest,
  };

  @override
  List<Object?> get props => [
    remind,
    idleMinutes,
    from,
    until,
    breakFrom,
    breakUntil,
    [...days.toList()..sort()],
    suggest,
  ];
}

/// The notifications' words, in the person's language (D4): written into
/// the job's configuration, as it runs while the app is closed.
final class const MovementTexts({
  required final String channel,
  required final String remindTitle,
  required final String remindText,
  required final String walkingTitle,
  required final String runningTitle,
  required final String suggestText,
}) {
  Map<String, String> toJson() => {
    'channel': channel,
    'remindTitle': remindTitle,
    'remindText': remindText,
    'walkingTitle': walkingTitle,
    'runningTitle': runningTitle,
    'suggestText': suggestText,
  };
}
