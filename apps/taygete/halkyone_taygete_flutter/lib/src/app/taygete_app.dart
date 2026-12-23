import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_frame.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_languages.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_router.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/bloc/days_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/recorder_music.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/bloc/plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/announce_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/routes_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/bloc/weights_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workouts_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Taygete: halkyone_app's [InstanceGate] (the first start, the account
/// on each instance) with Taygete's [taygeteFrame], and on the instance in use
/// [TaygeteSessions].
class const TaygeteApp({
  /// The instances the device keeps an account on, one in use.
  required final InstanceChoice choice,

  /// Checks an address before the app moves there: only an instance of
  /// Taygete's.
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

  /// Taygete's dependencies on an instance.
  required final Future<TaygeteDependencies> Function(Instance instance) open,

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
      frame: taygeteFrame,
      choice: choice,
      checker: checker,
      appBuild: appBuild,
      shelf: shelf,
      countryNames: countryNames,
      open: open,
      readLook: () async => look.state.settings,
      app: const TaygeteSessions(),
    ),
  );
}

/// Taygete on the instance in use, below halkyone_app's [InstanceGate]:
/// halkyone_app's [SessionGate], which shows each signed-in person their
/// own [TaygetePersonApp].
class const TaygeteSessions({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SessionGate(
      look: (context) => context.watch<LookCubit>().state.settings,
      app: (person) => TaygetePersonApp(person: person),
    );
  }
}

/// A signed-in person's app, built anew for every person ([SessionGate]):
/// their [PersonScope] around its router's navigator, so every screen and
/// sheet is inside it, and the tabs ([buildTaygeteRouter]). Every screen washes
/// down from the top in carrot, the warm end of Taygete's icon (ADR 0030,
/// D60), as Learn's in cobalt.
class const TaygetePersonApp({
  /// Whose app it is.
  required final SignedIn person,
  super.key,
}) extends StatefulWidget {
  @override
  State<TaygetePersonApp> createState() => _TaygetePersonAppState();
}

class _TaygetePersonAppState() extends State<TaygetePersonApp> {
  final _router = buildTaygeteRouter();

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
        localizationsDelegates: taygeteLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveAppLocale,
        // How many accounts wait, for whoever operates the instance: the
        // account sheet's tiles and the badge on its button. The workouts above
        // the navigator, so home and a workout's page share their deletions.
        builder: (context, child) => PersonScope(
          person: widget.person,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (context) =>
                    OperatingCubit(AppScope.of(context).instanceOperators),
              ),
              // Where sync stands: Settings' card and the dot on the cog, as
              // Learn's and Todo's.
              BlocProvider(
                create: (context) =>
                    SyncStatusBloc(PersonScope.of<TaygetePerson>(context).sync),
              ),
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return WorkoutsCubit(taygete.workouts, taygete.deletions)
                    ..open();
                },
              ),
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return DaysCubit(taygete.days, taygete.loop)..open();
                },
              ),
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return PlansCubit(taygete.plans, taygete.planDeletions)
                    ..open();
                },
              ),
              // The places and the strength plans, which the plans' lists, a
              // session and Equipment share (ADR 0034, ADR 0035).
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return PlacesCubit(taygete.places, taygete.chosenPlace)
                    ..open();
                },
              ),
              // Their weights, which Progress and Your body share (D64).
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return WeightsCubit(taygete.weights, taygete.profile)..open();
                },
              ),
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return StrengthPlansCubit(
                    taygete.strengthPlans,
                    taygete.strengthPlanDeletions,
                  )..open();
                },
              ),
              BlocProvider(
                create: (context) {
                  final taygete = PersonScope.of<TaygetePerson>(context);
                  return RoutesCubit(taygete.routes, taygete.routeDeletions)
                    ..open();
                },
              ),
            ],
            child: _Recording(
              child: ScreenColor(
                color: PaletteColor.carrot.background,
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The person's recording (ADR 0030, D21) above [child], where the device
/// records: a recording still running, cut off or stopped is looked for as
/// it opens.
class const _Recording({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final taygete = PersonScope.of<TaygetePerson>(context);
    final recording = taygete.recording;
    if (recording == null) {
      return child;
    }
    return BlocProvider(
      create: (context) => RecordingBloc(
        recording.platform,
        taygete.workouts,
        recording.file,
        recording.devices,
        notice: (live) => noticeOf(
          AppLocalizations.of(context),
          Localizations.localeOf(context).toString(),
          live,
        ),
        loop: () => taygete.loop?.status.loop?.id,
        // Spoken in the app's language, zones from the person's profile.
        planOf: (plan, {cadence}) async {
          final l10n = AppLocalizations.of(context);
          final locale = Localizations.localeOf(context).toLanguageTag();
          final profile = await taygete.profile.read();
          return recorderPlanOf(
            l10n,
            locale,
            plan,
            maxHeartRate: planMaxHeartRate(profile, clock.now()),
            cadence: cadence,
          );
        },
        // The kept tracks with a tempo, the cadence learnt from the
        // person's runs (D47, D48).
        musicOf: (choice, activity) async {
          final kept = taygete.keptMusic;
          if (choice == MusicChoice.off || !playsMusic(activity)) {
            return null;
          }
          final cadence = activity == Activity.running
              ? await cadenceModelFrom(taygete.workouts)
              : null;
          final music = recorderMusicOf(
            choice,
            activity,
            kept: kept?.kept.value ?? const KeptMusic(),
            pathOf: (id) => kept?.fileOf(id)?.path,
            cadence: cadence,
          );
          return music == null ? null : (music: music, cadence: cadence);
        },
        announcementsOf: (activity) => recorderAnnouncementsOf(
          AppLocalizations.of(context),
          Localizations.localeOf(context).toLanguageTag(),
          activity,
        ),
        routeOf: (route, activity) => recorderRouteOf(
          AppLocalizations.of(context),
          Localizations.localeOf(context).toLanguageTag(),
          route,
          activity,
        ),
      )..add(const RecordingEventOpened()),
      child: child,
    );
  }
}
