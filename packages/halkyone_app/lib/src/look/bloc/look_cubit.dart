import 'dart:developer';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/look/data/look_store.dart';
import 'package:halkyone_app/src/look/model/look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// The device's look of the app, starting at what it kept: a choice applies
/// at once and is kept for the next start. An app opens it before its first
/// frame ([open]) and provides it above `InstanceGate`, so that the start
/// screens and every person's app follow it.
class LookCubit(final LookStore _store, super.initialState)
    extends Cubit<Look> {
  /// The look [store] kept, to go on from.
  static Future<LookCubit> open(LookStore store) async =>
      LookCubit(store, await store.read());

  /// Shows the app in [appearance].
  Future<void> chooseAppearance(Appearance appearance) =>
      _apply(state.withAppearance(appearance));

  /// Speaks [language] (a BCP 47 tag), or the device's where null.
  Future<void> chooseLanguage(String? language) =>
      _apply(state.withLanguage(language));

  /// Opens the rail into the sidebar, or closes it.
  Future<void> chooseSidebar({required bool open}) =>
      _apply(state.withSidebar(open: open));

  /// Folds the sidebar's [section] (its name in the app), or unfolds it.
  Future<void> foldSidebarSection(String section, {required bool folded}) =>
      _apply(state.withSidebarSection(section, folded: folded));

  /// Reads cards and notes in [typeface] (Halkyon's ADR 0060).
  Future<void> chooseReadingTypeface(ReadingTypeface typeface) =>
      _apply(state.withReadingTypeface(typeface));

  /// Reads cards and notes with wider spacing [on] or off.
  Future<void> chooseWiderSpacing({required bool on}) =>
      _apply(state.withWiderSpacing(on: on));

  Future<void> _apply(Look look) async {
    emit(look);
    try {
      await _store.write(look);
    } on FileSystemException catch (error) {
      // It still applies until the app closes.
      log('Keeping the look failed', name: 'Look', error: error);
    }
  }
}
