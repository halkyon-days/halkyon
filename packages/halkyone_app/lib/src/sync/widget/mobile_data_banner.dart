import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/sync/bloc/sync_status_bloc.dart';
import 'package:halkyone_app/src/sync/network/mobile_data_gate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The banner while sync is held back on mobile data and asks (Halkyon's
/// ADR 0042, D3), for halkyone_ui's `NavigationFrame.banner`, above every
/// tab; null while it doesn't ask. Needs the [SyncStatusBloc] above.
Widget? mobileDataBannerOf(BuildContext context) =>
    context.select<SyncStatusBloc, bool>((bloc) => bloc.state.asking)
    ? const MobileDataBanner()
    : null;

/// On mobile data, how many changes wait, with *Not now*, *Without files*
/// and *Sync now*; it keeps clear of the system's status bar itself, as the
/// frame's banner does.
class const MobileDataBanner({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final pending = context.select<SyncStatusBloc, int>(
      (bloc) => bloc.state.pending,
    );
    void send(SyncStatusEvent event) =>
        context.read<SyncStatusBloc>().add(event);
    return Material(
      color: colors.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.signal, color: colors.onSecondaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.mobileDataBanner(pending),
                      style: TextStyle(color: colors.onSecondaryContainer),
                    ),
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: () => send(const SyncStatusEventNotNow()),
                    child: Text(l10n.mobileDataBannerNotNow),
                  ),
                  TextButton(
                    onPressed: () => send(
                      const SyncStatusEventAnswered(SyncAllowance.rows),
                    ),
                    child: Text(l10n.mobileDataBannerWithoutFiles),
                  ),
                  TextButton(
                    onPressed: () => send(
                      const SyncStatusEventAnswered(SyncAllowance.everything),
                    ),
                    child: Text(l10n.syncNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
