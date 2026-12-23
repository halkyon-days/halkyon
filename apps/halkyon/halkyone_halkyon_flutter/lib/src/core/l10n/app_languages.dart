import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app's own texts, halkyone_app's, halkyone_editor's and halkyone_ui's,
/// and those of Material, Cupertino and the widgets library, in every
/// language the app speaks.
///
/// Not gen-l10n's `AppLocalizations.localizationsDelegates`: those bring
/// flutter_localizations' Material texts, which serve only
/// `package:flutter/material.dart`, so material_ui's widgets would find no
/// Material texts but English. Packages still on the SDK's Material get
/// flutter_localizations' through `MaterialUiCompatibilityBridge`.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  HalkyonAppLocalizations.delegate,
  HalkyonEditorLocalizations.delegate,
  HalkyonUiLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The languages a person can choose for the app, in the order the picker
/// lists them, each named in its own language (its autonym), as language
/// pickers name them: someone looking for their language may not read the
/// one the app speaks now. `tag` is the language's BCP 47 tag, as the
/// device's settings keep it; halkyone_app's `localeOfTag` makes it a
/// locale.
const appLanguages = <AppLanguage>[
  (tag: 'en-GB', name: 'English (UK)'),
  (tag: 'en-US', name: 'English (US)'),
  (tag: 'de', name: 'Deutsch'),
];
