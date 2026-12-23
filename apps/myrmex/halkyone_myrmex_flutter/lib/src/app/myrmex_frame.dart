import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's icon: the ant in its own colours on white, as its designer
/// cropped it (ADR 0031, D16).
const myrmexIcon = AssetImage('assets/icon/myrmex_icon.png');

/// The ant with its seeds on the launch screen, on transparency (ADR 0031,
/// D16), drawn by `tool/app_icons.py`.
const myrmexAnt = AssetImage('assets/icon/myrmex_ant.png');

/// Myrmex as halkyone_app's own screens know it (the first start, the
/// start screen, the account switcher, signing in): its name, alone in its
/// wordmark in strawberry (Halkyon Days' ADR 0045, D18), its
/// icon, its look and languages, and the sentence only it can say.
const myrmexFrame = AppFrame(
  name: _name,
  product: _product,
  productAlone: true,
  icon: myrmexIcon,
  exampleAddress: 'myrmex.example.org',
  firstStartSubtitle: _firstStartSubtitle,
  theme: myrmexTheme,
  localizationsDelegates: myrmexLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  localeListResolutionCallback: resolveAppLocale,
  launchScreen: MyrmexLaunchScreen(),
);

/// Myrmex's theme for [brightness]: halkyone_ui's, around strawberry, its
/// own colour, where Halkyon's is cobalt (ADR 0045, D18).
ThemeData myrmexTheme(Brightness brightness) =>
    appTheme(brightness, primary: AppPrimary.strawberry);

String _name(BuildContext context) => AppLocalizations.of(context).appTitle;

String _product(BuildContext context) =>
    AppLocalizations.of(context).launchProduct;

String _firstStartSubtitle(BuildContext context) =>
    AppLocalizations.of(context).instanceFirstStartSubtitle;

/// What shows while the app opens: halkyone_ui's [LaunchScreen] with the
/// ant (ADR 0031, D16), "Myrmex" alone in strawberry (ADR 0045, D18), read
/// out as the app's name.
class const MyrmexLaunchScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LaunchScreen(
      emblem: myrmexAnt,
      product: l10n.launchProduct,
      name: l10n.appTitle,
      alone: true,
    );
  }
}
