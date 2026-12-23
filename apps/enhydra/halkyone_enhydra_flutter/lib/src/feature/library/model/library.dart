import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

/// What a library item is kept as in sittings and favourites, beside
/// Enhydra's own practices (ADR 0038, D16): its id under `library/`, so
/// the operator's slugs never meet Enhydra's.
String libraryPracticeId(String itemId) => 'library/$itemId';

/// The item's id a sitting or favourite [practiceId] names; null for one of
/// Enhydra's own.
String? libraryItemIdOf(String? practiceId) =>
    practiceId != null && practiceId.startsWith('library/')
    ? practiceId.substring('library/'.length)
    : null;

/// The person's favourites of the library: the settings' list keeps them
/// beside Enhydra's practices, under [libraryPracticeId].
extension LibraryFavourites on EnhydraSettings {
  /// The library items among the favourites, by their ids.
  List<String> get libraryFavourites => [
    for (final id in favourites) ?libraryItemIdOf(id),
  ];
}

/// The primary language of a [tag] (`de-CH`: `de`), by which the library
/// groups what is spoken.
String languageKey(String tag) => tag.split('-').first.toLowerCase();

/// The category of sounds, which may play looped under a silent sitting.
const soundCategory = 'sound';

/// A lesson done: the course's and the item's ids.
typedef DoneLesson = ({String course, String item});

extension LibraryCatalogueLookup on LibraryCatalogue {
  /// Whether it offers nothing.
  bool get isEmpty => items.isEmpty;

  LibraryItem? itemById(String id) {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  LibraryCourse? courseById(String id) {
    for (final course in courses) {
      if (course.id == id) {
        return course;
      }
    }
    return null;
  }

  /// The spoken languages its items and courses are in, by [languageKey].
  List<String> get languagesUsed => {
    for (final item in items) languageKey(item.language),
    for (final course in courses) languageKey(course.language),
  }.toList()..sort();

  /// Of [chosen], the languages to show: none, meaning every one, where there
  /// is only one to choose or none chosen is offered any more.
  List<String> languagesShown(List<String> chosen) {
    final used = languagesUsed;
    return used.length < 2
        ? const []
        : [
            for (final language in chosen)
              if (used.contains(language)) language,
          ];
  }

  /// The categories its items and courses are in, in Enhydra's order and
  /// then the operator's.
  List<String> get categoriesUsed {
    final used = {
      for (final item in items) item.category,
      for (final course in courses) course.category,
    };
    return [
      for (final key in libraryCategoryOrder)
        if (used.contains(key)) key,
      for (final category in categories)
        if (used.contains(category.key)) category.key,
    ];
  }
}

/// Enhydra's own categories, by their keys in the manifest (the server's
/// `libraryCategories`), in the order chips show them.
const libraryCategoryOrder = [
  'meditation',
  'sleep-story',
  'sound',
  'movement',
  'autogenic-training',
  'progressive-muscle-relaxation',
  'routine',
  'dream-journey',
  'knowledge',
  'morning-story',
  'other',
];

/// Whether [item] is what [query] looks for: over its title, description,
/// speaker and [categoryName], as Explore searches practices.
bool itemMatches(LibraryItem item, String query, String categoryName) =>
    matchesSearch(
      '${item.title} ${item.description ?? ''} ${item.speaker ?? ''} '
      '$categoryName',
      query,
    );

/// Whether [course] is what [query] looks for, or one of its lessons'
/// items is.
bool courseMatches(
  LibraryCourse course,
  String query,
  String categoryName,
) => matchesSearch(
  '${course.title} ${course.description ?? ''} $categoryName',
  query,
);

/// How long [audio] plays, in whole minutes (at least one).
int minutesOf(LibraryAudio audio) =>
    ((audio.durationSeconds + 30) ~/ 60).clamp(1, 1 << 20);
