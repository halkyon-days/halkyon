import 'dart:io';

import 'package:flutter/services.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The texts an app installs for the editor.
const editorTestDelegates = <LocalizationsDelegate<Object?>>[
  HalkyonEditorLocalizations.delegate,
  HalkyonUiLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The key held for the editor's shortcuts: Cmd on a Mac, Ctrl elsewhere.
/// The editor (appflowy_editor) binds them by the machine it runs on, not by
/// the platform a test plays, so the tests press Cmd on a Mac and check the
/// shortcuts people there get.
LogicalKeyboardKey get shortcutModifier => Platform.isMacOS
    ? LogicalKeyboardKey.metaLeft
    : LogicalKeyboardKey.controlLeft;
