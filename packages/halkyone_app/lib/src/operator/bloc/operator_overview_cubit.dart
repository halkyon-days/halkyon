import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/operator/data/instance_operator_repository.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// What the operator's screen shows: a row for each list.
final class const OperatorOverviewState({
  /// Reading it the first time.
  final bool loading = true,

  /// Why it couldn't be read; null while it could.
  final OperatorFailed? unreadable,

  /// How many wait, operate and have an account.
  final OperatorCounts counts = const OperatorCounts(),

  /// The assistants set, without their keys, and how many people have
  /// any.
  final AssistantsSetUp setUp = const AssistantsSetUp(),
}) with Equatable {
  /// Whether it has assistants to show: one set, or someone granted one no
  /// longer set.
  bool get showsAssistants => setUp.assistants.isNotEmpty || setUp.people > 0;

  @override
  List<Object?> get props => [loading, unreadable, counts, setUp];
}

/// The operator's screen (Halkyon's ADR 0021, D62): how many wait,
/// operate and have an account, and the assistants set, each leading to
/// its own screen; read anew after every change made on those.
class OperatorOverviewCubit(
  final InstanceOperatorRepository _operators,
  final AssistantOperatorRepository _assistants,
) extends Cubit<OperatorOverviewState> {
  this : super(const OperatorOverviewState()) {
    _changes = [
      _operators.changes.listen((_) => unawaited(load())),
      _assistants.changes.listen((_) => unawaited(load())),
    ];
  }

  late final List<StreamSubscription<void>> _changes;

  /// Reads the counts and the assistants set.
  Future<void> load() async {
    try {
      // Not a record's `wait`, whose error hides each refusal in its own.
      final counts = _operators.counts();
      final setUp = _assistants.setUp();
      await Future.wait([counts, setUp]);
      if (!isClosed) {
        emit(
          OperatorOverviewState(
            loading: false,
            counts: await counts,
            setUp: await setUp,
          ),
        );
      }
    } on Object catch (error) {
      log('Reading the overview failed: ${error.runtimeType}', name: 'Auth');
      if (!isClosed) {
        emit(
          OperatorOverviewState(
            loading: false,
            unreadable: error is OperatorFailed
                ? error
                : const OperatorFailed(OperatorProblem.failed),
            counts: state.counts,
            setUp: state.setUp,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    for (final changes in _changes) {
      unawaited(changes.cancel());
    }
    return super.close();
  }
}
