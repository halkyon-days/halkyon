import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/operator/bloc/account_suggestions_cubit.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';
import 'package:halkyone_app/src/operator/widget/instance_operator_screen.dart';
import 'package:material_ui/material_ui.dart';

/// A handle typed, with the accounts it suggests below it as [suggest]
/// finds them (Halkyon's ADR 0021, D61): only accounts there are,
/// picked by a tap, or by Enter on a handle typed whole. [onPicked] takes
/// the one picked; the field is then emptied for the next where
/// [clearOnPick], or holds its handle. [onMatch] hears of the account
/// whose handle is the one typed, or null, as it changes.
class const AccountSuggestionField({
  required final Future<List<OperatedAccount>> Function(String start) suggest,
  required final ValueChanged<OperatedAccount> onPicked,
  final ValueChanged<OperatedAccount?>? onMatch,

  /// The accounts not to suggest, by ID: those picked already.
  final Set<String> exclude = const {},
  final bool clearOnPick = false,
  final bool autofocus = false,
  final bool enabled = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<AccountSuggestionField> createState() => _AccountSuggestionFieldState();
}

class _AccountSuggestionFieldState() extends State<AccountSuggestionField> {
  late final _cubit = AccountSuggestionsCubit(widget.suggest);
  final _typed = TextEditingController();

  @override
  void dispose() {
    unawaited(_cubit.close());
    _typed.dispose();
    super.dispose();
  }

  void _pick(OperatedAccount account) {
    final typed = widget.clearOnPick ? '' : account.handle ?? '';
    _typed.value = TextEditingValue(
      text: typed,
      selection: TextSelection.collapsed(offset: typed.length),
    );
    unawaited(_cubit.type(typed));
    widget.onPicked(account);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocConsumer<AccountSuggestionsCubit, AccountSuggestionsState>(
      bloc: _cubit,
      listenWhen: (previous, current) => previous.match != current.match,
      listener: (context, state) => widget.onMatch?.call(state.match),
      builder: (context, state) {
        final match = state.match;
        final found = [
          for (final account in state.found)
            if (!widget.exclude.contains(account.id)) account,
        ];
        // Picked, its handle held: nothing more to suggest.
        final settled =
            !widget.clearOnPick && match != null && found.length == 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _typed,
              autofocus: widget.autofocus,
              autocorrect: false,
              enabled: widget.enabled,
              decoration: InputDecoration(
                labelText: l10n.operatorHandle,
                prefixText: '@',
                helperText: l10n.operatorHandleSuggested,
              ),
              onChanged: (typed) => unawaited(_cubit.type(typed)),
              onSubmitted: (_) {
                if (match != null && !widget.exclude.contains(match.id)) {
                  _pick(match);
                }
              },
            ),
            if (state.typed.trim().replaceFirst('@', '').isNotEmpty &&
                !settled) ...[
              if (found.isEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(l10n.operatorFoundNone),
                )
              else
                for (final account in found)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(operatorAccountIcon(account)),
                    title: Text(operatorHandleText(l10n, account.handle)),
                    enabled: widget.enabled,
                    onTap: () => _pick(account),
                  ),
            ],
          ],
        );
      },
    );
  }
}
