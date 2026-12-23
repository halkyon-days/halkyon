import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:material_ui/material_ui.dart';

/// Provides the device's settings ([DeviceSettingsBloc]) to [child], starting
/// at what the device kept.
///
/// It sits above every person's app: the settings belong to the device and
/// apply before anyone is signed in.
class const DeviceSettingsScope({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dependencies = Dependencies.of(context);
    return BlocProvider(
      create: (context) => DeviceSettingsBloc(
        dependencies.deviceSettingsStore,
        dependencies.deviceSettings,
      ),
      child: child,
    );
  }
}

/// What the device's settings mean for a `MaterialApp`: their appearance,
/// language and reading look, as halkyone_app's [Look] means them for every
/// Halkyon app.
extension DeviceSettingsApp on DeviceSettings {
  /// The device's look of the app.
  Look get appLook => Look(
    appearance: appearance,
    language: language,
    sidebarOpen: sidebarOpen,
    readingTypeface: readingTypeface,
    widerSpacing: widerSpacing,
  );

  /// The app's theme mode.
  ThemeMode get themeMode => appLook.themeMode;

  /// The app's locale; null for the device's.
  Locale? get locale => appLook.locale;

  /// What halkyone_app's own screens follow of them while no person's app
  /// shows.
  LookSettings get look => appLook.settings;
}
