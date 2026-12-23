import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_locations.dart';

/// Asks instances about themselves before the app moves there: whether one
/// answers at an address, and where it keeps people's data. Tests replace
/// it with a fake.
abstract interface class InstanceChecker() {
  /// Whether [instance] answers as an instance of this app (it names the
  /// app).
  Future<bool> answers(Instance instance);

  /// Where [instance] says it keeps people's data and its backups; null
  /// where it doesn't answer.
  Future<InstanceLocations?> locationsOf(Instance instance);

  /// The oldest build of this app (the number after `+` in its version)
  /// [instance] still works with; null where it doesn't answer or names
  /// none.
  Future<int?> minimumBuildOf(Instance instance);
}
