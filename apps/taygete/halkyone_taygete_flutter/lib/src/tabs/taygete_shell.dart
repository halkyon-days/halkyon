import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_frame.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/widget/health_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/widget/movement_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_bar.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_import.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/tabs/record_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around Taygete's tabs (ADR 0030, D60): halkyone_ui's
/// [NavigationFrame], as every Halkyon app's, with Home, Maps, Record (where
/// the device records), Groups and Profile. Every tab keeps its own stack of
/// screens; the editors and the recording cover them. A recording found cut
/// off as the app opens is offered to be saved or discarded, whichever tab
/// shows, and one under way stands above the bar on every tab
/// ([RecordingBar]); GPX files Android hands Taygete are brought in as routes (D45), and
/// Health Connect's links to Taygete's rationale are followed (D31). After an
/// update, what's new shows once (halkyone_app's [WhatsNewOnUpdate], D61).
class const TaygeteShell({
  /// The tabs' navigators, from `StatefulShellRoute`.
  required final StatefulNavigationShell shell,

  /// Where the router is: a tab chosen again while it shows its first
  /// screen scrolls that screen to the top (the developer's, 17 Nov 2026).
  required final Uri location,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final records = PersonScope.of<TaygetePerson>(context).recording != null;
    // The router's branches the frame shows, in its order: Record's only
    // where the device records.
    final branches = [0, 1, if (records) 2, 3, 4];
    final selected = branches.indexOf(shell.currentIndex);
    // The recording under way on every tab, while there is one (D60).
    final recording =
        records &&
        context.select<RecordingBloc, bool>(
          (bloc) => showsRecordingBar(bloc.state),
        );
    final frame = NavigationFrame(
      // Sync held back on mobile data asks above every tab (ADR 0042).
      banner: mobileDataBannerOf(context),
      // Open into the sidebar or not, as the device keeps it (decided
      // 10 Nov 2026).
      sidebarOpen: context.select<LookCubit, bool>(
        (look) => look.state.sidebarOpen,
      ),
      onSidebarChanged: (open) =>
          context.read<LookCubit>().chooseSidebar(open: open),
      status: recording ? const RecordingBar() : null,
      appName: l10n.appTitle,
      icon: taygeteIcon,
      // The bar's wave and chosen tab: Taygete's carrot, its screens' wash.
      accent: PaletteColor.carrot.background,
      selectedIndex: selected < 0 ? 0 : selected,
      onSelected: (index) => shell.goBranch(
        branches[index],
        initialLocation: branches[index] == shell.currentIndex,
      ),
      // On its first screen, the frame scrolls it to the top itself.
      showsFirstScreen: (index) =>
          branches[index] == shell.currentIndex &&
          location.path ==
              shell.route.branches[branches[index]].defaultRoute?.path,
      // The stack holds every branch, Record's too.
      stackIndexOf: (index) => branches[index],
      destinations: [
        (
          label: l10n.shellTabHome,
          icon: const Icon(LucideIcons.house),
          selectedIcon: null,
        ),
        (
          label: l10n.shellTabMaps,
          icon: const Icon(LucideIcons.map),
          selectedIcon: null,
        ),
        if (records)
          (
            label: l10n.shellTabRecord,
            icon: const Icon(LucideIcons.circleDot),
            selectedIcon: null,
          ),
        (
          label: l10n.shellTabGroups,
          icon: const Icon(LucideIcons.users),
          selectedIcon: null,
        ),
        (
          label: l10n.shellTabProfile,
          icon: const WaitingAccountsBadge(child: Icon(LucideIcons.user)),
          selectedIcon: null,
        ),
      ],
      child: shell,
    );
    final listening = HealthConnectListener(
      child: RouteFilesListener(child: WhatsNewOnUpdate(child: frame)),
    );
    if (!records) {
      return listening;
    }
    return MultiBlocListener(
      listeners: [
        BlocListener<RecordingBloc, RecordingState>(
          listenWhen: (before, now) =>
              before.phase != now.phase && now.phase == RecordingPhase.cutOff,
          listener: (context, state) => _offerCutOff(context, state.recording!),
        ),
        // Started: the recording's screen, from here rather than from the
        // card that asked, which may be gone by then; one found running as
        // the app opens (from loading) leaves the tabs as they were.
        BlocListener<RecordingBloc, RecordingState>(
          listenWhen: (before, now) =>
              now.phase == RecordingPhase.recording &&
              (before.phase == RecordingPhase.idle ||
                  before.phase == RecordingPhase.cutOff),
          listener: (context, _) => unawaited(openRecordingScreen(context)),
        ),
      ],
      child: _RecordingOpenings(child: _MovementOpenings(child: listening)),
    );
  }
}

/// The recording's notification tapped: its screen, while there is a
/// recording (D21).
class const _RecordingOpenings({required final Widget child})
    extends StatefulWidget {
  @override
  State<_RecordingOpenings> createState() => _RecordingOpeningsState();
}

class _RecordingOpeningsState() extends State<_RecordingOpenings> {
  StreamSubscription<void>? _openings;

  @override
  void initState() {
    super.initState();
    _openings = PersonScope.of<TaygetePerson>(context).recording?.platform
        .openings()
        .listen((_) {
          if (!mounted) {
            return;
          }
          if (context.read<RecordingBloc>().state.phase
              case RecordingPhase.recording || RecordingPhase.stopped) {
            unawaited(openRecordingScreen(context));
          }
        });
  }

  @override
  void dispose() {
    unawaited(_openings?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Reminders to move and suggested workouts (ADR 0037): the job configured
/// as the person's app opens, in their language (D3, D4), and a suggestion
/// tapped opening the Record sheet for its activity while nothing records.
class const _MovementOpenings({required final Widget child})
    extends StatefulWidget {
  @override
  State<_MovementOpenings> createState() => _MovementOpeningsState();
}

class _MovementOpeningsState() extends State<_MovementOpenings> {
  StreamSubscription<Activity>? _openings;
  Locale? _configuredIn;

  @override
  void initState() {
    super.initState();
    final movement = PersonScope.of<TaygetePerson>(context).movement;
    _openings = movement?.platform.openings().listen((activity) {
      if (mounted &&
          context.read<RecordingBloc>().state.phase == RecordingPhase.idle) {
        unawaited(recordActivity(context, activity));
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    final movement = PersonScope.of<TaygetePerson>(context).movement;
    if (movement != null && locale != _configuredIn) {
      _configuredIn = locale;
      final l10n = AppLocalizations.of(context);
      unawaited(movement.apply(movementTexts(l10n, movement.read())));
    }
  }

  @override
  void dispose() {
    unawaited(_openings?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Offers [recording], found cut off, to be saved up to its last sample or
/// discarded, which asks first (D18).
Future<void> _offerCutOff(BuildContext context, Recording recording) async {
  final l10n = AppLocalizations.of(context);
  final bloc = context.read<RecordingBloc>();
  final time = DateFormat.Hm(Localizations.localeOf(context).toString());
  final save = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(l10n.recordingCutOffTitle),
      content: Text(
        l10n.recordingCutOffMessage(
          time.format(recording.startedAt.toLocal()),
          time.format(recording.lastSampleAt.toLocal()),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.recordingDiscard),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.recordingSave),
        ),
      ],
    ),
  );
  if (!context.mounted) {
    return;
  }
  if (save ?? false) {
    bloc.add(const RecordingEventSaveRequested());
  } else if (await confirmDestructiveAction(
    context,
    title: l10n.recordingDiscardTitle,
    message: l10n.recordingDiscardMessage,
    confirmLabel: l10n.recordingDiscard,
  )) {
    bloc.add(const RecordingEventDiscardRequested());
  } else if (context.mounted) {
    // Kept: offered again.
    await _offerCutOff(context, recording);
  }
}
