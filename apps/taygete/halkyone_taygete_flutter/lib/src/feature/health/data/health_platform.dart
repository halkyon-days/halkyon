import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Whether this device has Health Connect (ADR 0030, D31).
enum HealthAvailability() {
  /// There, built into Android (14 on) or as its app.
  available,

  /// Its app is there but too old for Taygete.
  needsUpdate,

  /// Not there: before Android 14 without its app, or no Android at all.
  unavailable,
}

/// What Taygete may do there, each one switch's permissions (D31).
enum HealthAccess() {
  /// Writing its workouts: sessions, routes, heart rate, speed, power,
  /// distance and elevation gained.
  write,

  /// Reading other apps' sessions, their heart rate, distance and power.
  read,

  /// Reading what is older than 30 days before reading was granted.
  history,

  /// Reading the weights other apps wrote (D64): a scale's, say.
  weight,
}

/// The kinds of record Taygete writes, by their names on the channel.
enum HealthRecordKind() {
  session,
  heartRate,
  speed,
  power,

  /// A ride's crank cadence (D51).
  pedalling,

  /// A run's or walk's steps a minute (D51).
  stepsCadence,
  distance,
  elevation,
}

/// A record Taygete writes to Health Connect (D31): its client record ID,
/// which a record written again with a higher [version] replaces, and the
/// time it covers.
sealed class const HealthRecord({
  required final String clientId,
  required final int version,
  required final DateTime start,
  required final DateTime end,
}) with Equatable {
  /// What it is.
  HealthRecordKind get kind;

  @override
  List<Object?> get props => [kind, clientId, version, start, end];
}

/// A workout as a session: its activity, name, notes, pauses and route.
final class const HealthSession({
  required super.clientId,
  required super.version,
  required super.start,
  required super.end,
  required final Activity activity,
  final String? title,
  final String? notes,

  /// Each pause, from its start to its end.
  final List<(DateTime, DateTime)> pauses = const [],

  /// The fixes it moved by; none for a row.
  final List<Fix> route = const [],
}) extends HealthRecord {
  @override
  HealthRecordKind get kind => HealthRecordKind.session;

  @override
  List<Object?> get props => [
    ...super.props,
    activity,
    title,
    notes,
    pauses,
    route,
  ];
}

/// Samples of one kind over a stretch: the heart rate in beats a minute,
/// the speed in metres a second, or power in watts.
final class const HealthSamples({
  @override required final HealthRecordKind kind,
  required super.clientId,
  required super.version,
  required super.start,
  required super.end,
  required final List<(DateTime, num)> samples,
}) extends HealthRecord {
  @override
  // The kind is in the base's props already; named again for the lint,
  // which reads this class alone.
  List<Object?> get props => [...super.props, kind, samples];
}

/// A total over the workout: its distance or elevation gained, in metres.
final class const HealthTotal({
  @override required final HealthRecordKind kind,
  required super.clientId,
  required super.version,
  required super.start,
  required super.end,
  required final num metres,
}) extends HealthRecord {
  @override
  // As above.
  List<Object?> get props => [...super.props, kind, metres];
}

/// Whether another app's session has a route Taygete may read.
enum RouteAvailability() {
  /// There, readable.
  readable,

  /// There, asking the person's consent for this session.
  asksConsent,

  /// None.
  none,
}

/// A session another app wrote (D31).
final class const OtherSession({
  /// Health Connect's ID of it.
  required final String id,

  /// The app that wrote it, its package, and its name where Android lets
  /// Taygete see it.
  required final String app,
  final String? appName,
  required final DateTime start,
  required final DateTime end,

  /// Taygete's activity for it; null for one Taygete doesn't record.
  final Activity? activity,
  final String? title,
  final String? notes,
  final List<(DateTime, DateTime)> pauses = const [],
  final RouteAvailability route = RouteAvailability.none,
}) with Equatable {
  @override
  List<Object?> get props => [
    id,
    app,
    appName,
    start,
    end,
    activity,
    title,
    notes,
    pauses,
    route,
  ];
}

/// What another app recorded over one of its sessions.
final class const OtherSamples({
  final List<HeartRate> heartRates = const [],

  /// Its distance, summed; null where it wrote none.
  final double? metres,

  /// Its power, in watts.
  final List<(DateTime, double)> power = const [],
}) with Equatable {
  @override
  List<Object?> get props => [heartRates, metres, power];
}

/// The sessions other apps wrote since a changes token, and the token to
/// ask with next; [expired] where the token was too old, all to be read
/// again.
final class const HealthChanges({
  final String? token,
  final List<OtherSession> sessions = const [],
  final bool expired = false,
}) with Equatable {
  @override
  List<Object?> get props => [token, sessions, expired];
}

/// A weight another app wrote (D64): Health Connect's ID of it, when it was
/// measured, how heavy, and the app's package.
final class const HealthWeight({
  required final String id,
  required final DateTime at,
  required final double kilograms,
  required final String app,
}) with Equatable {
  @override
  List<Object?> get props => [id, at, kilograms, app];
}

/// The person refused what Health Connect needed, or took it back.
final class HealthRefused() implements Exception;

/// Health Connect on this device (D30): Android's, through Taygete's own
/// Kotlin, or a fake in tests.
abstract interface class HealthPlatform() {
  /// Whether it is here.
  Future<HealthAvailability> availability();

  /// What Taygete is granted.
  Future<Set<HealthAccess>> granted();

  /// Asks for [wanted] where not granted yet, and answers what is granted.
  Future<Set<HealthAccess>> ask(Set<HealthAccess> wanted);

  /// Writes [records], each replacing the one of its client ID; throws
  /// [HealthRefused] without the permission.
  Future<void> write(List<HealthRecord> records);

  /// Deletes Taygete's records of these client IDs.
  Future<void> delete(Map<HealthRecordKind, List<String>> clientIds);

  /// A token to ask for the sessions written after now.
  Future<String> changesToken();

  /// The sessions other apps wrote since [token].
  Future<HealthChanges> changes(String token);

  /// Other apps' sessions since [from] (as far back as Health Connect lets
  /// Taygete read), of [apps] where given.
  Future<List<OtherSession>> sessions({
    required DateTime from,
    Set<String>? apps,
  });

  /// What [session]'s app recorded over it.
  Future<OtherSamples> samples(OtherSession session);

  /// [sessionId]'s route, asking the person where Health Connect wants it;
  /// null where they refused or there is none.
  Future<List<Fix>?> route(String sessionId);

  /// The weights other apps wrote since [from] (as far back as Health
  /// Connect lets Taygete read); throws [HealthRefused] without the
  /// permission.
  Future<List<HealthWeight>> weights({required DateTime from});

  /// Opens Health Connect's settings, where what Taygete is granted changes.
  Future<void> openSettings();

  /// Fires when Health Connect asks for Taygete's rationale (D31).
  Stream<void> get rationaleRequests;
}
