import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/sync/bloc/sync_status_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A banner while this app and the server don't match, so the person updates
/// the app: unlike a passing failure, it doesn't go by itself. More
/// ([onMore]) leads to what explains it, such as the Sync card in Settings.
/// Nothing otherwise.
class const AppMismatchBanner({
  /// Shows more about it.
  required final VoidCallback onMore,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mismatch = context.select<SyncStatusBloc, bool>(
      (bloc) => bloc.state.appMismatch,
    );
    if (!mismatch) {
      return const SizedBox.shrink();
    }
    final l10n = HalkyonAppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return MaterialBanner(
      backgroundColor: colors.errorContainer,
      leading: Icon(LucideIcons.cloudAlert, color: colors.onErrorContainer),
      content: Text(
        l10n.syncMismatchBanner(AppScope.of(context).serverName),
        style: TextStyle(color: colors.onErrorContainer),
      ),
      actions: [
        TextButton(onPressed: onMore, child: Text(l10n.syncMismatchMore)),
      ],
    );
  }
}
