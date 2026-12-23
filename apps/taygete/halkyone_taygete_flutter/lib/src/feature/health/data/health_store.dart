import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';

/// A workout as it was last written to Health Connect: the version written,
/// a fingerprint of what it was then, and its records' client IDs.
final class const WrittenWorkout({
  required final int version,
  required final int fingerprint,
  required final Map<HealthRecordKind, List<String>> clientIds,
}) with Equatable {
  @override
  List<Object?> get props => [version, fingerprint, clientIds];
}

/// An app that wrote sessions to Health Connect (D31): its name where
/// Android lets Taygete see it, and whether Taygete takes its sessions.
final class const SourceApp({
  final String? name,
  final bool on = false,
}) with Equatable {
  @override
  List<Object?> get props => [name, on];
}

/// Health Connect on this phone, for one person (ADR 0030, D31): never
/// synced, as each phone's Health Connect is its own.
final class const HealthSettings({
  /// Whether Taygete writes its workouts there.
  final bool writes = false,

  /// Whether Health Connect took writing back, which turned it off.
  final bool writeRefused = false,

  /// Whether Taygete reads other apps' sessions from there.
  final bool reads = false,

  /// Whether Health Connect took reading back, which turned it off.
  final bool readRefused = false,

  /// Each workout written, by its ID.
  final Map<String, WrittenWorkout> written = const {},

  /// The changes token reading goes on from; null before the first read.
  final String? token,

  /// The apps seen writing sessions, by their package.
  final Map<String, SourceApp> apps = const {},

  /// The workouts brought in on this phone: Health Connect's session ID by
  /// the workout's, so that one deleted is known for what it was.
  final Map<String, String> imported = const {},

  /// Sessions taken and then deleted in Taygete, by Health Connect's ID, so
  /// that they don't come back.
  final Set<String> dismissed = const {},

  /// Whether Taygete reads other apps' weights from there (D64).
  final bool readsWeights = false,

  /// Whether Health Connect refused the weights or took them back, which
  /// turned reading them off.
  final bool weightsRefused = false,

  /// The weights read on this phone, by Health Connect's ID: each comes in
  /// once, so one deleted in Taygete stays out.
  final Set<String> takenWeights = const {},
}) with Equatable {
  HealthSettings copyWith({
    bool? writes,
    bool? writeRefused,
    bool? reads,
    bool? readRefused,
    Map<String, WrittenWorkout>? written,
    String? Function()? token,
    Map<String, SourceApp>? apps,
    Map<String, String>? imported,
    Set<String>? dismissed,
    bool? readsWeights,
    bool? weightsRefused,
    Set<String>? takenWeights,
  }) => HealthSettings(
    writes: writes ?? this.writes,
    writeRefused: writeRefused ?? this.writeRefused,
    reads: reads ?? this.reads,
    readRefused: readRefused ?? this.readRefused,
    written: written ?? this.written,
    token: token == null ? this.token : token(),
    apps: apps ?? this.apps,
    imported: imported ?? this.imported,
    dismissed: dismissed ?? this.dismissed,
    readsWeights: readsWeights ?? this.readsWeights,
    weightsRefused: weightsRefused ?? this.weightsRefused,
    takenWeights: takenWeights ?? this.takenWeights,
  );

  @override
  List<Object?> get props => [
    writes,
    writeRefused,
    reads,
    readRefused,
    written,
    token,
    apps,
    imported,
    dismissed,
    readsWeights,
    weightsRefused,
    takenWeights,
  ];
}

/// Keeps [HealthSettings] in a file of the person's folder
/// (`health_connect.json`); a file it can't read is none, so writing and
/// reading start off again.
class HealthStore(final File _file) {
  HealthSettings read() {
    if (!_file.existsSync()) {
      return const HealthSettings();
    }
    try {
      final json = jsonDecode(_file.readAsStringSync()) as Map<String, Object?>;
      final kinds = HealthRecordKind.values.asNameMap();
      return HealthSettings(
        writes: json['writes'] == true,
        writeRefused: json['writeRefused'] == true,
        reads: json['reads'] == true,
        readRefused: json['readRefused'] == true,
        written: {
          for (final MapEntry(:key, :value)
              in (json['written'] as Map<String, Object?>? ?? const {}).entries)
            if (value case {
              'version': final int version,
              'fingerprint': final int fingerprint,
              'ids': final Map<String, Object?> ids,
            })
              key: WrittenWorkout(
                version: version,
                fingerprint: fingerprint,
                clientIds: {
                  for (final MapEntry(key: kind, value: list) in ids.entries)
                    ?kinds[kind]: (list! as List<Object?>).cast<String>(),
                },
              ),
        },
        token: json['token'] as String?,
        apps: {
          for (final MapEntry(:key, :value)
              in (json['apps'] as Map<String, Object?>? ?? const {}).entries)
            if (value case {'name': final String? name, 'on': final bool on})
              key: SourceApp(name: name, on: on),
        },
        imported: {
          ...(json['imported'] as Map<String, Object?>? ?? const {})
              .cast<String, String>(),
        },
        dismissed: {
          ...(json['dismissed'] as List<Object?>? ?? const []).cast<String>(),
        },
        readsWeights: json['readsWeights'] == true,
        weightsRefused: json['weightsRefused'] == true,
        takenWeights: {
          ...(json['takenWeights'] as List<Object?>? ?? const [])
              .cast<String>(),
        },
      );
    } on Object catch (error) {
      log(
        'Health Connect settings not read: ${error.runtimeType}',
        name: 'Health',
      );
      return const HealthSettings();
    }
  }

  void save(HealthSettings settings) => _file.writeAsStringSync(
    jsonEncode({
      'writes': settings.writes,
      'writeRefused': settings.writeRefused,
      'reads': settings.reads,
      'readRefused': settings.readRefused,
      'written': {
        for (final MapEntry(:key, :value) in settings.written.entries)
          key: {
            'version': value.version,
            'fingerprint': value.fingerprint,
            'ids': {
              for (final MapEntry(key: kind, value: ids)
                  in value.clientIds.entries)
                kind.name: ids,
            },
          },
      },
      'token': settings.token,
      'apps': {
        for (final MapEntry(:key, :value) in settings.apps.entries)
          key: {'name': value.name, 'on': value.on},
      },
      'imported': settings.imported,
      'dismissed': settings.dismissed.toList(),
      'readsWeights': settings.readsWeights,
      'weightsRefused': settings.weightsRefused,
      'takenWeights': settings.takenWeights.toList(),
    }),
  );
}
