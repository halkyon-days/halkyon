import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_access.dart';

/// Grants every instance but those in [refusing], keeping those asked for.
class FakeInstanceAccess() implements InstanceAccess {
  /// The instances asked for, in order, recorded as [ask] is called.
  final asked = <Instance>[];

  /// The instances refused.
  final refusing = <Instance>{};

  @override
  Future<bool> ask(Instance instance) {
    asked.add(instance);
    return Future.value(!refusing.contains(instance));
  }
}
