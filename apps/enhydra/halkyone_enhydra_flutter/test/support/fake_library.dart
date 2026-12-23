import 'dart:async';

import 'package:clock/clock.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/guide_player.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';

/// A library of made-up, neutral entries (ADR 0038, D16), with an access
/// until [accessUntil]: a meditation in two lengths, a sound, a sleep story
/// in an operator's own category, and a course of the first two.
LibraryCatalogue sampleCatalogue({DateTime? accessUntil}) => LibraryCatalogue(
  items: [
    const LibraryItem(
      id: 'evening-rest',
      title: 'Evening rest',
      category: 'meditation',
      description: 'A short sitting before sleep.',
      speaker: 'Sample Speaker',
      language: 'en',
      audio: [
        LibraryAudio(
          file: 'aaaaaaaaaaaaaaaaaaaaaaaa.mp3',
          label: 'Short',
          durationSeconds: 300,
          size: 1000,
        ),
        LibraryAudio(
          file: 'bbbbbbbbbbbbbbbbbbbbbbbb.mp3',
          label: 'Long',
          durationSeconds: 1200,
          size: 4000,
        ),
      ],
      licence: 'CC BY 4.0',
      credit: 'Sample Speaker, for the example instance',
    ),
    const LibraryItem(
      id: 'soft-rain',
      title: 'Soft rain',
      category: 'sound',
      language: 'en',
      audio: [
        LibraryAudio(
          file: 'cccccccccccccccccccccccc.ogg',
          durationSeconds: 1800,
          size: 9000,
        ),
      ],
      licence: 'CC0 1.0',
      credit: 'Sample Recordist',
    ),
    const LibraryItem(
      id: 'box-breathing',
      title: 'Box breathing',
      category: 'breathwork',
      language: 'en',
      audio: [
        LibraryAudio(
          file: 'dddddddddddddddddddddddd.mp3',
          durationSeconds: 330,
          size: 2000,
        ),
      ],
      licence: 'CC BY 4.0',
      credit: 'Sample Speaker',
    ),
  ],
  courses: [
    const LibraryCourse(
      id: 'calm-week',
      title: 'A calm week',
      description: 'Evenings to begin with.',
      category: 'meditation',
      language: 'en',
      lessons: [
        LibraryLesson(item: 'evening-rest', title: 'Evening one'),
        LibraryLesson(item: 'soft-rain'),
      ],
    ),
  ],
  categories: [
    const LibraryCategory(
      key: 'breathwork',
      english: 'Breathwork',
      german: 'Atemarbeit',
    ),
  ],
  filesUrl: 'https://enhydra.example.org/library',
  access: 'signed-access',
  accessUntil: accessUntil ?? clock.now().add(const Duration(hours: 12)),
);

/// [LibraryGateway] answering with [answer] (none: no library), or failing
/// where [fails], counting the calls.
class FakeLibraryGateway() implements LibraryGateway {
  LibraryCatalogue answer = const LibraryCatalogue(
    items: [],
    courses: [],
    categories: [],
  );

  /// Whether the instance can't be reached.
  bool fails = false;

  /// How often the catalogue was asked for.
  int calls = 0;

  @override
  Future<LibraryCatalogue> catalogue() async {
    calls++;
    if (fails) {
      throw StateError('offline');
    }
    return answer;
  }
}

/// [CatalogueStore] in memory.
class MemoryCatalogueStore() implements CatalogueStore {
  LibraryCatalogue? kept;

  @override
  Future<LibraryCatalogue?> read() async => kept;

  @override
  Future<void> write(LibraryCatalogue catalogue) async => kept = catalogue;
}

/// [LibraryDownloads] in memory, noting what was fetched from where.
class MemoryLibraryDownloads() implements LibraryDownloads {
  final fetched = <String, Uri>{};

  /// Whether fetching fails, as offline.
  bool fails = false;

  @override
  Future<Set<String>> kept() async => fetched.keys.toSet();

  @override
  Future<String?> pathOf(String served) async =>
      fetched.containsKey(served) ? '/device/library/$served' : null;

  @override
  Future<void> keep(String served, Uri url) async {
    if (fails) {
      throw StateError('offline');
    }
    fetched[served] = url;
  }

  @override
  Future<void> delete(String served) async => fetched.remove(served);
}

/// [GuidePlayer] noting what it was asked, playing nothing; a test moves it
/// on and ends what plays.
class RecordingGuidePlayer() implements GuidePlayer {
  /// Every call, in order: `play <source> loop`, `pause`, `resume`,
  /// `seek <ms>`, `stop`.
  final calls = <String>[];

  /// Whether playing fails.
  bool fails = false;

  final _positions = StreamController<Duration>.broadcast();
  final _finished = StreamController<void>.broadcast();

  /// As the recording moved to [position].
  void moveTo(Duration position) => _positions.add(position);

  /// As the recording played to its end.
  void finish() => _finished.add(null);

  @override
  Stream<Duration> get positions => _positions.stream;

  @override
  Stream<void> get finished => _finished.stream;

  @override
  Future<void> play(GuideSource source, {bool loop = false}) async {
    if (fails) {
      throw StateError('no sound');
    }
    final from = switch (source) {
      GuideUrl(:final url) => '$url',
      GuideFile(:final path) => path,
    };
    calls.add('play $from${loop ? ' loop' : ''}');
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> seek(Duration position) async =>
      calls.add('seek ${position.inMilliseconds}');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> dispose() async {}
}
