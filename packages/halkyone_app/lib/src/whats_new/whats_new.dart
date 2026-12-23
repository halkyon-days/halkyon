import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// A release's changes as the app bundles them: its `version` and one line
/// for each change, in one language.
typedef ReleaseChanges = ({String version, List<String> changes});

/// Where an app's texts of what each release changed come from: one file
/// for each release and language, `<version>.<language>.txt`, one change a
/// line, each starting with `- `, as `tool/release.dart` writes and the
/// developer edits them (Taygete's ADR 0030, D61).
abstract interface class WhatsNewSource() {
  /// The names of the files there are.
  Future<List<String>> files();

  /// The file [name]'s text.
  Future<String> read(String name);
}

/// The texts bundled with the app in `assets/whats_new/`.
class AssetWhatsNewSource(final AssetBundle _bundle) implements WhatsNewSource {
  static const _folder = 'assets/whats_new/';

  @override
  Future<List<String>> files() async => [
    for (final asset in (await AssetManifest.loadFromAssetBundle(
      _bundle,
    )).listAssets())
      if (asset.startsWith(_folder)) asset.substring(_folder.length),
  ];

  @override
  Future<String> read(String name) => _bundle.loadString('$_folder$name');
}

/// Which version's changes the device showed last.
abstract interface class WhatsNewStore() {
  /// The version; null where none was ever shown, or it can't be read.
  Future<String?> read();

  /// Keeps [version].
  Future<void> write(String version);
}

/// [WhatsNewStore] as a JSON document on the device's shelf
/// (`whats_new.json`); one that can't be read counts as nothing seen.
class DocumentWhatsNewStore(final StoredDocument _document)
    implements WhatsNewStore {
  @override
  Future<String?> read() async {
    try {
      final text = await _document.read();
      return switch (text == null ? null : jsonDecode(text)) {
        {'seen': final String seen} => seen,
        _ => null,
      };
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> write(String version) =>
      _document.write(jsonEncode({'seen': version}));
}

/// What changed in the app, from [_source], for the version that runs
/// ([version]), with what the device showed last in [_store].
class WhatsNew(
  final WhatsNewSource _source,
  final WhatsNewStore _store, {

  /// The version that runs, `<major>.<minor>.<patch>`.
  required final String version,
}) {
  static final _file = RegExp(r'^(\d+)\.(\d+)\.(\d+)\.([a-z]{2,3})\.txt$');

  /// The changes the person hasn't seen, newest first, in [language] (else
  /// English, else whichever there is): every release after the one the
  /// device showed last, up to [version]; nothing on a fresh install, where
  /// nothing changed for them. A device that ran the app before it showed
  /// what's new ([usedBefore], with an account on it) is shown [version]'s
  /// alone. Once asked, the device counts them as seen.
  Future<List<ReleaseChanges>> unseen({
    required String language,
    required bool usedBefore,
  }) async {
    final current = _parse(version);
    if (current == null) {
      return const [];
    }
    final seen = switch (await _store.read()) {
      final seen? => _parse(seen),
      null => null,
    };
    if (seen != null && _compare(seen, current) >= 0) {
      if (_compare(seen, current) > 0) {
        await _store.write(version);
      }
      return const [];
    }
    await _store.write(version);
    if (seen == null && !usedBefore) {
      return const [];
    }
    return await _releases(
      language,
      (release) =>
          _compare(release, current) <= 0 &&
          (seen == null
              ? _compare(release, current) == 0
              : _compare(release, seen) > 0),
    );
  }

  /// The changes of [version] itself, in [language] as [unseen] picks it;
  /// null where the app bundles none.
  Future<ReleaseChanges?> current({required String language}) async {
    final current = _parse(version);
    if (current == null) {
      return null;
    }
    final releases = await _releases(
      language,
      (release) => _compare(release, current) == 0,
    );
    return releases.firstOrNull;
  }

  Future<List<ReleaseChanges>> _releases(
    String language,
    bool Function(List<int> release) wanted,
  ) async {
    // Each release's files by language.
    final byRelease = <String, Map<String, String>>{};
    for (final name in await _source.files()) {
      if (_file.firstMatch(name) case final match?) {
        final release = '${match[1]}.${match[2]}.${match[3]}';
        (byRelease[release] ??= {})[match[4]!] = name;
      }
    }
    final releases = byRelease.keys.where((r) => wanted(_parse(r)!)).toList()
      ..sort((a, b) => _compare(_parse(b)!, _parse(a)!));
    return [
      for (final release in releases)
        if (await _read(byRelease[release]!, language) case final changes
            when changes.isNotEmpty)
          (version: release, changes: changes),
    ];
  }

  Future<List<String>> _read(Map<String, String> files, String language) async {
    final name =
        files[language] ?? files['en'] ?? files.values.firstOrNull ?? '';
    try {
      return changesOf(await _source.read(name));
    } on Exception {
      return const [];
    }
  }

  static List<int>? _parse(String version) {
    final parts = version.split('+').first.split('.');
    if (parts.length != 3) {
      return null;
    }
    final numbers = [for (final part in parts) int.tryParse(part)];
    return numbers.contains(null) ? null : numbers.cast<int>();
  }

  static int _compare(List<int> a, List<int> b) {
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) {
        return a[i].compareTo(b[i]);
      }
    }
    return 0;
  }
}

/// The changes a file of what's new lists: its lines starting with `- `,
/// without it.
List<String> changesOf(String text) => [
  for (final line in const LineSplitter().convert(text))
    if (line.trim() case final line when line.startsWith('- '))
      line.substring(2).trim(),
];
