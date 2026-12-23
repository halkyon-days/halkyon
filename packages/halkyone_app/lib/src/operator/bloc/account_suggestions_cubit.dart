import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// The accounts a handle being typed suggests.
final class const AccountSuggestionsState({
  /// What is typed.
  final String typed = '',

  /// The accounts it suggests, by handle.
  final List<OperatedAccount> found = const [],
}) with Equatable {
  /// The account suggested whose handle is the one typed (an `@` and its
  /// case left out); null for none.
  OperatedAccount? get match {
    final handle = typed.trim().replaceFirst(RegExp('^@'), '').toLowerCase();
    for (final account in found) {
      if (account.handle?.toLowerCase() == handle) {
        return account;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [typed, found];
}

/// Handles suggested as they are typed (Halkyon's ADR 0021, D61), as
/// [_suggest] finds them: only accounts there are, so that nothing names
/// one there isn't.
class AccountSuggestionsCubit(
  final Future<List<OperatedAccount>> Function(String start) _suggest,
) extends Cubit<AccountSuggestionsState> {
  this : super(const AccountSuggestionsState());

  /// Which search answered last, so an older answer arriving late is
  /// dropped.
  var _searches = 0;

  /// Suggests the accounts [typed] starts the handle of.
  Future<void> type(String typed) async {
    final search = ++_searches;
    emit(AccountSuggestionsState(typed: typed, found: state.found));
    List<OperatedAccount> found;
    try {
      found = await _suggest(typed);
    } on Object catch (error) {
      log('Suggesting handles failed: ${error.runtimeType}', name: 'Auth');
      found = const [];
    }
    if (!isClosed && search == _searches) {
      emit(AccountSuggestionsState(typed: typed, found: found));
    }
  }
}
