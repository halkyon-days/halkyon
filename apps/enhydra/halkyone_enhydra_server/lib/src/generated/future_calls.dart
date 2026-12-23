/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: depend_on_referenced_packages

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;

import 'package:clock/clock.dart' as _io0w16m8;
import 'package:serverpod/serverpod.dart' as _is;

import '../library/library_reload_future_call.dart' as _ih20wh43;
import '../pruning_future_call.dart' as _ibrplims;

/// Invokes a future call.
typedef _InvokeFutureCall = Future<void> Function(
  String name,
  _is.SerializableModel? object, {
  _is.FutureCallRetryPolicy? retryPolicy,
});

extension ServerpodFutureCallsGetter on _is.Serverpod {
  /// Generated future calls.
  FutureCalls get futureCalls => FutureCalls();
}

class FutureCalls extends _is.FutureCallDispatch<_FutureCallRef> {
  FutureCalls._();

  factory FutureCalls() {
    return _instance;
  }

  static final FutureCalls _instance = FutureCalls._();

  _is.FutureCallManager? _futureCallManager;

  String? _serverId;

  String get _effectiveServerId {
    if (_serverId == null) {
      throw StateError('FutureCalls is not initialized.');
    }
    return _serverId!;
  }

  _is.FutureCallManager get _effectiveFutureCallManager {
    if (_futureCallManager == null) {
      throw StateError('FutureCalls is not initialized.');
    }
    return _futureCallManager!;
  }

  @override
  void initialize(
    _is.FutureCallManager futureCallManager,
    String serverId,
  ) {
    var registeredFutureCalls = <String, _is.InvokableFutureCall>{
      'LibraryReloadReloadLibraryFutureCall':
          LibraryReloadReloadLibraryFutureCall(),
      'PruningPruneAccountsFutureCall': PruningPruneAccountsFutureCall(),
      'PruningForgetSignUpAttemptsFutureCall':
          PruningForgetSignUpAttemptsFutureCall(),
      'PruningTellMembersOfDeletionsFutureCall':
          PruningTellMembersOfDeletionsFutureCall(),
      'PruningForgetDeletedAccountsFutureCall':
          PruningForgetDeletedAccountsFutureCall(),
    };
    _futureCallManager = futureCallManager;
    _serverId = serverId;
    for (final entry in registeredFutureCalls.entries) {
      _futureCallManager?.registerFutureCall(entry.value, entry.key);
    }
  }

  @override
  _FutureCallRef callAtTime(
    DateTime time, {
    String? identifier,
  }) {
    return _FutureCallRef(
      (name, object, {retryPolicy}) {
        return _effectiveFutureCallManager.scheduleFutureCall(
          name,
          object,
          time,
          _effectiveServerId,
          identifier,
          retryPolicy: retryPolicy,
        );
      },
    );
  }

  @override
  _FutureCallRef callWithDelay(
    Duration delay, {
    String? identifier,
  }) {
    return _FutureCallRef(
      (name, object, {retryPolicy}) {
        return _effectiveFutureCallManager.scheduleFutureCall(
          name,
          object,
          DateTime.now().toUtc().add(delay),
          _effectiveServerId,
          identifier,
          retryPolicy: retryPolicy,
        );
      },
    );
  }

  @override
  _is.RecurringFutureCallDispatch<_FutureCallRef> callRecurring({
    String? identifier,
  }) {
    return _RecurringFutureCallDispatchImpl(
      _effectiveFutureCallManager,
      _effectiveServerId,
      identifier,
    );
  }

  @override
  Future<void> cancel(String identifier) async {
    await _effectiveFutureCallManager.cancelFutureCall(identifier);
  }
}

class _RecurringFutureCallDispatchImpl
    extends _is.RecurringFutureCallDispatch<_FutureCallRef> {
  _RecurringFutureCallDispatchImpl(
    this._futureCallManager,
    this._serverId,
    this._identifier,
  );

  final _is.FutureCallManager _futureCallManager;

  final String _serverId;

  final String? _identifier;

  @override
  _FutureCallRef cron(String cronExpression) {
    return _FutureCallRef(
      (name, object, {retryPolicy}) {
        return _futureCallManager.scheduleFutureCall(
          name,
          object,
          _is.Cron.parse(cronExpression).nextTime(),
          _serverId,
          _identifier,
          scheduling: _is.CronFutureCallScheduling(cron: cronExpression),
          retryPolicy: retryPolicy,
        );
      },
    );
  }

  @override
  _FutureCallRef every(
    Duration interval, {
    DateTime? start,
  }) {
    final now = _io0w16m8.clock.now().toUtc();
    return _FutureCallRef(
      (name, object, {retryPolicy}) {
        return _futureCallManager.scheduleFutureCall(
          name,
          object,
          start ?? now.add(interval),
          _serverId,
          _identifier,
          scheduling: _is.IntervalFutureCallScheduling(
            interval: interval,
            start: start,
          ),
          retryPolicy: retryPolicy,
        );
      },
    );
  }
}

class _FutureCallRefBase {
  _FutureCallRefBase(this._invokeFutureCall);

  final _InvokeFutureCall _invokeFutureCall;

  late final libraryReload = _LibraryReloadFutureCallDispatcher(
    _invokeFutureCall,
  );

  late final pruning = _PruningFutureCallDispatcher(_invokeFutureCall);
}

class _FutureCallRef extends _FutureCallRefBase {
  _FutureCallRef(_InvokeFutureCall invokeFutureCall) : super(invokeFutureCall);

  /// Retries the future call according to [retryPolicy] when it fails.
  _FutureCallRefBase withRetryPolicy(_is.FutureCallRetryPolicy retryPolicy) {
    final policy = retryPolicy;
    return _FutureCallRefBase(
      (name, object, {retryPolicy}) => _invokeFutureCall(
        name,
        object,
        retryPolicy: policy,
      ),
    );
  }
}

class _LibraryReloadFutureCallDispatcher {
  _LibraryReloadFutureCallDispatcher(this._invokeFutureCall);

  final _InvokeFutureCall _invokeFutureCall;

  Future<void> reloadLibrary() {
    return _invokeFutureCall(
      'LibraryReloadReloadLibraryFutureCall',
      null,
    );
  }
}

class _PruningFutureCallDispatcher {
  _PruningFutureCallDispatcher(this._invokeFutureCall);

  final _InvokeFutureCall _invokeFutureCall;

  Future<void> pruneAccounts() {
    return _invokeFutureCall(
      'PruningPruneAccountsFutureCall',
      null,
    );
  }

  Future<void> forgetSignUpAttempts() {
    return _invokeFutureCall(
      'PruningForgetSignUpAttemptsFutureCall',
      null,
    );
  }

  Future<void> tellMembersOfDeletions() {
    return _invokeFutureCall(
      'PruningTellMembersOfDeletionsFutureCall',
      null,
    );
  }

  Future<void> forgetDeletedAccounts() {
    return _invokeFutureCall(
      'PruningForgetDeletedAccountsFutureCall',
      null,
    );
  }
}

/// Reads the library's folder again.
class LibraryReloadReloadLibraryFutureCall extends _is.FutureCall
    implements _is.InvokableFutureCall {
  @override
  _ida.Future<void> invoke(
    _is.Session session,
    _is.SerializableModel? object,
  ) async {
    await _ih20wh43.LibraryReloadFutureCall().reloadLibrary(session);
  }

  @override
  _ida.FutureOr<bool> shouldRetry(
    _is.Session session,
    _is.FutureCallRetryContext context,
  ) => _ih20wh43.LibraryReloadFutureCall().shouldRetry(
    session,
    context,
  );
}

/// Prunes one batch of anonymous accounts and logs how many people went,
/// forgets the resets that lapsed (ADR 0017) and the assistants' figures
/// past their 3 months (Halkyon's ADR 0021, D41), and deletes the new accounts left
/// unapproved for 14 days, with the waiting passes past their time
/// (Halkyon's ADR 0021, D25).
class PruningPruneAccountsFutureCall extends _is.FutureCall
    implements _is.InvokableFutureCall {
  @override
  _ida.Future<void> invoke(
    _is.Session session,
    _is.SerializableModel? object,
  ) async {
    await _ibrplims.PruningFutureCall().pruneAccounts(session);
  }

  @override
  _ida.FutureOr<bool> shouldRetry(
    _is.Session session,
    _is.FutureCallRetryContext context,
  ) => _ibrplims.PruningFutureCall().shouldRetry(
    session,
    context,
  );
}

/// Forgets the sign-up attempts the rate limit is done with, with their IP
/// addresses, the email sign-in codes past their time, the password
/// sign-ins never finished and authenticators never confirmed (ADR 0017),
/// and the invitations to shared spaces mailed that lapsed (Halkyon's ADR
/// 0044, D37) with the agents' tokens unused for 90 days (D12), and logs
/// how many.
class PruningForgetSignUpAttemptsFutureCall extends _is.FutureCall
    implements _is.InvokableFutureCall {
  @override
  _ida.Future<void> invoke(
    _is.Session session,
    _is.SerializableModel? object,
  ) async {
    await _ibrplims.PruningFutureCall().forgetSignUpAttempts(session);
  }

  @override
  _ida.FutureOr<bool> shouldRetry(
    _is.Session session,
    _is.FutureCallRetryContext context,
  ) => _ibrplims.PruningFutureCall().shouldRetry(
    session,
    context,
  );
}

/// On the register, tells the instance's members again of the accounts
/// gone (ADR 0016) and of the accounts whose sessions ended (ADR 0017: a
/// password changed or reset) that they haven't confirmed yet, and logs how
/// many confirmed.
class PruningTellMembersOfDeletionsFutureCall extends _is.FutureCall
    implements _is.InvokableFutureCall {
  @override
  _ida.Future<void> invoke(
    _is.Session session,
    _is.SerializableModel? object,
  ) async {
    await _ibrplims.PruningFutureCall().tellMembersOfDeletions(session);
  }

  @override
  _ida.FutureOr<bool> shouldRetry(
    _is.Session session,
    _is.FutureCallRetryContext context,
  ) => _ibrplims.PruningFutureCall().shouldRetry(
    session,
    context,
  );
}

/// On a member, deletes the people whose account the register no longer
/// knows, and logs how many.
class PruningForgetDeletedAccountsFutureCall extends _is.FutureCall
    implements _is.InvokableFutureCall {
  @override
  _ida.Future<void> invoke(
    _is.Session session,
    _is.SerializableModel? object,
  ) async {
    await _ibrplims.PruningFutureCall().forgetDeletedAccounts(session);
  }

  @override
  _ida.FutureOr<bool> shouldRetry(
    _is.Session session,
    _is.FutureCallRetryContext context,
  ) => _ibrplims.PruningFutureCall().shouldRetry(
    session,
    context,
  );
}
