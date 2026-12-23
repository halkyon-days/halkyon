import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/bloc/pomodoro_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_texts.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps what the system shows of the Pomodoro timer (the notification, the
/// top bar) as the timer is, in the app's language; hands the buttons
/// pressed there to the timer; and lets the timer catch up when the app
/// comes back.
///
/// It sits around the person's app, below the [PomodoroBloc] it presents.
class const PomodoroPresenter({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<PomodoroPresenter> createState() => _PomodoroPresenterState();
}

class _PomodoroPresenterState() extends State<PomodoroPresenter> {
  late final PomodoroPlatform _platform = Dependencies.of(
    context,
  ).pomodoro;
  StreamSubscription<PomodoroAction>? _actions;
  StreamSubscription<void>? _phaseEnds;
  late final AppLifecycleListener _lifecycle;
  Timer? _refresh;
  var _showing = false;
  var _cleared = false;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<PomodoroBloc>();
    _actions = _platform.actions.listen(
      (action) => bloc.add(switch (action) {
        PomodoroAction.pause => const PomodoroEventPauseRequested(),
        PomodoroAction.resume => const PomodoroEventResumeRequested(),
        PomodoroAction.skip => const PomodoroEventSkipRequested(),
        PomodoroAction.stop => const PomodoroEventStopRequested(),
      }),
    );
    _phaseEnds = _platform.phaseEnds.listen(
      (_) => bloc.add(const PomodoroEventCaughtUp()),
    );
    _lifecycle = AppLifecycleListener(
      onResume: () => bloc.add(const PomodoroEventCaughtUp()),
    );
  }

  @override
  void dispose() {
    _refresh?.cancel();
    unawaited(_actions?.cancel());
    unawaited(_phaseEnds?.cancel());
    _lifecycle.dispose();
    // A change of person takes their timer away with their app.
    if (_showing) {
      unawaited(_platform.clear());
    }
    super.dispose();
  }

  void _present(PomodoroState state) {
    _refresh?.cancel();
    final run = state.run;
    if (run == null) {
      // Also once the timer was read and there is none: what a crash left
      // behind (a notification, the device kept quiet) goes.
      if (_showing || !_cleared) {
        _showing = false;
        _cleared = true;
        unawaited(_platform.clear());
      }
      return;
    }
    final l10n = AppLocalizations.of(context);
    _showing = true;
    unawaited(_platform.show(l10n.pomodoroNotice(run, clock.now().toUtc())));
    if (run.isRunning) {
      // Android's Live Update shows the cycle's progress, which moves only
      // when shown anew.
      _refresh = Timer.periodic(
        const Duration(minutes: 1),
        (_) => unawaited(
          _platform.show(l10n.pomodoroNotice(run, clock.now().toUtc())),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<PomodoroBloc, PomodoroState>(
        listenWhen: (previous, next) =>
            previous.run != next.run || previous.loaded != next.loaded,
        listener: (context, state) => _present(state),
        child: widget.child,
      );
}
