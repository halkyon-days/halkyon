import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/operator/data/instance_operator_repository.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// How many accounts wait for the signed-in person, where they operate the
/// instance (Halkyon's ADR 0021, D34): null where they don't, or
/// while it isn't known. Asked as it opens, after each change made here,
/// whenever asked ([refresh]) and, while they operate it, every [every]:
/// nobody else's app keeps asking, and someone named an operator meanwhile
/// sees it the next time their app opens. For the badge on an app's
/// Settings and its "This instance" card.
class OperatingCubit(
  final InstanceOperatorRepository _operators, {
  final Duration every = const Duration(minutes: 5),
}) extends Cubit<int?> {
  this : super(null) {
    _changes = _operators.changes.listen((_) => unawaited(refresh()));
    _timer = Timer.periodic(every, (_) {
      if (state != null) {
        unawaited(refresh());
      }
    });
    unawaited(refresh());
  }

  late final StreamSubscription<void> _changes;
  late final Timer _timer;

  /// Asks the instance anew; out of reach, what was known stays.
  Future<void> refresh() async {
    try {
      final waiting = await _operators.operating();
      if (!isClosed) {
        emit(waiting);
      }
    } on OperatorFailed catch (failed) {
      if (failed.problem == OperatorProblem.notAllowed && !isClosed) {
        emit(null);
      }
    } on Object catch (error) {
      log('Counting the waiting failed: ${error.runtimeType}', name: 'Auth');
    }
  }

  @override
  Future<void> close() {
    _timer.cancel();
    unawaited(_changes.cancel());
    return super.close();
  }
}
