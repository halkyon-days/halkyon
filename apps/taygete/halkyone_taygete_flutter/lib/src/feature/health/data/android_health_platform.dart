import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Health Connect on Android, through the app's own `HealthConnectBridge`
/// (Kotlin, `android/app/src/main/kotlin/`, ADR 0030, D30): times cross in
/// UTC milliseconds, positions in 1e-7 degrees, lengths in centimetres.
class AndroidHealthPlatform() implements HealthPlatform {
  static const _channel = MethodChannel('one.halky.taygete/health');
  static const _rationale = EventChannel('one.halky.taygete/health/rationale');

  @override
  Future<HealthAvailability> availability() async =>
      switch (await _channel.invokeMethod<String>('status')) {
        'available' => HealthAvailability.available,
        'update' => HealthAvailability.needsUpdate,
        _ => HealthAvailability.unavailable,
      };

  @override
  Future<Set<HealthAccess>> granted() async =>
      _accessOf(await _call<List<Object?>>('granted'));

  @override
  Future<Set<HealthAccess>> ask(Set<HealthAccess> wanted) async => _accessOf(
    await _call<List<Object?>>('ask', [
      for (final access in wanted) access.name,
    ]),
  );

  @override
  Future<void> write(List<HealthRecord> records) =>
      _call<void>('write', [for (final record in records) recordJson(record)]);

  @override
  Future<void> delete(Map<HealthRecordKind, List<String>> clientIds) =>
      _call<void>('delete', {
        for (final MapEntry(:key, :value) in clientIds.entries) key.name: value,
      });

  @override
  Future<String> changesToken() async => (await _call<String>('changesToken'))!;

  @override
  Future<HealthChanges> changes(String token) async {
    final answer = (await _call<Map<Object?, Object?>>('changes', token))!;
    if (answer['expired'] == true) {
      return const HealthChanges(expired: true);
    }
    return HealthChanges(
      token: answer['token']! as String,
      sessions: [
        for (final session in answer['sessions']! as List<Object?>)
          sessionOf(session! as Map<Object?, Object?>),
      ],
    );
  }

  @override
  Future<List<OtherSession>> sessions({
    required DateTime from,
    Set<String>? apps,
  }) async => [
    for (final session in (await _call<List<Object?>>('sessions', {
      'from': from.millisecondsSinceEpoch,
      'apps': apps?.toList(),
    }))!)
      sessionOf(session! as Map<Object?, Object?>),
  ];

  @override
  Future<OtherSamples> samples(OtherSession session) async {
    final answer = (await _call<Map<Object?, Object?>>('samples', {
      'app': session.app,
      'start': session.start.millisecondsSinceEpoch,
      'end': session.end.millisecondsSinceEpoch,
    }))!;
    return OtherSamples(
      heartRates: [
        for (final sample in _rows(answer['heartRate']))
          HeartRate(time: _time(sample[0]! as int), bpm: sample[1]! as int),
      ],
      metres: (answer['metres'] as num?)?.toDouble(),
      power: [
        for (final sample in _rows(answer['power']))
          (_time(sample[0]! as int), (sample[1]! as num).toDouble()),
      ],
    );
  }

  @override
  Future<List<Fix>?> route(String sessionId) async {
    final route = await _call<List<Object?>>('route', sessionId);
    return route == null ? null : routeOf(route);
  }

  @override
  Future<List<HealthWeight>> weights({required DateTime from}) async => [
    for (final weight in (await _call<List<Object?>>(
      'weights',
      from.millisecondsSinceEpoch,
    ))!)
      if (weight case {
        'id': final String id,
        'at': final int at,
        'kilograms': final num kilograms,
        'app': final String app,
      })
        HealthWeight(
          id: id,
          at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
          kilograms: kilograms.toDouble(),
          app: app,
        ),
  ];

  @override
  Future<void> openSettings() => _call<void>('openSettings');

  @override
  Stream<void> get rationaleRequests => _rationale.receiveBroadcastStream();

  /// [method] called, its refusal thrown as [HealthRefused].
  static Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      if (error.code == 'refused') {
        throw HealthRefused();
      }
      rethrow;
    }
  }

  static Set<HealthAccess> _accessOf(List<Object?>? names) => {
    for (final name in names ?? const [])
      ?HealthAccess.values.asNameMap()[name],
  };
}

/// [rows], a list of lists as the channel sends them; none for null.
Iterable<List<Object?>> _rows(Object? rows) =>
    (rows as List<Object?>? ?? const []).cast<List<Object?>>();

DateTime _time(int milliseconds) =>
    DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

/// [record] as `HealthRecords.kt` reads it.
Map<String, Object?> recordJson(HealthRecord record) => {
  'kind': record.kind.name,
  'id': record.clientId,
  'version': record.version,
  'start': record.start.millisecondsSinceEpoch,
  'end': record.end.millisecondsSinceEpoch,
  ...switch (record) {
    HealthSession() => {
      'activity': record.activity.name,
      'title': record.title,
      'notes': record.notes,
      'pauses': [
        for (final (from, to) in record.pauses)
          [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
      ],
      'route': [
        for (final fix in record.route)
          [
            fix.time.millisecondsSinceEpoch,
            fix.latE7,
            fix.lonE7,
            fix.altitudeCm,
            fix.accuracyCm,
          ],
      ],
    },
    HealthSamples() => {
      'samples': [
        for (final (time, value) in record.samples)
          [time.millisecondsSinceEpoch, value],
      ],
    },
    HealthTotal() => {'metres': record.metres},
  },
};

/// Another app's session as `HealthRecords.kt` sends it.
OtherSession sessionOf(Map<Object?, Object?> json) => OtherSession(
  id: json['id']! as String,
  app: json['app']! as String,
  appName: json['appName'] as String?,
  start: _time(json['start']! as int),
  end: _time(json['end']! as int),
  activity: Activity.values.asNameMap()[json['activity']],
  title: json['title'] as String?,
  notes: json['notes'] as String?,
  pauses: [
    for (final pause in _rows(json['pauses']))
      (_time(pause[0]! as int), _time(pause[1]! as int)),
  ],
  route: switch (json['route']) {
    'data' => RouteAvailability.readable,
    'consent' => RouteAvailability.asksConsent,
    _ => RouteAvailability.none,
  },
);

/// A route as `HealthRecords.kt` sends it; a location without its accuracy
/// counts as precise, as the app that wrote it kept it.
List<Fix> routeOf(List<Object?> route) => [
  for (final location in _rows(route))
    Fix(
      time: _time(location[0]! as int),
      latE7: location[1]! as int,
      lonE7: location[2]! as int,
      altitudeCm: location.elementAtOrNull(3) as int?,
      accuracyCm: location.elementAtOrNull(4) as int? ?? 0,
    ),
];
