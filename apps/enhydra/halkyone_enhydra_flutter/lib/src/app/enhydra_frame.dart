import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's icon: the sea otter, *Enhydra lutris*, on white (ADR 0031,
/// D14), drawn by `tool/app_icons.py`.
const enhydraIcon = AssetImage('assets/icon/enhydra_icon.png');

/// The otter on the launch screen, on transparency (ADR 0031, D14).
const enhydraOtter = AssetImage('assets/icon/enhydra_otter.png');

/// Enhydra as halkyone_app's own screens know it (the first start, the
/// start screen, the account switcher, signing in): its name, alone in its
/// wordmark as Myrmex's (ADR 0056, D3), its icon, its look and
/// languages, and the sentence only it can say.
const enhydraFrame = AppFrame(
  name: _name,
  product: _product,
  productAlone: true,
  icon: enhydraIcon,
  exampleAddress: 'enhydra.example.org',
  firstStartSubtitle: _firstStartSubtitle,
  theme: appTheme,
  localizationsDelegates: enhydraLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  localeListResolutionCallback: resolveAppLocale,
  launchScreen: EnhydraLaunchScreen(),
);

String _name(BuildContext context) => AppLocalizations.of(context).appTitle;

String _product(BuildContext context) =>
    AppLocalizations.of(context).launchProduct;

String _firstStartSubtitle(BuildContext context) =>
    AppLocalizations.of(context).instanceFirstStartSubtitle;

/// What shows while the app opens: halkyone_ui's [LaunchScreen] with the
/// otter (ADR 0031, D14), "Enhydra" alone
/// (ADR 0056, D3), read out as the app's name.
class const EnhydraLaunchScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LaunchScreen(
      emblem: enhydraOtter,
      product: l10n.launchProduct,
      name: l10n.appTitle,
      alone: true,
    );
  }
}
