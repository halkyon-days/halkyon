import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's own texts, halkyone_app's and halkyone_ui's, and Material's,
/// Cupertino's and the widgets library's, in every language the app speaks:
/// material_ui's, not flutter_localizations', which serve only the SDK's
/// Material.
const myrmexLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  HalkyonAppLocalizations.delegate,
  HalkyonEditorLocalizations.delegate,
  HalkyonUiLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The languages a person can choose for the app in Settings
/// (`DeviceLookCard`), in the order the picker lists them, each named in
/// its own language: every one the app speaks (`app_en_GB.arb`,
/// `app_en_US.arb`, `app_de.arb`).
const myrmexLanguages = <AppLanguage>[
  (tag: 'en-GB', name: 'English (UK)'),
  (tag: 'en-US', name: 'English (US)'),
  (tag: 'de', name: 'Deutsch'),
];
