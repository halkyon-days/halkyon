import 'package:halkyone_app/src/instance/instance_store.dart';

/// Keeps the instances in memory.
class MemoryInstanceStore([InstanceList? initial]) implements InstanceStore {
  var _instances = initial;

  /// What is kept now.
  InstanceList? get kept => _instances;

  @override
  Future<InstanceList?> read() async => _instances;

  @override
  Future<void> write(InstanceList instances) async => _instances = instances;
}
