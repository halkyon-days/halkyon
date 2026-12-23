import 'package:halkyone_app/browser.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/app/start/browser_start.dart';
import 'package:halkyone_halkyon_flutter/src/app/start/halkyon_root.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/extension_sent_passages.dart';
import 'package:halkyone_halkyon_flutter/src/companion/extension_instance_access.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_sessions.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// The reading companion in the browser's sidebar (Halkyon's ADR 0047): the
/// web app's parts, but any instance kept, [builtIn] offered first and any
/// other granted as it is chosen (D12), each in a home of its own in the
/// extension's storage, and each person's slim app (D13).
Future<Widget> startCompanion({required Instance builtIn}) async {
  final home = await openBrowserAppHome(
    appName: 'halkyon',
    instance: builtIn,
    otherInstances: true,
  );
  // Signing in with a password in the sidebar itself, as the web app does
  // (D10; Halkyon's ADR 0055, D9).
  // Its copy of the person's data is its own, in the extension's storage,
  // and whole: upstream's sync pulls no part of it (ADR 0084, D8).
  final device = await browserDeviceParts(home, builtIn: builtIn);
  final instances = InstanceChoice(
    DocumentInstanceStore(home.shelf.document('instances.json')),
    builtIn: builtIn,
    forget: home.forget,
    sharesStorage: home.sharesWith,
  );
  await instances.load(usedBefore: await home.usedBefore());
  return halkyonRoot(
    device: device,
    choice: instances,
    usedBefore: instances.current != null,
    fonts: LazyCjkFonts(loadBundledFont),
    app: const CompanionSessions(sent: ExtensionSentPassages()),
    access: const ExtensionInstanceAccess(),
  );
}
