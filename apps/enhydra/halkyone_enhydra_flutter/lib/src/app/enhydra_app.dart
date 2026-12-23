import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_frame.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_languages.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_router.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/bloc/journal_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Enhydra: halkyone_app's [InstanceGate] (the first start, the account
/// on each instance) with Enhydra's [enhydraFrame], and on the instance in use
/// [EnhydraSessions].
class const EnhydraApp({
  /// The instances the device keeps an account on, one in use.
  required final InstanceChoice choice,

  /// Checks an address before the app moves there: only an instance of
  /// Enhydra's.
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

  /// Enhydra's dependencies on an instance.
  required final Future<EnhydraDependencies> Function(Instance instance) open,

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
      frame: enhydraFrame,
      choice: choice,
      checker: checker,
      appBuild: appBuild,
      shelf: shelf,
      countryNames: countryNames,
      open: open,
      readLook: () async => look.state.settings,
      app: const EnhydraSessions(),
    ),
  );
}

/// Enhydra on the instance in use, below halkyone_app's [InstanceGate]:
/// halkyone_app's [SessionGate], which shows each signed-in person their
/// own [EnhydraPersonApp].
class const EnhydraSessions({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SessionGate(
      look: (context) => context.watch<LookCubit>().state.settings,
      app: (person) => EnhydraPersonApp(person: person),
    );
  }
}

/// A signed-in person's app, built anew for every person ([SessionGate]):
/// their [PersonScope] around its router's navigator, so every screen and
/// sheet is inside it, and the tabs ([buildEnhydraRouter]). Every screen washes
/// down from the top in fern (ADR 0038, D3, the developer's of 2 Nov), as
/// Learn's in cobalt and Taygete's in carrot.
class const EnhydraPersonApp({
  /// Whose app it is.
  required final SignedIn person,
  super.key,
}) extends StatefulWidget {
  @override
  State<EnhydraPersonApp> createState() => _EnhydraPersonAppState();
}

class _EnhydraPersonAppState() extends State<EnhydraPersonApp> {
  final _router = buildEnhydraRouter();

  @override
  void dispose() {
    _router.dispose();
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
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: look.themeMode,
        locale: look.locale,
        localizationsDelegates: enhydraLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveAppLocale,
        // How many accounts wait, for whoever operates the instance (Settings'
        // operator card and the badge on Profile and the cogs), and where sync
        // stands.
        builder: (context, child) => PersonScope(
          person: widget.person,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (context) =>
                    OperatingCubit(AppScope.of(context).instanceOperators),
              ),
              // The person's settings and sittings, for every tab and screen.
              BlocProvider(
                create: (context) {
                  final person = PersonScope.of<EnhydraPerson>(context);
                  return PracticeCubit(person.settings, person.sittings)
                    ..open();
                },
              ),
              // The person's dreams, for the Journal, Today and Profile (D14).
              BlocProvider(
                create: (context) => JournalCubit(
                  PersonScope.of<EnhydraPerson>(context).dreams,
                )..open(),
              ),
              // The instance's library and the lessons done, for Explore, Today,
              // Profile and Settings (D16).
              BlocProvider(
                create: (context) {
                  final person = PersonScope.of<EnhydraPerson>(context);
                  return LibraryCubit(person.library, person.lessons)..open();
                },
              ),
              // Where sync stands: Settings' card and the dot on the cog.
              BlocProvider(
                create: (context) =>
                    SyncStatusBloc(PersonScope.of<EnhydraPerson>(context).sync),
              ),
            ],
            child: ScreenColor(
              color: PaletteColor.fern.background,
              child: child!,
            ),
          ),
        ),
      ),
    );
  }
}
