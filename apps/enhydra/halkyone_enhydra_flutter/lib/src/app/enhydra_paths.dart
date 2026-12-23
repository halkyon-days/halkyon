/// The app's locations (ADR 0038, D2, D14): the four tabs, a practice's
/// page in Explore, and the sitting, a dream and Settings over the tabs.
abstract final class EnhydraPaths() {
  /// Today, where the app opens.
  static const today = '/';

  /// Explore: every practice, by goal and kind.
  static const explore = '/explore';

  /// A practice's page, in Explore.
  static String practice(String id) => '/explore/practices/$id';

  /// A library item's page, in Explore (D16); as a lesson of [courseId]
  /// where given.
  static String libraryItem(String id, {String? courseId}) =>
      '/explore/library/${Uri.encodeComponent(id)}'
      '${courseId == null ? '' : '?course=${Uri.encodeQueryComponent(courseId)}'}';

  /// A library course's page, in Explore (D16).
  static String libraryCourse(String id) =>
      '/explore/courses/${Uri.encodeComponent(id)}';

  /// A library recording playing, over the tabs (D16).
  static const listening = '/listening';

  /// The library's credits and licences (D16).
  static const libraryCredits = '/library-credits';

  /// The Journal: the dreams the person wrote down (D14).
  static const journal = '/journal';

  /// A new dream to write, over the tabs.
  static const newDream = '/dream';

  /// A new dream, already listening (D15).
  static const spokenDream = '/dream?speak=1';

  /// The dream [id], to read and edit, over the tabs.
  static String dream(String id) => '/dream/$id';

  /// Profile: every Halkyon app's, then the person's practice.
  static const profile = '/profile';

  /// A sitting under way, over the tabs.
  static const sitting = '/sitting';

  /// Settings, over the tabs.
  static const settings = '/settings';
}
