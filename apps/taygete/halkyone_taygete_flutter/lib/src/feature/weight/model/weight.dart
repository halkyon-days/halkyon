import 'package:equatable/equatable.dart';

/// Where a weight came from (ADR 0030, D64).
enum WeightSource() {
  /// Entered in Taygete.
  own,

  /// Read from Health Connect on a phone of the person's: another app's,
  /// a scale's say.
  healthConnect,
}

/// A weight the person measured (D64): when, how heavy, and where it came
/// from; one read from Health Connect with that record's ID, so that it is
/// read once, and the app that wrote it.
final class const WeightContent({
  required final DateTime at,
  required final double kilograms,
  final WeightSource source = WeightSource.own,
  final String? healthId,
  final String? app,
}) with Equatable {
  @override
  List<Object?> get props => [at, kilograms, source, healthId, app];
}

/// A weight as kept: its row's ID and its content, null where it doesn't
/// open on this device.
final class const StoredWeight(final String id, final WeightContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
