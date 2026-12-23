import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';

/// What kind of item a release's file holds.
enum ReleaseKind() {
  studyset,
  card,
  note,
  path,
  step,
  pdf,
}

/// One item of a release, as a release's file holds it: its kind and id,
/// what it is in (a studyset's id there, the published one's for its
/// top-level items; a step's path; null for the published studyset itself),
/// its position, its tags by name, a step's kind, and its payload as synced.
final class const ReleaseEntry({
  required final ReleaseKind kind,
  required final String id,
  required final String? container,
  required final String position,
  required final Map<String, Object?> payload,
  final List<String> tags = const [],
  final String? stepKind,
});

/// The items of [release] by their ids; the files' index (`files.json`)
/// isn't one. Paths it doesn't know are left out.
Map<String, ReleaseEntry> releaseEntries(PublishedRelease release) {
  final rootId = switch (release.items['studyset.json']) {
    {'id': final String id} => id,
    _ => null,
  };
  final entries = <String, ReleaseEntry>{};
  for (final MapEntry(key: path, value: json) in release.items.entries) {
    if (path == 'files.json' || rootId == null) {
      continue;
    }
    final segments = path.split('/');
    final kindAt = segments.indexWhere(_kinds.contains);
    final directory = segments.take(
      kindAt < 0 ? segments.length - 1 : kindAt,
    );
    // The studyset a directory is: its last part, or the published one.
    String studysetOf(Iterable<String> directory) =>
        directory.isEmpty ? rootId : directory.last;
    final (kind, container) = switch (kindAt < 0 ? null : segments[kindAt]) {
      null when segments.last == 'studyset.json' => (
        ReleaseKind.studyset,
        directory.isEmpty
            ? null
            : studysetOf(directory.take(directory.length - 1)),
      ),
      'cards' => (ReleaseKind.card, studysetOf(directory)),
      'notes' => (ReleaseKind.note, studysetOf(directory)),
      'pdfs' => (ReleaseKind.pdf, studysetOf(directory)),
      'paths' when segments.last == 'path.json' => (
        ReleaseKind.path,
        studysetOf(directory),
      ),
      // `paths/<path id>/steps/<id>.json`
      'paths' => (ReleaseKind.step, segments[kindAt + 1]),
      _ => (null, null),
    };
    if (kind == null) {
      continue;
    }
    if (json case {
      'id': final String id,
      'payload': final Map<String, Object?> payload,
    }) {
      entries[id] = ReleaseEntry(
        kind: kind,
        id: id,
        container: container,
        position: switch (json['position']) {
          final String position => position,
          _ => 'a0',
        },
        payload: payload,
        tags: [
          for (final tag in json['tags'] as List<Object?>? ?? const [])
            if (tag case final String name) name,
        ],
        stepKind: switch (json['kind']) {
          final String kind => kind,
          _ => null,
        },
      );
    }
  }
  return entries;
}

const _kinds = {'cards', 'notes', 'paths', 'pdfs'};
