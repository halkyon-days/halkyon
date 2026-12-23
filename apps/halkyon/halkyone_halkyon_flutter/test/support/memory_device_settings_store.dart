import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';

/// Keeps a device's settings in memory, and every write of them.
class MemoryDeviceSettingsStore([
  DeviceSettings initial = const DeviceSettings(),
]) implements DeviceSettingsStore {
  DeviceSettings _settings = initial;

  /// Every write, oldest first.
  final writes = <DeviceSettings>[];

  @override
  Future<DeviceSettings> read() async => _settings;

  @override
  Future<void> write(DeviceSettings settings) async {
    _settings = settings;
    writes.add(settings);
  }
}
