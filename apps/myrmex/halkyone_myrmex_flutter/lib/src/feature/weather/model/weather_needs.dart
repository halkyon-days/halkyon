import 'package:equatable/equatable.dart';

/// One thing a task can need of the weather (D40).
enum WeatherNeed() {
  dry,
  sunny,
  temperature,
  calm,
}

/// What a task needs of the weather (D40): [dry], [sunny], [calm], and its
/// hours' temperatures [from] and [to] (°C, either open).
final class const WeatherNeeds({
  final bool dry = false,
  final bool sunny = false,
  final bool calm = false,
  final double? from,
  final double? to,
}) with Equatable {
  /// *Not freezing*: from this on.
  static const notFreezing = 1.0;

  /// *Warm*: from this on.
  static const warm = 18.0;

  /// Whether it needs nothing.
  bool get isEmpty => !dry && !sunny && !calm && from == null && to == null;

  /// What it needs, in [WeatherNeed]'s order.
  Set<WeatherNeed> get needs => {
    if (dry) WeatherNeed.dry,
    if (sunny) WeatherNeed.sunny,
    if (from != null || to != null) WeatherNeed.temperature,
    if (calm) WeatherNeed.calm,
  };

  WeatherNeeds copyWith({
    bool? dry,
    bool? sunny,
    bool? calm,
    double? Function()? from,
    double? Function()? to,
  }) => WeatherNeeds(
    dry: dry ?? this.dry,
    sunny: sunny ?? this.sunny,
    calm: calm ?? this.calm,
    from: from == null ? this.from : from(),
    to: to == null ? this.to : to(),
  );

  @override
  List<Object?> get props => [dry, sunny, calm, from, to];
}
