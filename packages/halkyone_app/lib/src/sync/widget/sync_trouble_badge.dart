import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/sync/bloc/sync_status_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// [child] with a small error-coloured dot while the last sync failed, and
/// as it is otherwise: syncing, or everything synced, shows nothing.
///
/// On the Settings cogs (on Home and Profile), which lead to the Sync card
/// that explains it.
class const SyncTroubleBadge({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final trouble = context.select<SyncStatusBloc, bool>(
      (bloc) => bloc.state.hasTrouble,
    );
    if (!trouble) {
      return child;
    }
    return Semantics(
      label: HalkyonAppLocalizations.of(context).syncTroubleLabel,
      child: Badge(
        smallSize: 8,
        backgroundColor: Theme.of(context).colorScheme.error,
        child: child,
      ),
    );
  }
}
