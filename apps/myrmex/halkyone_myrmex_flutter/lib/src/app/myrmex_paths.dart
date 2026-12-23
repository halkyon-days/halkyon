/// The app's locations (ADR 0033, D2): the four tabs, and Settings and the
/// Profile over them.
abstract final class MyrmexPaths() {
  /// Today, where the app opens.
  static const today = '/';

  /// Upcoming: from today on.
  static const upcoming = '/upcoming';

  /// Inbox: what has no project yet.
  static const inbox = '/inbox';

  /// Browse: the projects and labels, and the cog to Settings.
  static const browse = '/browse';

  /// A project's screen, in Browse.
  static String project(String id) => '/browse/projects/$id';

  /// Reporting (D36), in Browse.
  static const reporting = '/browse/reporting';

  /// Filters and labels (D35), in Browse.
  static const filters = '/browse/filters';

  /// A filter's tasks.
  static String filter(String id) => '/browse/filters/$id';

  /// A label's tasks.
  static String label(String id) => '/browse/labels/$id';

  /// Settings, over the tabs.
  static const settings = '/settings';

  /// Notifications, over the tabs (ADR 0052, D19).
  static const notifications = '/notifications';

  /// The person's Profile, every Halkyon app's, over the tabs, opened from
  /// Browse.
  static const profile = '/profile';
}
