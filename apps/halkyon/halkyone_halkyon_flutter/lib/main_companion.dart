import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/companion/companion_start.dart';
import 'package:halkyone_halkyon_flutter/src/core/bloc/app_bloc_observer.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The reading companion, Halkyon in the browser's sidebar (Halkyon's ADR
/// 0047, D13): built for the web alone, as the extension's page
/// (`flutter build web -t lib/main_companion.dart`).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // every error nothing caught kept for About's Copy diagnostics
  captureErrors();
  Bloc.observer = const AppBlocObserver();
  registerFontLicenses();
  registerEditorLicenses();
  registerCjkFontLicenses();
  registerHalkyonAppLicenses();
  // The instance the build names (`--dart-define=SERVER_URL=…`, or
  // `assets/config.json`), offered first and reached as installed (D12).
  final builtIn = Instance.parse(await builtInServerUrl())!;
  runApp(await startCompanion(builtIn: builtIn));
}
