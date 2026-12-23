import 'package:equatable/equatable.dart';

// Japanese's dictionaries on the device (ADR 0012, decided 2026-10-15):
// MeCab's IPADIC and the instance's JMdict, downloaded from the instance once
// the person agrees, so subtitles are cut into words and looked up without
// their text leaving the device.

/// A file the instance offers devices: what it is ([name]: `mecab-ipadic`,
/// or a dictionary by its source and meaning language, `jmdict-en`), where
/// to get it, its SHA-256 in hex and its size in bytes.
final class const DeviceFile({
  required final String name,
  required final Uri url,
  required final String sha256,
  required final int size,
}) with Equatable {
  @override
  List<Object?> get props => [name, url, sha256, size];
}

/// The dictionaries as installed on the device: MeCab's dictionary in the
/// folder [ipadic] and the instance's dictionary of [source] with meanings
/// in [glossLanguage] in the database [database] (both names within the
/// device's dictionaries' folder), the files they came from ([files]: each
/// name with its SHA-256), how much room they take, and when they were
/// installed and the instance last asked for newer ones.
final class const DeviceInstallation({
  required final String ipadic,
  required final String database,
  required final String source,
  required final String glossLanguage,
  required final Map<String, String> files,
  required final int bytes,
  required final DateTime installedAt,
  required final DateTime checkedAt,
}) with Equatable {
  /// It as kept in the folder's manifest.
  Map<String, Object?> toJson() => {
    'ipadic': ipadic,
    'database': database,
    'source': source,
    'glossLanguage': glossLanguage,
    'files': files,
    'bytes': bytes,
    'installedAt': installedAt.toUtc().toIso8601String(),
    'checkedAt': checkedAt.toUtc().toIso8601String(),
  };

  /// It as [json] keeps it; null for what isn't one.
  static DeviceInstallation? fromJson(Object? json) => switch (json) {
    {
      'ipadic': final String ipadic,
      'database': final String database,
      'source': final String source,
      'glossLanguage': final String glossLanguage,
      'files': final Map<String, Object?> files,
      'bytes': final int bytes,
      'installedAt': final String installedAt,
      'checkedAt': final String checkedAt,
    } =>
      DeviceInstallation(
        ipadic: ipadic,
        database: database,
        source: source,
        glossLanguage: glossLanguage,
        files: {
          for (final MapEntry(:key, :value) in files.entries)
            if (value is String) key: value,
        },
        bytes: bytes,
        installedAt: DateTime.parse(installedAt),
        checkedAt: DateTime.parse(checkedAt),
      ),
    _ => null,
  };

  /// It with the instance asked for newer files [at].
  DeviceInstallation checked(DateTime at) => DeviceInstallation(
    ipadic: ipadic,
    database: database,
    source: source,
    glossLanguage: glossLanguage,
    files: files,
    bytes: bytes,
    installedAt: installedAt,
    checkedAt: at,
  );

  @override
  List<Object?> get props => [
    ipadic,
    database,
    source,
    glossLanguage,
    files,
    bytes,
    installedAt,
    checkedAt,
  ];
}

/// How far a download has come: [received] of [total] bytes, then
/// [preparing] the dictionaries from what came.
final class const DeviceDictionaryProgress({
  required final int received,
  required final int total,
  final bool preparing = false,
}) with Equatable {
  @override
  List<Object?> get props => [received, total, preparing];
}

/// Where the dictionaries on the device stand: what is [installed], whether
/// the person [asked] answered the offer to download them (it is made once
/// per device), a download under way, and whether the last one [failed].
final class const DeviceDictionaryStatus({
  final DeviceInstallation? installed,
  final bool asked = false,
  final DeviceDictionaryProgress? progress,
  final bool failed = false,
}) with Equatable {
  @override
  List<Object?> get props => [installed, asked, progress, failed];
}
