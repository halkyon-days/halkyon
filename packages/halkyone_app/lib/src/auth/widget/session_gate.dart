import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/auth/bloc/session_bloc.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/widget/start_screen.dart';
import 'package:halkyone_app/src/auth/widget/wait_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the app of whoever is signed in, and asks how to start while
/// nobody is ([StartScreen]), or where the wait stands while an account
/// waits for the instance's operator ([WaitScreen]).
///
/// [app] is built anew for every person (keyed by the person), so nothing of
/// one person's app, such as screens, blocs, streams or caches, reaches
/// another's. Until someone is signed in, a plain app shows the launch
/// screen, then the start screen, in the look [look] reads.
///
/// What outlives every person, such as the device's own settings, goes
/// above it.
class const SessionGate({
  /// The app of a signed-in person.
  required final Widget Function(SignedIn person) app,

  /// The device's theme mode and language, for the look while nobody is
  /// signed in; read where it can follow them (`context.watch`).
  required final LookSettings Function(BuildContext context) look,

  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        SessionBloc(AppScope.of(context).auth)
          ..add(const SessionEventStarted()),
    child: BlocBuilder<SessionBloc, SessionState>(
      // A sign-out or deletion under way, or failed, leaves the person's
      // app as it is: the account's tiles show it.
      buildWhen: (previous, current) =>
          !(previous is SessionStateActive &&
              current is SessionStateActive &&
              previous.person == current.person),
      builder: (context, state) => switch (state) {
        SessionStateLoading() => PlainApp(
          look: look(context),
          home: AppFrameScope.of(context).launchScreen,
        ),
        SessionStateSignedOut() => PlainApp(
          look: look(context),
          home: const StartScreen(),
        ),
        // An app of its own, so the start screen's sheets go with it.
        SessionStateWaiting() => PlainApp(
          key: const ValueKey(SessionStateWaiting),
          look: look(context),
          home: const WaitScreen(),
        ),
        SessionStateActive(:final person) => KeyedSubtree(
          key: ValueKey(person.authUserId),
          child: app(person),
        ),
      },
    ),
  );
}
