import 'package:halkyone_app/src/instance/instance.dart';

/// Whether the app may reach an instance: everywhere it may, but in the
/// reading companion, an extension reaching only the hosts the browser
/// granted it (Halkyon's ADR 0047, D12), which asks for one as it is
/// chosen.
abstract interface class InstanceAccess() {
  /// Asks for [instance]'s access, true once the app may reach it. A
  /// browser asks the person only within the press that chose it, so call
  /// it before anything is awaited there.
  Future<bool> ask(Instance instance);
}

/// On a device and in a web app: every instance is reached unasked.
final class const OpenInstanceAccess() implements InstanceAccess {
  @override
  Future<bool> ask(Instance instance) async => true;
}
