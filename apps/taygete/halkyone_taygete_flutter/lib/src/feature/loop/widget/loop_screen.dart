import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/bloc/loop_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/bloc/loop_setup_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/widget/profile_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A signal stronger than this is close by, as a band worn or in the hand.
const _nearRssi = -65;

/// Opens the band's screen over [context]'s.
Future<void> openLoopScreen(BuildContext context) {
  final loop = PersonScope.of<TaygetePerson>(context).loop!;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => LoopCubit(loop)..open(),
        child: const LoopScreen(),
      ),
    ),
  );
}

/// The person's Polar Loop (ADR 0030, D34, D35, D40): its name, battery,
/// firmware, whether it is connected or when it was last; a changed profile
/// offered to it; a firmware update offered with what Polar learns, made
/// after asking, and where the firmware comes from; set up again, or let go
/// after asking.
class const LoopScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<LoopCubit, LoopState>(
      listenWhen: (before, now) =>
          now.outcome != null && before.outcome != now.outcome,
      listener: (context, state) {
        final text = switch (state.outcome) {
          LoopOutcome.sent => l10n.loopSent,
          LoopOutcome.firmwareCurrent => l10n.loopFirmwareCurrent,
          LoopOutcome.updated => l10n.loopFirmwareUpdated,
          LoopOutcome.failed => l10n.loopFailed,
          LoopOutcome.letGo ||
          LoopOutcome.firmwareFound ||
          LoopOutcome.detectionSet ||
          null => null,
        };
        if (text != null) {
          // In place of the setup's, which would hold this one back.
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(text)));
        }
      },
      builder: (context, state) {
        final known = state.status.loop;
        final theme = Theme.of(context);
        final locale = Localizations.localeOf(context).toString();
        Future<void> setUp() {
          final person = PersonScope.of<TaygetePerson>(context);
          return showLoopSetupSheet(context, person.loop!, person.profile);
        }

        return Scaffold(
          appBar: AppBar(title: Text(l10n.loopTitle)),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: known == null
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(l10n.loopNone),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            icon: const Icon(LucideIcons.watch),
                            label: Text(l10n.loopSetUp),
                            onPressed: setUp,
                          ),
                        ],
                      )
                    : ListView(
                        children: [
                          if (state.busy) const LinearProgressIndicator(),
                          ListTile(
                            leading: const Icon(LucideIcons.watch),
                            title: Text(known.name ?? l10n.loopUnnamed),
                            subtitle: Text(
                              state.status.connected
                                  ? l10n.loopConnected
                                  : switch (known.lastSeen) {
                                      final DateTime seen => l10n.loopLastSeen(
                                        DateFormat.yMMMd(
                                          locale,
                                        ).add_Hm().format(seen.toLocal()),
                                      ),
                                      null => l10n.loopNotInReach,
                                    },
                            ),
                          ),
                          if (known.battery case final int level)
                            ListTile(
                              leading: Icon(
                                known.charging ?? false
                                    ? LucideIcons.batteryCharging
                                    : LucideIcons.battery,
                              ),
                              title: Text(
                                known.charging ?? false
                                    ? l10n.loopCharging(level)
                                    : l10n.loopBattery(level),
                              ),
                            ),
                          if (known.firmware case final String version)
                            ListTile(
                              leading: const Icon(LucideIcons.cpu),
                              title: Text(l10n.loopFirmware(version)),
                            ),
                          ..._firmware(context, l10n, state, known),
                          if (state.status.detection
                              case LoopTrainingDetection(:final bool on) &&
                                  final detection)
                            ..._detection(context, l10n, state, on, detection),
                          if (state.status.profileChanged)
                            Card(
                              margin: const EdgeInsets.all(16),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.loopProfileChanged,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(l10n.loopProfileChangedHint),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      onPressed:
                                          state.busy || !state.status.connected
                                          ? null
                                          : () => context
                                                .read<LoopCubit>()
                                                .sendProfile(),
                                      child: Text(l10n.loopSend),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Divider(),
                          ListTile(
                            leading: const Icon(LucideIcons.refreshCw),
                            title: Text(l10n.loopSetUpAgain),
                            onTap: state.busy ? null : setUp,
                          ),
                          ListTile(
                            leading: Icon(
                              LucideIcons.unlink,
                              color: theme.colorScheme.error,
                            ),
                            title: Text(l10n.loopLetGo),
                            onTap: state.busy
                                ? null
                                : () => _letGo(context, l10n),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The band's own detection of training (ADR 0037, D2): on or off, and
  /// the shortest session it keeps; its sensitivity as the band has it.
  List<Widget> _detection(
    BuildContext context,
    AppLocalizations l10n,
    LoopState state,
    bool on,
    LoopTrainingDetection detection,
  ) {
    final usable = !state.busy && state.status.connected;
    final minimum = detection.minimumSeconds ?? 600;
    final choices = {
      for (final minutes in LoopTrainingDetection.minimumChoices) minutes * 60,
      minimum,
    }.toList()..sort();
    return [
      SwitchListTile(
        secondary: const Icon(LucideIcons.activity),
        title: ExplainedTitle(l10n.loopDetection, help: l10n.loopDetectionHint),
        value: on,
        onChanged: usable
            ? (on) => unawaited(
                context.read<LoopCubit>().setTrainingDetection(
                  on: on,
                  minimumSeconds: minimum,
                ),
              )
            : null,
      ),
      if (on)
        ListTile(
          leading: const SizedBox(width: 24),
          title: Text(l10n.loopDetectionMinimum),
          trailing: DropdownButton<int>(
            value: minimum,
            items: [
              for (final seconds in choices)
                DropdownMenuItem(
                  value: seconds,
                  child: Text(l10n.loopDetectionMinutes(seconds ~/ 60)),
                ),
            ],
            onChanged: usable
                ? (seconds) => unawaited(
                    context.read<LoopCubit>().setTrainingDetection(
                      on: true,
                      minimumSeconds: seconds ?? minimum,
                    ),
                  )
                : null,
          ),
        ),
    ];
  }

  /// The firmware's part (D40): an update running, or one offered with
  /// what Polar learns; asking for one; where it comes from, where the
  /// instance relays it or was chosen.
  List<Widget> _firmware(
    BuildContext context,
    AppLocalizations l10n,
    LoopState state,
    KnownLoop known,
  ) {
    final theme = Theme.of(context);
    final cubit = context.read<LoopCubit>();
    final through = known.firmwareVia == FirmwareVia.instance;
    final stage = state.status.firmwareStage;
    final offered = known.firmwareOffered;
    final card = switch ((stage, offered)) {
      (final String stage, _) => [
        Text(l10n.loopFirmwareStage(stage), style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l10n.loopFirmwareStageHint),
        const SizedBox(height: 12),
        const LinearProgressIndicator(),
      ],
      (null, final String version) => [
        Text(
          l10n.loopFirmwareOffered(version),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          through ? l10n.loopFirmwareViaInstance : l10n.loopFirmwareViaPolar,
        ),
        const SizedBox(height: 8),
        Text(l10n.loopFirmwareErases),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(LucideIcons.download),
          label: Text(l10n.loopFirmwareUpdate),
          onPressed: state.busy || !state.status.connected
              ? null
              : () => _update(context, l10n),
        ),
      ],
      (null, null) => null,
    };
    return [
      if (card != null)
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: card,
            ),
          ),
        ),
      ListTile(
        leading: const Icon(LucideIcons.search),
        title: ExplainedTitle(
          l10n.loopFirmwareCheck,
          help: through
              ? l10n.loopFirmwareViaInstance
              : l10n.loopFirmwareViaPolar,
        ),
        onTap: state.busy || stage != null || !state.status.connected
            ? null
            : cubit.checkFirmware,
      ),
      if (state.status.relayOffered || through)
        SwitchListTile(
          secondary: const Icon(LucideIcons.server),
          title: ExplainedTitle(
            l10n.loopFirmwareThroughInstance,
            help: l10n.loopFirmwareThroughInstanceHint,
          ),
          value: through,
          onChanged: stage != null
              ? null
              : (on) => cubit.setFirmwareVia(
                  on ? FirmwareVia.instance : FirmwareVia.polar,
                ),
        ),
    ];
  }

  Future<void> _update(BuildContext context, AppLocalizations l10n) async {
    final cubit = context.read<LoopCubit>();
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.loopFirmwareUpdateTitle),
        content: Text(l10n.loopFirmwareUpdateText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.loopFirmwareUpdate),
          ),
        ],
      ),
    );
    if (sure ?? false) {
      await cubit.updateFirmware();
    }
  }

  Future<void> _letGo(BuildContext context, AppLocalizations l10n) async {
    final cubit = context.read<LoopCubit>();
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.loopLetGoTitle),
        content: Text(l10n.loopLetGoText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.loopLetGoConfirm),
          ),
        ],
      ),
    );
    if (sure ?? false) {
      await cubit.letGo();
    }
  }
}

/// The sheet a Loop is set up on (D34): Loops nearby, the nearest first;
/// choosing one asks for what the profile lacks, then sets it up.
Future<void> showLoopSetupSheet(
  BuildContext context,
  PolarLoop loop,
  ProfileRepository profile,
) => showAdaptiveSheet<void>(
  context,
  swipeable: false,
  builder: (context) => BlocProvider(
    create: (context) => LoopSetupCubit(loop, profile)..open(),
    child: const _LoopSetupSheet(),
  ),
);

class const _LoopSetupSheet() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return BlocConsumer<LoopSetupCubit, LoopSetupState>(
      listenWhen: (before, now) => before.phase != now.phase,
      listener: (context, state) async {
        switch (state.phase) {
          case LoopSetupPhase.done:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.loopSetUpDone)),
            );
            Navigator.of(context).pop();
          case LoopSetupPhase.form:
            final cubit = context.read<LoopSetupCubit>();
            final completed = await Navigator.of(context).push(
              MaterialPageRoute<ProfileContent>(
                builder: (context) => _LoopFormPage(
                  profile: state.profile,
                  missing: state.missing,
                ),
              ),
            );
            if (completed == null) {
              cubit.formLeft();
            } else {
              await cubit.completeProfile(completed);
            }
          case _:
            break;
        }
      },
      builder: (context, state) => SheetScaffold(
        title: l10n.loopSetUp,
        busy: state.phase == LoopSetupPhase.settingUp,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (state.phase) {
            LoopSetupPhase.asking => const [
              Center(child: AppLoadingIndicator()),
            ],
            LoopSetupPhase.refused => [Text(l10n.loopRefused)],
            LoopSetupPhase.locked => [Text(l10n.profileLocked)],
            LoopSetupPhase.settingUp || LoopSetupPhase.done => [
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(l10n.loopSettingUp, style: theme.textTheme.titleSmall),
              Text(l10n.loopSettingUpHint, style: muted),
            ],
            LoopSetupPhase.searching ||
            LoopSetupPhase.form ||
            LoopSetupPhase.failed => [
              if (state.phase == LoopSetupPhase.failed) ...[
                Text(
                  l10n.loopFailed,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(l10n.loopSearching, style: theme.textTheme.titleSmall),
              Text(l10n.loopSearchingHint, style: muted),
              const SizedBox(height: 8),
              for (final device in state.found)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.watch),
                  title: Text(device.name ?? l10n.loopUnnamed),
                  subtitle: Text(
                    device.rssi > _nearRssi ? l10n.strapNear : l10n.strapFar,
                  ),
                  onTap: () => context.read<LoopSetupCubit>().choose(device),
                ),
            ],
          },
        ),
      ),
    );
  }
}

/// What the band needs that the profile lacks, asked for on a page of its
/// own over the sheet; pops with the profile completed.
class const _LoopFormPage({
  required final ProfileContent profile,
  required final Set<ProfileField> missing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.loopFormTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: ProfileForm(
              profile: profile,
              only: missing,
              intro: l10n.loopFormIntro,
              saveLabel: l10n.loopFormSave,
              onSave: (completed) => Navigator.of(context).pop(completed),
            ),
          ),
        ),
      ),
    );
  }
}
