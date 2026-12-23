import 'package:equatable/equatable.dart';

/// When a location reminds of its task (ADR 0033, D32): not at all, on
/// arriving there, or on leaving it.
enum LocationTrigger() {
  none,
  arrive,
  leave,
}

/// A place a task happens at (ADR 0033, D32): what people call it, where it
/// lies, and whether it reminds of the task; several on a task are
/// alternatives (either EDEKA). Kept in the task's sealed payload, so the
/// instance sees none of it.
final class const TaskLocation({
  /// What people call it: `EDEKA`.
  required final String name,
  required final double lat,
  required final double lon,

  /// Its street, district and city, telling two of a name apart.
  final String address = '',

  /// Its object in OpenStreetMap (`W`, `N` or `R`) where it came from there,
  /// for its opening hours and a link to correct them.
  final String? osmType,
  final int? osmId,
  final LocationTrigger trigger = LocationTrigger.none,

  /// What it is in OpenStreetMap (`supermarket`, `village`), for the search's
  /// list alone: kept nowhere, and no part of what tells two places apart.
  final String? kind,
}) with Equatable {
  /// What tells it from any other place, whatever its reminder.
  String get key => '${lat.toStringAsFixed(5)},${lon.toStringAsFixed(5)}';

  /// The same place, reminding as [trigger] says.
  TaskLocation reminding(LocationTrigger trigger) => TaskLocation(
    name: name,
    lat: lat,
    lon: lon,
    address: address,
    osmType: osmType,
    osmId: osmId,
    trigger: trigger,
  );

  @override
  // `kind` stays out: shown while picking, never kept, it isn't what a place
  // is.
  // ignore: leancode_lint/missing_equatable_props
  List<Object?> get props => [name, lat, lon, address, osmType, osmId, trigger];
}

/// [locations] of tasks as the places to offer again, the first named being
/// the first, each once and reminding of nothing, at most [limit]
/// (Todoist's Recent locations): nothing of them is kept but what tasks hold.
List<TaskLocation> recentLocations(
  Iterable<TaskLocation> locations, {
  int limit = 8,
}) {
  final seen = <String>{};
  return [
    for (final location in locations)
      if (seen.add(location.key)) location.reminding(LocationTrigger.none),
  ].take(limit).toList();
}

/// How a task's row names its [locations]: the first, and how many more.
/// [locations] with [added], in place of the same place reminding otherwise.
List<TaskLocation> withLocation(
  List<TaskLocation> locations,
  TaskLocation added,
) => [
  for (final location in locations)
    if (location.key != added.key) location,
  added,
];

String? locationsText(List<TaskLocation> locations) => switch (locations) {
  [] => null,
  [final only] => only.name,
  [final first, ...final rest] => '${first.name} +${rest.length}',
};
