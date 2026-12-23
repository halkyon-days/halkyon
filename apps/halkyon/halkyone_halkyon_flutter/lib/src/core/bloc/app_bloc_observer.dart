import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Writes [message] under [name]: `dart:developer`'s [log], or what a test
/// collects.
typedef BlocLogWriter = void Function(String message, {required String name});

void _log(String message, {required String name}) => log(message, name: name);

/// The one observer of all blocs: logs every state change and error, so bloc
/// behaviour can be followed without adding logging to each bloc.
///
/// A state's text is what it says of itself: states holding secrets (an
/// authenticator's key, recovery codes, a recovery phrase, an address) say
/// only where they stand (halkyone_app's password states, ADR 0017), which
/// `app_bloc_observer_test.dart` holds them to.
class const AppBlocObserver({final BlocLogWriter write = _log})
    extends BlocObserver {
  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    write(
      '${change.currentState} → ${change.nextState}',
      name: '${bloc.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log(
      'Error',
      name: '${bloc.runtimeType}',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}
