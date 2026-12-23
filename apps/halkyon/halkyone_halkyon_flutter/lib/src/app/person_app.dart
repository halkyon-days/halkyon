import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/app/app_router.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/code_formatting.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/assistant_pane_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/composer_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_dock_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/settings_own_assistants.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/inbox_count_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_presenter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/halkyon_sharing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_button_block.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The blocks of the person's editors: the core's and the features'.
final _editorBlocks = coreBlocks.plus(studyEditorBlocks);

/// The app of one signed-in [person]: its own router, around the person's data
/// ([PersonScope]).
///
/// `SessionGate` builds it anew for every person, keyed by the person, so a
/// change of person disposes all of it, the router with its stacks of screens,
/// every bloc and stream, and starts again at home. Nothing of one person's
/// app can reach another's.
class const PersonApp({
  /// Whose app this is.
  required final SignedIn person,

  /// Where the app opens; home unless a test, say, starts elsewhere.
  final String initialLocation = RoutePaths.home,
  super.key,
}) extends StatefulWidget {
  @override
  State<PersonApp> createState() => _PersonAppState();
}

class _PersonAppState() extends State<PersonApp> {
  late final GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation,
  );

  /// The field asking an assistant, one across every screen (ADR 0021,
  /// D69), told where the router goes.
  final _composer = ComposerCubit();

  /// Tells the field where the screen on top is, by the location its
  /// button compares (`AssistantButton`): the top route's, a pushed one's
  /// too. The configuration's `uri` stays the screen beneath a push (checked
  /// with go_router v18.0.2), so a session pushed over a studyset never
  /// unfolded its button (16 Nov 2026).
  void _located() {
    if (_router.routerDelegate.currentConfiguration.isNotEmpty) {
      _composer.located(_router.state.matchedLocation);
    }
  }

  @override
  void initState() {
    super.initState();
    _router.routerDelegate.addListener(_located);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_located);
    _router.dispose();
    unawaited(_composer.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The device's look and language, chosen in Settings.
    final settings = context.watch<DeviceSettingsBloc>().state;
    // Cards and notes in the device's reading typeface and spacing (ADR
    // 0060), on every screen and dialog of the app.
    return ReadingLookScope(
      look: settings.appLook.reading,
      // Ctrl+S on the code screen lays code out (Halkyon's ADR 0062, D11).
      child: CodeFormatters(
        byLanguage: halkyonCodeFormatters,
        child: MaterialApp.router(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          theme: halkyonTheme(Brightness.light),
          darkTheme: halkyonTheme(Brightness.dark),
          themeMode: settings.themeMode,
          locale: settings.locale,
          localeListResolutionCallback: resolveAppLocale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: _router,
          // The person's data opens around the router's navigator, so every screen
          // and dialog is inside it; snack bars fit the window around it all, and
          // a field focused when the app is left has its keyboard back on return.
          builder: (context, child) => KeyboardBackOnResume(
            child: FittedSnackBars(
              // Packages that still import package:flutter/material.dart
              // (the rich-text editor, go_router's pages) see this app's theme
              // and localizations only through the bridge, since material_ui is
              // a separate copy of that library. The bridge is deprecated on
              // purpose, as a reminder: remove it once they have moved.
              // ignore: deprecated_member_use
              child: MaterialUiCompatibilityBridge(
                child: PersonScope(
                  person: widget.person,
                  // halkyone_app's sharing screens, with the spaces new to the
                  // person, the invitations waiting and whose spaces are whose
                  // (Halkyon's ADR 0044, D40, ADR 0049; Myrmex's ADR 0052, D14).
                  child: HalkyonSharingScope(
                    child: MultiBlocProvider(
                      providers: [
                        // Where sync stands: the trouble dot, Settings and Home show it.
                        BlocProvider(
                          create: (context) => SyncStatusBloc(
                            PersonDependencies.of(context).sync,
                          ),
                        ),
                        // What is new in the inbox, for the Profile tab's badge.
                        BlocProvider(
                          create: (context) => InboxCountBloc(
                            PersonDependencies.of(context).feedback,
                            PersonDependencies.of(context).discussions,
                          )..add(const InboxCountEventRefreshed()),
                        ),
                        // How many accounts wait, for whoever operates the
                        // instance: Settings' card and the badge on its cogs.
                        BlocProvider(
                          create: (context) => OperatingCubit(
                            Dependencies.of(context).instanceOperators,
                          ),
                        ),
                        // The assistants the person may ask, for every field
                        // asking (ADR 0021): read once, and anew after an
                        // agreement.
                        BlocProvider(
                          create: (context) => AssistantsCubit(
                            Dependencies.of(context).assistants,
                            ownAssistants: SettingsOwnAssistants(
                              PersonDependencies.of(context).settings,
                            ),
                          )..load(),
                        ),
                        // A conversation folded away into the assistant's
                        // button, for every button to open again.
                        BlocProvider(
                          create: (context) => ConversationDockCubit(),
                        ),
                        // The assistant's pane from expanded windows on, and
                        // what the screen in view asks about (16 Nov 2026).
                        BlocProvider(create: (context) => AssistantPaneCubit()),
                        BlocProvider(create: (context) => ScreenTopicsCubit()),
                        // The field asking it, the same on every screen (D69).
                        BlocProvider.value(value: _composer),
                        // The Pomodoro timer goes on across every screen.
                        BlocProvider(
                          create: (context) => PomodoroBloc(
                            PersonDependencies.of(context).settings,
                            PersonDependencies.of(context).pomodoroRuns,
                            stoppedOutside: Dependencies.of(
                              context,
                            ).pomodoro.takeStoppedOutside,
                          )..add(const PomodoroEventStarted()),
                        ),
                      ],
                      child: PomodoroPresenter(
                        // The editors know the features' blocks too.
                        child: EditorBlocksScope(
                          blocks: _editorBlocks,
                          child: child!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
