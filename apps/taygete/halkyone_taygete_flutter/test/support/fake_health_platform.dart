import 'dart:async';

import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';

/// Health Connect as tests set it up: what it grants when asked, the
/// records Taygete wrote by their client IDs, and the sessions other apps
/// wrote, a changes token being how many of them were there.
class FakeHealthPlatform({
  var HealthAvailability available = HealthAvailability.available,
  Set<HealthAccess>? grants,
}) implements HealthPlatform {
  /// What the person grants when asked; everything by default.
  final Set<HealthAccess> grants = grants ?? HealthAccess.values.toSet();

  /// What is granted now.
  final grantedNow = <HealthAccess>{};

  /// What Taygete asked for, each time.
  final asked = <Set<HealthAccess>>[];

  /// Taygete's records by their client IDs, as last written.
  final written = <String, HealthRecord>{};

  /// How many times Taygete wrote.
  int writes = 0;

  /// Other apps' sessions, in the order they wrote them.
  final others = <OtherSession>[];

  /// What each of [others] recorded, by its ID.
  final samplesOf = <String, OtherSamples>{};

  /// Each session's route, by its ID; asking for one not here is refused.
  final routes = <String, List<Fix>>{};

  /// Whether the changes tokens handed out have expired.
  bool tokensExpired = false;

  /// How many times the sessions were read whole, since when.
  final fullReads = <DateTime>[];

  final _rationale = StreamController<void>.broadcast();

  /// Health Connect asking for Taygete's rationale.
  void askForRationale() => _rationale.add(null);

  @override
  Future<HealthAvailability> availability() async => available;

  @override
  Future<Set<HealthAccess>> granted() async => {...grantedNow};

  @override
  Future<Set<HealthAccess>> ask(Set<HealthAccess> wanted) async {
    asked.add(wanted);
    grantedNow.addAll(wanted.intersection(grants));
    return {...grantedNow};
  }

  @override
  Future<void> write(List<HealthRecord> records) async {
    if (!grantedNow.contains(HealthAccess.write)) {
      throw HealthRefused();
    }
    writes++;
    for (final record in records) {
      final before = written[record.clientId];
      if (before == null || before.version < record.version) {
        written[record.clientId] = record;
      }
    }
  }

  @override
  Future<void> delete(Map<HealthRecordKind, List<String>> clientIds) async {
    for (final MapEntry(:key, :value) in clientIds.entries) {
      for (final id in value) {
        if (written[id]?.kind == key) {
          written.remove(id);
        }
      }
    }
  }

  void _mayRead() {
    if (!grantedNow.contains(HealthAccess.read)) {
      throw HealthRefused();
    }
  }

  @override
  Future<String> changesToken() async {
    _mayRead();
    return '${others.length}';
  }

  @override
  Future<HealthChanges> changes(String token) async {
    _mayRead();
    if (tokensExpired) {
      return const HealthChanges(expired: true);
    }
    return HealthChanges(
      token: '${others.length}',
      sessions: others.sublist(int.parse(token)),
    );
  }

  @override
  Future<List<OtherSession>> sessions({
    required DateTime from,
    Set<String>? apps,
  }) async {
    _mayRead();
    fullReads.add(from);
    // Health Connect lets Taygete read 30 days back without the history.
    final since = grantedNow.contains(HealthAccess.history)
        ? from
        : DateTime.now().toUtc().subtract(const Duration(days: 30));
    return [
      for (final session in others)
        if (!session.start.isBefore(since) &&
            (apps == null || apps.contains(session.app)))
          session,
    ];
  }

  @override
  Future<OtherSamples> samples(OtherSession session) async {
    _mayRead();
    return samplesOf[session.id] ?? const OtherSamples();
  }

  @override
  Future<List<Fix>?> route(String sessionId) async => routes[sessionId];

  /// Other apps' weights (D64).
  final otherWeights = <HealthWeight>[];

  @override
  Future<List<HealthWeight>> weights({required DateTime from}) async {
    if (!grantedNow.contains(HealthAccess.weight)) {
      throw HealthRefused();
    }
    return [
      for (final weight in otherWeights)
        if (!weight.at.isBefore(from)) weight,
    ];
  }

  /// How many times Health Connect's settings were opened.
  int settingsOpened = 0;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Stream<void> get rationaleRequests => _rationale.stream;
}
