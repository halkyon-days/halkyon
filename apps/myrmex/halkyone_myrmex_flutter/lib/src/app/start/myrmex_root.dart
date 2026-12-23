import 'package:flutter/services.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/serverpod_myrmex_dependencies.dart';
import 'package:material_ui/material_ui.dart';

/// The app as it starts, on a device or in a browser: what's new after an
/// update, then the instance in use ([choice]) and the app on it, with what
/// [device] shares across instances, in the device's appearance and
/// language, read before the first frame so that it opens in them. The app
/// ran here before where [usedBefore].
Future<Widget> myrmexRoot({
  required MyrmexDevice device,
  required InstanceChoice choice,
  required bool usedBefore,

  // Only an instance of Myrmex: one of another Halkyon app's answers too,
  // but holds nothing of this app's. A browser runs no core, so Serverpod's
  // alone unless given.
  InstanceChecker? checker,

  // The app's graph on an instance: Serverpod's unless given, as a browser
  // runs no core; a device's picks it by the instance's server.
  Future<MyrmexDependencies> Function(Instance instance, MyrmexDevice device)
      open =
      serverpodMyrmexDependencies,
}) async {
  final shelf = device.home.shelf;
  final look = await LookCubit.open(
    DocumentLookStore(shelf.document('look.json')),
  );
  return WhatsNewScope(
    // What's new in each release (Taygete's ADR 0030, D61), from
    // assets/whats_new/, shown once after an update.
    whatsNew: WhatsNew(
      AssetWhatsNewSource(rootBundle),
      DocumentWhatsNewStore(shelf.document('whats_new.json')),
      version: device.appVersion,
    ),
    usedBefore: usedBefore,
    child: MyrmexApp(
      choice: choice,
      checker: checker ?? ServerpodInstanceChecker(app: 'myrmex'),
      appBuild: device.appBuild,
      shelf: shelf,
      open: (instance) => open(instance, device),
      look: look,
    ),
  );
}
