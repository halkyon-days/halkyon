import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How this device shows the app: its appearance and language, side by side
/// where there is room, as every Halkyon app's Settings show them
/// (halkyone_app's [LookSettingsCard]). Both stay on the device, among its
/// own settings ([DeviceSettingsBloc]), where Learn kept them before the
/// other apps had them. From medium windows on, where the rail is, it also
/// says whether the closed rail lists the favourites (the developer's, 19
/// Dec 2026).
class const DeviceSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<DeviceSettingsBloc>();
    final l10n = AppLocalizations.of(context);
    return LookSettingsCard(
      look: settings.state.appLook,
      languages: appLanguages,
      onAppearanceChosen: (appearance) =>
          settings.add(DeviceSettingsEventAppearanceChosen(appearance)),
      onLanguageChosen: (language) =>
          settings.add(DeviceSettingsEventLanguageChosen(language)),
      onReadingTypefaceChosen: (typeface) =>
          settings.add(DeviceSettingsEventReadingTypefaceChosen(typeface)),
      onWiderSpacingChosen: (on) =>
          settings.add(DeviceSettingsEventWiderSpacingChosen(on: on)),
      more: [
        if (context.windowSize.isAtLeastMedium) ...[
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsFavouritesOnRail),
            subtitle: Text(l10n.settingsFavouritesOnRailDetail),
            value: settings.state.favouritesOnRail,
            onChanged: (shown) => settings.add(
              DeviceSettingsEventFavouritesOnRailChosen(shown),
            ),
          ),
        ],
      ],
    );
  }
}
