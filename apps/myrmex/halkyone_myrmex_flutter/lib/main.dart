import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/src/app/start/start.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // every error nothing caught kept for About's Copy diagnostics
  captureErrors();
  // The fonts' and Lucide's notices (halkyone_ui), highlight.js's
  // (halkyone_editor), the flags' and Unicode
  // CLDR's (halkyone_app).
  registerFontLicenses();
  registerEditorLicenses();
  registerHalkyonAppLicenses();
  // The instance the build names (`--dart-define=SERVER_URL=…`, or
  // `assets/config.json`); in a browser, the one serving the page instead,
  // but while developing (Halkyon's ADR 0046, D10).
  final builtIn = Instance.parse(await builtInServerUrl())!;
  // A push woke the closed app: sync, headless (Halkyon's ADR 0054, D4).
  if (startedByPush(args)) {
    await syncMyrmexAfterPush(builtIn: builtIn);
    return;
  }
  runApp(await startMyrmex(builtIn: builtIn));
}
