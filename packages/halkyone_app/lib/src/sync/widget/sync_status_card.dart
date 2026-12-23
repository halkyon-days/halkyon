import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/push/push_registrar.dart';
import 'package:halkyone_app/src/push/push_wake.dart';
import 'package:halkyone_app/src/sync/bloc/sync_status_bloc.dart';
import 'package:halkyone_app/src/sync/network/mobile_data_gate.dart';
import 'package:halkyone_app/src/sync/sync_status.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The Sync card in Settings: where sync stands, in one line and a detail,
/// and Sync now. The one place that answers whether the person's changes
/// reach the server, and how many haven't yet; and, where the app is woken
/// to sync while closed ([push], Halkyon's ADR 0054), whether it is.
class const SyncStatusCard({
  super.key,

  /// The person's registration for pushes; none where the app has none.
  final PushRegistrar? push,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final server = AppScope.of(context).serverName;
    return BlocBuilder<SyncStatusBloc, SyncStatus>(
      builder: (context, status) {
        String time(DateTime at) =>
            DateFormat.jm(l10n.localeName).format(at.toLocal());
        final completed = switch (status.lastSyncedAt) {
          final at? => l10n.syncLastCompleted(time(at)),
          null => l10n.syncNoRunYet,
        };
        final pending = switch (status.pending) {
          0 => null,
          final count => l10n.syncPending(count),
        };
        final (state, details) = switch (status) {
          SyncStatus(appMismatch: true) => (
            l10n.syncStateMismatch(server),
            [l10n.syncMismatchDetail, ?pending, completed],
          ),
          SyncStatus(heldBack: true, :final lastSyncedAt) => (
            l10n.syncStateHeldBack,
            [?pending, if (lastSyncedAt != null) completed],
          ),
          SyncStatus(syncing: true, :final lastSyncedAt) => (
            l10n.syncStateSyncing,
            [if (lastSyncedAt != null) completed],
          ),
          SyncStatus(failure: (:final at, appMismatch: _)) => (
            l10n.syncStateFailing,
            [l10n.syncLastFailed(time(at)), ?pending, completed],
          ),
          // Saved since, and on their way once the changes settle.
          SyncStatus(lastSyncedAt: _?) when pending != null => (
            pending,
            [completed],
          ),
          SyncStatus(lastSyncedAt: _?) => (l10n.syncStateSynced, [completed]),
          _ => (l10n.syncStateNotYet, [?pending]),
        };
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.syncTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton.icon(
                    // The state line shows the sync running.
                    onPressed: status.syncing
                        ? null
                        : () => context.read<SyncStatusBloc>().add(
                            const SyncStatusEventSyncRequested(),
                          ),
                    icon: const Icon(LucideIcons.refreshCw),
                    label: Text(l10n.syncNow),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                state,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: status.hasTrouble && !status.syncing
                      ? theme.colorScheme.error
                      : null,
                ),
              ),
              for (final line in [
                ...details,
                if (status.filesHeld) l10n.syncFilesHeld,
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    line,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (status.storageKept == false) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.syncStorageMayBeCleared,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => context.read<SyncStatusBloc>().add(
                    const SyncStatusEventKeepStorageAsked(),
                  ),
                  icon: const Icon(LucideIcons.hardDrive),
                  label: Text(l10n.syncKeepStorage),
                ),
              ],
              if (status.mobileData case final mobileData?) ...[
                const SizedBox(height: 16),
                _MobileDataField(mobileData),
              ],
              if (push case final push? when push.wake.offered) ...[
                const SizedBox(height: 8),
                _PushField(push),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// What the device syncs on mobile data unasked (ADR 0042, D5), on a device
/// that can be on mobile data alone.
class const _MobileDataField(final MobileData _mobileData)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return DropdownButtonFormField<MobileData>(
      initialValue: _mobileData,
      decoration: InputDecoration(
        labelText: l10n.mobileDataTitle,
        prefixIcon: const Icon(LucideIcons.signal),
        border: const OutlineInputBorder(),
      ),
      icon: const Icon(LucideIcons.chevronDown),
      items: [
        for (final choice in MobileData.values)
          DropdownMenuItem(
            value: choice,
            child: Text(switch (choice) {
              MobileData.ask => l10n.mobileDataAsk,
              MobileData.withoutFiles => l10n.mobileDataWithoutFiles,
              MobileData.everything => l10n.mobileDataEverything,
            }),
          ),
      ],
      onChanged: (choice) {
        if (choice != null) {
          context.read<SyncStatusBloc>().add(
            SyncStatusEventMobileDataChosen(choice),
          );
        }
      },
    );
  }
}

/// Whether the closed app is woken to sync (ADR 0054, D6, D9): the switch,
/// then the distributor that wakes it, the choice of several, or where to
/// get one; where the instance pushes to nobody, that alone.
class const _PushField(final PushRegistrar _push) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final wake = _push.wake;
    return ListenableBuilder(
      listenable: Listenable.merge([wake, _push.instancePushes]),
      builder: (context, _) {
        if (_push.instancePushes.value == false) {
          return Text(
            l10n.pushNotOffered(AppScope.of(context).serverName),
            style: quiet,
          );
        }
        final distributor = wake.distributor;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.pushWhileClosed),
              value: wake.on,
              onChanged: (on) => unawaited(wake.switchTo(on: on)),
            ),
            if (wake.on)
              if (wake.installed.isEmpty) ...[
                Text(l10n.pushNoDistributor, style: quiet),
                TextButton.icon(
                  onPressed: () => unawaited(
                    launchUrl(
                      Uri.parse('https://f-droid.org/packages/io.heckel.ntfy/'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  icon: const Icon(LucideIcons.externalLink),
                  label: Text(l10n.pushGetNtfy),
                ),
              ] else if (wake.installed.length == 1 && distributor != null)
                Text(
                  l10n.pushThrough(PushWake.nameOf(distributor)),
                  style: quiet,
                )
              else ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: distributor,
                  decoration: InputDecoration(
                    labelText: l10n.pushDistributor,
                    prefixIcon: const Icon(LucideIcons.bellRing),
                    border: const OutlineInputBorder(),
                  ),
                  icon: const Icon(LucideIcons.chevronDown),
                  items: [
                    for (final installed in wake.installed)
                      DropdownMenuItem(
                        value: installed,
                        child: Text(PushWake.nameOf(installed)),
                      ),
                  ],
                  onChanged: (chosen) {
                    if (chosen != null) {
                      unawaited(wake.choose(chosen));
                    }
                  },
                ),
              ],
          ],
        );
      },
    );
  }
}
