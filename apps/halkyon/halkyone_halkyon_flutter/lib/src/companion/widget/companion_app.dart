import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_home.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The reading companion of one signed-in [person] (Halkyon's ADR 0047,
/// D13): their data opened as in the app ([PersonScope]), the studyset
/// they read for ([CompanionHome]) and Settings' Sync card and account.
/// Built anew for every person, as `PersonApp` is.
class const CompanionApp({required final SignedIn person, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<DeviceSettingsBloc>().state;
    // Cards and notes in the device's reading typeface and spacing (ADR
    // 0060), on every screen and dialog of the app.
    return ReadingLookScope(
      look: settings.appLook.reading,
      child: MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: halkyonTheme(Brightness.light),
        darkTheme: halkyonTheme(Brightness.dark),
        themeMode: settings.themeMode,
        locale: settings.locale,
        localeListResolutionCallback: resolveAppLocale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const CompanionHome(),
        builder: (context, child) => FittedSnackBars(
          // As in `PersonApp`: packages on the SDK's Material see the theme
          // only through the bridge.
          // ignore: deprecated_member_use
          child: MaterialUiCompatibilityBridge(
            child: PersonScope(
              person: person,
              child: BlocProvider(
                // Where sync stands, for the Sync card.
                create: (context) =>
                    SyncStatusBloc(PersonDependencies.of(context).sync),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
