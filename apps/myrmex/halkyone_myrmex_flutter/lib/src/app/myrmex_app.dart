import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_frame.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_languages.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_router.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/widget/opens_tapped_tasks.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/widget/reminder_scheduler.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_reveal.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/bloc/forecast_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Myrmex: halkyone_app's [InstanceGate] (the first start, the account
/// on each instance) with Todo's [myrmexFrame], and on the instance in use
/// halkyone_app's [SessionGate], which shows each signed-in person their own
/// [MyrmexPersonApp].
class const MyrmexApp({
  /// The instances the device keeps an account on, one in use.
  required final InstanceChoice choice,

  /// Checks an address before the app moves there: only an instance of
  /// Todo's.
  required final InstanceChecker checker,

  /// This build of the app, held where its instance works with none this
  /// old; null where unknown (`InstanceGate`).
  required final int? appBuild,

  /// The device's own documents, where `InstanceGate` keeps the oldest
  /// build each instance works with.
  required final DocumentShelf shelf,

  /// Names the countries instances keep their data in: Unicode CLDR's,
  /// halkyone_app's, unless a test gives others.
  final CountryNames countryNames = const AssetCountryNames(),

  /// Todo's dependencies on an instance.
  required final Future<MyrmexDependencies> Function(Instance instance) open,

  /// The device's appearance and language, chosen in Settings (ADR 0014's
  /// amendment of 4 Nov 2026): above everything, as they apply before
  /// anyone signs in.
  required final LookCubit look,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: look,
    child: InstanceGate(
      frame: myrmexFrame,
      choice: choice,
      checker: checker,
      appBuild: appBuild,
      shelf: shelf,
      countryNames: countryNames,
      open: open,
      readLook: () async => look.state.settings,
      app: const MyrmexSessions(),
    ),
  );
}

/// Myrmex on the instance in use, below halkyone_app's [InstanceGate]:
/// halkyone_app's [SessionGate], which shows each signed-in person their
/// own [MyrmexPersonApp].
class const MyrmexSessions({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SessionGate(
      look: (context) => context.watch<LookCubit>().state.settings,
      app: (person) => MyrmexPersonApp(person: person),
    );
  }
}

/// A signed-in person's app, built anew for every person ([SessionGate]):
/// their [PersonScope] around its router's navigator, so every screen and
/// sheet is inside it, and the tabs ([buildMyrmexRouter]). Every screen washes
/// down from the top in strawberry (ADR 0033, D3), as Learn's in cobalt and
/// Taygete's in carrot.
class const MyrmexPersonApp({
  /// Whose app it is.
  required final SignedIn person,
  super.key,
}) extends StatefulWidget {
  @override
  State<MyrmexPersonApp> createState() => _MyrmexPersonAppState();
}

class _MyrmexPersonAppState() extends State<MyrmexPersonApp> {
  final _router = buildMyrmexRouter();

  /// The task quick add just added, for the lists to bring into view.
  final _reveal = TaskReveal();

  @override
  void dispose() {
    _router.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The device's look and language, chosen in Settings.
    final look = context.watch<LookCubit>().state;
    // Rich text in the device's reading typeface and spacing (Halkyon's
    // ADR 0060).
    return ReadingLookScope(
      look: look.reading,
      child: MaterialApp.router(
        routerConfig: _router,
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: myrmexTheme(Brightness.light),
        darkTheme: myrmexTheme(Brightness.dark),
        themeMode: look.themeMode,
        locale: look.locale,
        localizationsDelegates: myrmexLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveAppLocale,
        // How many accounts wait, for whoever operates the instance (Settings'
        // operator card and the badge on Browse and its cog), and where sync
        // stands.
        // Packages that still import package:flutter/material.dart (the
        // rich-text editor among them, D38) see this app's theme and
        // localizations only through the bridge, as in Learn: material_ui is a
        // separate copy of that library. Deprecated on purpose, as a reminder:
        // remove it once they have moved.
        // ignore: deprecated_member_use
        builder: (context, child) => MaterialUiCompatibilityBridge(
          child: PersonScope(
            person: widget.person,
            child: MultiBlocProvider(
              providers: [
                BlocProvider(
                  create: (context) =>
                      OperatingCubit(AppScope.of(context).instanceOperators),
                ),
                // The person's projects, tasks and labels, for every tab and
                // sheet.
                BlocProvider(
                  create: (context) =>
                      MyrmexCubit(PersonScope.of<MyrmexPerson>(context))
                        ..open(),
                ),
                // The calendars linked to the projects (D39): fetched as the
                // app opens and every hour while it is open.
                BlocProvider(
                  create: (context) {
                    final person = PersonScope.of<MyrmexPerson>(context);
                    return CalendarCubit(
                      person.calendarFeeds,
                      person.calendarStore,
                    )..start();
                  },
                ),
                // The forecasts of the person's place or their tasks' (D40):
                // asked for as the app opens and every hour while it is open.
                BlocProvider(
                  create: (context) => ForecastCubit(
                    AppScope.of<MyrmexDependencies>(context).weather,
                  )..start(),
                ),
                // Where sync stands: Settings' card and the dot on the cog.
                BlocProvider(
                  create: (context) => SyncStatusBloc(
                    PersonScope.of<MyrmexPerson>(context).sync,
                  ),
                ),
              ],
              child: MultiBlocListener(
                listeners: [
                  BlocListener<MyrmexCubit, MyrmexState>(
                    // A project linked to a calendar, or unlinked, on any
                    // device.
                    listenWhen: (before, now) =>
                        !listEquals(before.projects, now.projects),
                    listener: (context, state) => unawaited(
                      context.read<CalendarCubit>().follow(state.projects),
                    ),
                  ),
                  BlocListener<MyrmexCubit, MyrmexState>(
                    // The places forecasts are for: the person's own, or
                    // their tasks' tied to the weather; asked for as each
                    // comes (D40).
                    listener: (context, state) => unawaited(
                      context.read<ForecastCubit>().follow(
                        forecastPlaces(state),
                      ),
                    ),
                  ),
                ],
                // halkyone_app's sharing screens, in Myrmex's words (ADR
                // 0052, D14), with what follows the person's spaces.
                child: MyrmexSharingScope(
                  child: TaskRevealScope(
                    notifier: _reveal,
                    child: ScreenColor(
                      color: PaletteColor.strawberry.background,
                      // Their tasks' reminders on this device (ADR 0033, D5),
                      // and a notification tapped opening its task.
                      child: ReminderScheduler(
                        child: OpensTappedTasks(router: _router, child: child!),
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
