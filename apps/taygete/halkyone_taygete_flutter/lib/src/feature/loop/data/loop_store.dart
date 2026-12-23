import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';

/// Where the band's firmware is asked for and fetched (ADR 0030, D10):
/// from Polar directly, or through the instance.
enum FirmwareVia() {
  polar,
  instance,
}

/// The person's Loop on this phone (ADR 0030, D34): which band, what it was
/// set up with, and what it told last. Never synced: one phone holds the
/// band (D3).
final class const KnownLoop({
  /// Its ID, as Polar's SDK names it.
  required final String id,
  final String? name,

  /// What it was set up with last; null where that isn't known.
  final LoopFigures? figures,

  /// When it was last connected; null while it is.
  final DateTime? lastSeen,
  final int? battery,
  final bool? charging,
  final String? firmware,

  /// The last of the band's days the person's database holds sealed, which
  /// the band may delete (ADR 0030, D38); null before the first.
  final DateTime? keptUntil,

  /// When its days were last read with the app open.
  final DateTime? lastRead,

  /// The band's training sessions taken in (D39), by ID, each with its
  /// date, so that one isn't brought again, deleted in Taygete or not.
  final Map<String, DateTime> takenSessions = const {},

  /// Where its firmware comes from (D10), and the band's date it was last
  /// asked for, once a day (D40); the update offered then, if any.
  final FirmwareVia firmwareVia = FirmwareVia.polar,
  final DateTime? firmwareChecked,
  final String? firmwareOffered,
}) with Equatable {
  KnownLoop copyWith({
    String? name,
    LoopFigures? figures,
    DateTime? Function()? lastSeen,
    int? battery,
    bool? charging,
    String? firmware,
    DateTime? keptUntil,
    DateTime? lastRead,
    Map<String, DateTime>? takenSessions,
    FirmwareVia? firmwareVia,
    DateTime? firmwareChecked,
    String? Function()? firmwareOffered,
  }) => KnownLoop(
    id: id,
    name: name ?? this.name,
    figures: figures ?? this.figures,
    lastSeen: lastSeen == null ? this.lastSeen : lastSeen(),
    battery: battery ?? this.battery,
    charging: charging ?? this.charging,
    firmware: firmware ?? this.firmware,
    keptUntil: keptUntil ?? this.keptUntil,
    lastRead: lastRead ?? this.lastRead,
    takenSessions: takenSessions ?? this.takenSessions,
    firmwareVia: firmwareVia ?? this.firmwareVia,
    firmwareChecked: firmwareChecked ?? this.firmwareChecked,
    firmwareOffered: firmwareOffered == null
        ? this.firmwareOffered
        : firmwareOffered(),
  );

  @override
  List<Object?> get props => [
    id,
    name,
    figures,
    lastSeen,
    battery,
    charging,
    firmware,
    keptUntil,
    lastRead,
    takenSessions,
    firmwareVia,
    firmwareChecked,
    firmwareOffered,
  ];
}

/// Remembers the [KnownLoop] in `loop.json` of the person's folder; a file
/// it can't read is none.
class LoopStore(final File _file) {
  KnownLoop? read() {
    if (!_file.existsSync()) {
      return null;
    }
    try {
      return switch (jsonDecode(_file.readAsStringSync())) {
        {'id': final String id} && final Map<String, Object?> json => KnownLoop(
          id: id,
          name: _as<String>(json['name']),
          figures: switch (json['figures']) {
            final Map<String, Object?> figures => LoopFigures.fromMap(figures),
            _ => null,
          },
          lastSeen: switch (json['lastSeen']) {
            final String seen => DateTime.tryParse(seen),
            _ => null,
          },
          battery: _as<int>(json['battery']),
          charging: _as<bool>(json['charging']),
          firmware: _as<String>(json['firmware']),
          keptUntil: dateOfKey(json['keptUntil']),
          lastRead: switch (json['lastRead']) {
            final String read => DateTime.tryParse(read),
            _ => null,
          },
          takenSessions: {
            if (json['takenSessions'] case final Map<String, Object?> taken)
              for (final MapEntry(:key, :value) in taken.entries)
                key: ?dateOfKey(value),
          },
          firmwareVia: json['firmwareVia'] == FirmwareVia.instance.name
              ? FirmwareVia.instance
              : FirmwareVia.polar,
          firmwareChecked: dateOfKey(json['firmwareChecked']),
          firmwareOffered: _as<String>(json['firmwareOffered']),
        ),
        _ => null,
      };
    } on FormatException {
      log('The Loop not read', name: 'Loop');
      return null;
    }
  }

  void save(KnownLoop loop) => _file.writeAsStringSync(
    jsonEncode({
      'id': loop.id,
      'name': ?loop.name,
      'figures': ?loop.figures?.toMap(),
      'lastSeen': ?loop.lastSeen?.toUtc().toIso8601String(),
      'battery': ?loop.battery,
      'charging': ?loop.charging,
      'firmware': ?loop.firmware,
      'keptUntil': ?switch (loop.keptUntil) {
        final date? => dayKey(date),
        null => null,
      },
      'lastRead': ?loop.lastRead?.toUtc().toIso8601String(),
      if (loop.takenSessions.isNotEmpty)
        'takenSessions': {
          for (final MapEntry(:key, :value) in loop.takenSessions.entries)
            key: dayKey(value),
        },
      if (loop.firmwareVia != FirmwareVia.polar)
        'firmwareVia': loop.firmwareVia.name,
      'firmwareChecked': ?switch (loop.firmwareChecked) {
        final date? => dayKey(date),
        null => null,
      },
      'firmwareOffered': ?loop.firmwareOffered,
    }),
  );

  void forget() {
    if (_file.existsSync()) {
      _file.deleteSync();
    }
  }
}

T? _as<T>(Object? value) => value is T ? value : null;
