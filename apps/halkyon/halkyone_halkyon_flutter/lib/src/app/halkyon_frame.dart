import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/app_launch_screen.dart';
import 'package:material_ui/material_ui.dart';

/// The app's icon: Halkyon's kingfisher in its own colours on white (ADR
/// 0045, D14; ADR 0031, D12, in place of D5's graduation cap), atop the rail
/// and on halkyone_app's own screens, as Myrmex's and Taygete's show theirs
/// (D6).
const halkyonIcon = AssetImage('assets/icon/halkyon_icon.png');

/// Halkyon's kingfisher in its own colours, alone, on its launch screen
/// (ADR 0031, D11, D12), drawn by `tool/app_icons.py`.
const halkyonKingfisher = AssetImage('assets/icon/halkyon_kingfisher.png');

/// Halkyon as halkyone_app's own screens know it (the first start, the
/// start screen, the account switcher, signing in): its name, alone in its
/// wordmark (Halkyon Days' ADR 0045, D18), its icon, its look and
/// languages, and the sentence only it can say, in its own words.
const halkyonFrame = AppFrame(
  name: _name,
  product: _product,
  productAlone: true,
  icon: halkyonIcon,
  exampleAddress: 'halkyon.example.org',
  firstStartSubtitle: _firstStartSubtitle,
  theme: halkyonTheme,
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  localeListResolutionCallback: resolveAppLocale,
  launchScreen: AppLaunchScreen(),
);

String _name(BuildContext context) => AppLocalizations.of(context).appTitle;

String _product(BuildContext context) =>
    AppLocalizations.of(context).launchProduct;

String _firstStartSubtitle(BuildContext context) =>
    AppLocalizations.of(context).instanceFirstStartSubtitle;
