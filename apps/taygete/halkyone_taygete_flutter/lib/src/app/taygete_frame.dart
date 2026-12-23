import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's icon: Lucide's `dumbbell` on white, fading from cobalt into
/// carrot, the app's backdrop (ADR 0031, D5 and D7).
const taygeteIcon = AssetImage('assets/icon/taygete_icon.png');

/// Halkyon's kingfisher in Taygete's colours, on its launch screen (ADR 0031,
/// D11), drawn by `tool/app_icons.py`.
const taygeteKingfisher = AssetImage('assets/icon/taygete_kingfisher.png');

/// Taygete as halkyone_app's own screens know it (the first start, the
/// start screen, the account switcher, signing in): its name, alone in its
/// wordmark as Myrmex's (ADR 0056, D3), its icon, its look and
/// languages, and the sentence only it can say.
const taygeteFrame = AppFrame(
  name: _name,
  product: _product,
  productAlone: true,
  icon: taygeteIcon,
  exampleAddress: 'taygete.example.org',
  firstStartSubtitle: _firstStartSubtitle,
  theme: appTheme,
  localizationsDelegates: taygeteLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  localeListResolutionCallback: resolveAppLocale,
  launchScreen: TaygeteLaunchScreen(),
);

String _name(BuildContext context) => AppLocalizations.of(context).appTitle;

String _product(BuildContext context) =>
    AppLocalizations.of(context).launchProduct;

String _firstStartSubtitle(BuildContext context) =>
    AppLocalizations.of(context).instanceFirstStartSubtitle;

/// What shows while the app opens: halkyone_ui's [LaunchScreen] with the
/// kingfisher in Taygete's colours (ADR 0031, D11), "Taygete" alone
/// (ADR 0056, D3), read out as the app's name.
class const TaygeteLaunchScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LaunchScreen(
      emblem: taygeteKingfisher,
      product: l10n.launchProduct,
      name: l10n.appTitle,
      alone: true,
    );
  }
}
