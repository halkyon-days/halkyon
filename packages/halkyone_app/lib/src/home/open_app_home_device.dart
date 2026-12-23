import 'package:halkyone_app/src/home/app_home.dart';
import 'package:halkyone_app/src/home/device_app_home.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_storage.dart';
import 'package:path_provider/path_provider.dart';

/// The device's home, in the app's support folder; [instance] is the one
/// the build names, kept where installs did before there was a choice
/// (`InstanceStorage`). [appName] names nothing on a device.
Future<AppHome> openAppHome({
  required String appName,
  required Instance instance,
}) async {
  final support = (await getApplicationSupportDirectory()).path;
  return DeviceAppHome(
    support,
    storage: InstanceStorage(support, builtIn: instance),
  );
}
