import 'package:flutter/services.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_sessions.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/serverpod_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// The app as it starts, on a device or in a browser: what's new after an
/// update, then the instance in use ([choice]) and the app on it, with
/// what [device] shares across instances. The app ran here before where
/// [usedBefore]. Text in Chinese, Japanese and Korean asks [fonts] for its
/// font. Each person gets [app], the whole app unless the reading companion
/// gives its own (Halkyon's ADR 0047, D13), which asks for an instance's
/// [access] as it is chosen (D12).
Widget halkyonRoot({
  required DeviceParts device,
  required InstanceChoice choice,
  required bool usedBefore,
  CjkFonts fonts = const BundledCjkFonts(),
  Widget app = const HalkyonSessions(),
  InstanceAccess access = const OpenInstanceAccess(),

  // Only an instance of Halkyon: one of another Halkyon app's answers too,
  // but holds nothing of this app's. A browser runs no core, so Serverpod's
  // alone unless given.
  InstanceChecker? checker,

  // The app's graph on an instance: Serverpod's unless given, as a browser
  // runs no core; a device's picks it by the instance's server.
  Future<Dependencies> Function(Instance instance, DeviceParts device) open =
      serverpodDependencies,
}) => CjkFontScope(
  fonts: fonts,
  child: WhatsNewScope(
    whatsNew: WhatsNew(
      AssetWhatsNewSource(rootBundle),
      DocumentWhatsNewStore(device.home.shelf.document('whats_new.json')),
      version: device.appVersion.version,
    ),
    usedBefore: usedBefore,
    child: InstanceGate(
      frame: halkyonFrame,
      choice: choice,
      checker: checker ?? ServerpodInstanceChecker(app: 'halkyon'),
      appBuild: int.tryParse(device.appVersion.build),
      shelf: device.home.shelf,
      access: access,
      open: (instance) => open(instance, device),
      readLook: () async => (await device.deviceSettingsStore.read()).look,
      app: app,
    ),
  ),
);
