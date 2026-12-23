import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/app/start/start.dart';
import 'package:halkyone_halkyon_flutter/src/core/bloc/app_bloc_observer.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/mecab_license.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/cldr_license.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/data/kanjivg_license.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // every error nothing caught kept for About's Copy diagnostics
  captureErrors();
  Bloc.observer = const AppBlocObserver();
  registerFontLicenses();
  registerEditorLicenses();
  registerCjkFontLicenses();
  registerKanjiVgLicense();
  // The flags' notice and Unicode CLDR's for the subdivisions' names.
  registerHalkyonAppLicenses();
  // Unicode CLDR's for the world map's country names, as that copy gives it.
  registerWorldMapCldrLicense();
  registerMecabLicenses();
  // The instance the build names (`--dart-define=SERVER_URL=…`, or
  // `assets/config.json`); in a browser, the one serving the page instead,
  // but while developing (Halkyon's ADR 0046, D16).
  final builtIn = Instance.parse(await builtInServerUrl())!;
  // A push woke the closed app: sync, headless (ADR 0054, D4).
  if (startedByPush(args)) {
    await syncHalkyonAfterPush(builtIn: builtIn);
    return;
  }
  runApp(await startHalkyon(builtIn: builtIn));
}
