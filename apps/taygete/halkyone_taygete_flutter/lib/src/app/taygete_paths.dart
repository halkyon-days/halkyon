import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// The app's locations (ADR 0030, D60): the five tabs, a workout's page
/// (D63) and a day's page (D64), the editors and the recording over the
/// tabs, and Settings.
abstract final class TaygetePaths() {
  /// Home, where the app opens: the workouts.
  static const home = '/';

  /// Maps: the routes.
  static const maps = '/maps';

  /// Record, where the device records, with the interval plans.
  static const record = '/record';

  /// Groups, to come.
  static const groups = '/groups';

  /// Profile: the days.
  static const profile = '/profile';

  /// A workout's page, in Home, over the tabs (D63).
  static String workout(String id) => '/workouts/$id';

  /// The page of the day [date], over the tabs (D64), by the band's name for
  /// it.
  static String day(DateTime date) => '/days/${dayKey(date)}';

  /// A route, to plan, over the tabs: the stored one [id], or a new one.
  static String route([String? id]) => '/routes/${id ?? 'new'}';

  /// An interval plan, to write, over the tabs: the stored one [id], or a
  /// new one.
  static String plan([String? id]) => '/plans/${id ?? 'new'}';

  /// The recording under way or stopped, over the tabs.
  static const recording = '/recording';

  /// Settings, over the tabs.
  static const settings = '/settings';
}
