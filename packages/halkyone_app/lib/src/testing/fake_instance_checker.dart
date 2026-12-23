import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_checker.dart';
import 'package:halkyone_app/src/instance/instance_locations.dart';

/// Says that the instances in [answering] answer, and no others; those in
/// [locations] say where they keep people's data, the others nothing; those
/// in [minimums] the oldest build they work with, as the map holds it when
/// asked, the others none.
class FakeInstanceChecker([
  final Set<Instance> answering = const {},
  final Map<Instance, InstanceLocations> locations = const {},
  final Map<Instance, int> minimums = const {},
]) implements InstanceChecker {
  /// The instances asked, in order.
  final asked = <Instance>[];

  @override
  Future<bool> answers(Instance instance) async {
    asked.add(instance);
    return answering.contains(instance);
  }

  @override
  Future<InstanceLocations?> locationsOf(Instance instance) async =>
      answering.contains(instance)
      ? locations[instance] ?? const InstanceLocations()
      : null;

  @override
  Future<int?> minimumBuildOf(Instance instance) async =>
      answering.contains(instance) ? minimums[instance] : null;
}
