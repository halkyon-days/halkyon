import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/assistant/model/assistant_grant.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// What the sheet granting assistants, or changing a person's, shows.
final class const AssistantGrantState({
  /// The people to grant to, in the order added; none while changing.
  final List<OperatedAccount> accounts = const [],

  /// The person whose assistants and budget are changed; null while
  /// granting.
  final AssistantGrantee? grantee,

  /// The IDs of the assistants chosen.
  final Set<String> chosen = const {},

  /// Those of [accounts] with an assistant or a budget already, whose
  /// budget a grant replaces.
  final List<AssistantGrantee> replaced = const [],

  /// Saving.
  final bool busy = false,

  /// Why the instance refused the last save; null while it didn't.
  final OperatorFailed? refused,
}) with Equatable {
  /// Whether it can be saved: someone to grant to, and an assistant.
  bool get canSave =>
      !busy && chosen.isNotEmpty && (grantee != null || accounts.isNotEmpty);

  AssistantGrantState copyWith({
    List<OperatedAccount>? accounts,
    Set<String>? chosen,
    List<AssistantGrantee>? replaced,
    bool? busy,
    OperatorFailed? refused,
    bool clearRefused = false,
  }) => AssistantGrantState(
    accounts: accounts ?? this.accounts,
    grantee: grantee,
    chosen: chosen ?? this.chosen,
    replaced: replaced ?? this.replaced,
    busy: busy ?? this.busy,
    refused: clearRefused ? null : refused ?? this.refused,
  );

  @override
  List<Object?> get props => [
    accounts,
    grantee,
    chosen,
    replaced,
    busy,
    refused,
  ];
}

/// Granting assistants to several people at once, all with one budget, or
/// changing one person's (Halkyon's ADR 0021, D58): the people by
/// handle, only accounts there are (D61), the assistants chosen one by one
/// or a provider's at once; those whose budget a grant replaces named
/// before it does.
class AssistantGrantCubit(
  final AssistantOperatorRepository _operators, {

  /// The assistants set, whose order the chosen go in.
  required final AssistantsSetUp setUp,

  /// The people to grant to at first.
  List<OperatedAccount> accounts = const [],

  /// The person to change instead; their assistants still set are chosen
  /// at first.
  AssistantGrantee? grantee,
}) extends Cubit<AssistantGrantState> {
  this
    : super(
        AssistantGrantState(
          accounts: accounts,
          grantee: grantee,
          chosen: {
            for (final grant in grantee?.grants ?? const <AssistantGrant>[])
              if (grant.assistantSet && setUp.named(grant.assistant) != null)
                grant.assistant,
          },
        ),
      ) {
    unawaited(_readReplaced());
  }

  /// Which read answered last, so an older answer arriving late is
  /// dropped.
  var _reads = 0;

  /// Adds [account] to those granted to, once.
  void add(OperatedAccount account) {
    if (state.accounts.any((each) => each.id == account.id)) {
      return;
    }
    emit(state.copyWith(accounts: [...state.accounts, account]));
    unawaited(_readReplaced());
  }

  /// Takes the account [id] names off those granted to.
  void remove(String id) {
    emit(
      state.copyWith(
        accounts: [
          for (final account in state.accounts)
            if (account.id != id) account,
        ],
      ),
    );
    unawaited(_readReplaced());
  }

  /// Chooses the assistant [id] names, or leaves it out.
  void choose(String id, {required bool on}) => chooseAll([id], on: on);

  /// Chooses each of [ids] (a provider's), or leaves them out.
  void chooseAll(Iterable<String> ids, {required bool on}) => emit(
    state.copyWith(
      chosen: on
          ? {...state.chosen, ...ids}
          : state.chosen.difference(ids.toSet()),
    ),
  );

  /// Grants each person each assistant chosen, or gives the person changed
  /// exactly those, with [budget]; whether it was saved, the instance's
  /// refusal the state's otherwise.
  Future<bool> save(AssistantBudget budget) async {
    if (!state.canSave) {
      return false;
    }
    emit(state.copyWith(busy: true, clearRefused: true));
    final assistants = [
      for (final assistant in setUp.assistants)
        if (state.chosen.contains(assistant.id)) assistant.id,
    ];
    try {
      if (state.grantee case final grantee?) {
        await _operators.change(
          account: grantee.account,
          assistants: assistants,
          budget: budget,
        );
      } else {
        await _operators.grant(
          accounts: [for (final account in state.accounts) account.id],
          assistants: assistants,
          budget: budget,
        );
      }
    } on Object catch (error) {
      log('Granting assistants failed: ${error.runtimeType}', name: 'AI');
      if (!isClosed) {
        emit(
          state.copyWith(
            busy: false,
            refused: error is OperatorFailed
                ? error
                : const OperatorFailed(OperatorProblem.failed),
          ),
        );
      }
      return false;
    }
    if (!isClosed) {
      emit(state.copyWith(busy: false));
    }
    return true;
  }

  Future<void> _readReplaced() async {
    final read = ++_reads;
    List<AssistantGrantee> replaced;
    try {
      replaced = [
        for (final grantee in await _operators.granteesOf([
          for (final account in state.accounts) account.id,
        ]))
          if (grantee.grants.isNotEmpty || !grantee.budget.isNone) grantee,
      ];
    } on Object catch (error) {
      log('Reading budgets failed: ${error.runtimeType}', name: 'AI');
      replaced = const [];
    }
    if (!isClosed && read == _reads) {
      emit(state.copyWith(replaced: replaced));
    }
  }
}
