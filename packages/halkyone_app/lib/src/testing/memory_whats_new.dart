import 'package:halkyone_app/src/whats_new/whats_new.dart';

/// What's new from `files`, named as the app bundles them
/// (`<version>.<language>.txt`) and holding their texts.
class MemoryWhatsNewSource(final Map<String, String> _files)
    implements WhatsNewSource {
  @override
  Future<List<String>> files() async => _files.keys.toList();

  @override
  Future<String> read(String name) async => _files[name]!;
}

/// Keeps the version shown last in memory, [seen] at first.
class MemoryWhatsNewStore({
  /// The version kept.
  var String? seen,
}) implements WhatsNewStore {
  @override
  Future<String?> read() async => seen;

  @override
  Future<void> write(String version) async => seen = version;
}
