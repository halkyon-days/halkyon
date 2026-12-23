import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/device_search_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A signal stronger than this is close by, as a strap worn or in the hand.
const _nearRssi = -65;

/// The sheet a heart-rate strap or a rower is chosen on (ADR 0030, D27,
/// D28): those of [kind] seen nearby, the nearest first, once nearby devices
/// are allowed; choosing one remembers it ([bloc]); Forget, where one is
/// remembered.
Future<void> showDeviceSheet(
  BuildContext context,
  RecordingBloc bloc,
  RecorderPlatform platform,
  DeviceKind kind,
) => showAdaptiveSheet<void>(
  context,
  builder: (context) => BlocProvider(
    create: (context) => DeviceSearchCubit(platform, kind)..open(),
    child: _DeviceSheet(bloc: bloc, kind: kind),
  ),
);

/// The texts of a device sheet for each kind.
typedef _Texts = ({
  String title,
  String searching,
  String hint,
  String unnamed,
  String forget,
  String refused,
  IconData icon,
});

_Texts _textsOf(AppLocalizations l10n, DeviceKind kind) => switch (kind) {
  DeviceKind.strap => (
    title: l10n.strapSheetTitle,
    searching: l10n.strapSearching,
    hint: l10n.strapSearchingHint,
    unnamed: l10n.strapUnnamed,
    forget: l10n.strapForget,
    refused: l10n.strapRefused,
    icon: LucideIcons.heartPulse,
  ),
  DeviceKind.rower => (
    title: l10n.rowerSheetTitle,
    searching: l10n.rowerSearching,
    hint: l10n.rowerSearchingHint,
    unnamed: l10n.rowerUnnamed,
    forget: l10n.rowerForget,
    refused: l10n.rowerRefused,
    icon: LucideIcons.waves,
  ),
  DeviceKind.speedSensor => (
    title: l10n.speedSensorSheetTitle,
    searching: l10n.speedSensorSearching,
    hint: l10n.speedSensorSearchingHint,
    unnamed: l10n.speedSensorUnnamed,
    forget: l10n.speedSensorForget,
    refused: l10n.speedSensorRefused,
    icon: LucideIcons.gauge,
  ),
  DeviceKind.powerMeter => (
    title: l10n.powerMeterSheetTitle,
    searching: l10n.powerMeterSearching,
    hint: l10n.powerMeterSearchingHint,
    unnamed: l10n.powerMeterUnnamed,
    forget: l10n.powerMeterForget,
    refused: l10n.powerMeterRefused,
    icon: LucideIcons.zap,
  ),
};

class const _DeviceSheet({
  required final RecordingBloc bloc,
  required final DeviceKind kind,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = _textsOf(l10n, kind);
    final theme = Theme.of(context);
    final remembered = bloc.state.devices[kind];
    return SheetScaffold(
      title: texts.title,
      body: BlocBuilder<DeviceSearchCubit, DeviceSearchState>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (state.phase) {
            DeviceSearchPhase.asking => const [
              Center(child: AppLoadingIndicator()),
            ],
            DeviceSearchPhase.refused => [Text(texts.refused)],
            DeviceSearchPhase.bluetoothOff => [Text(l10n.strapBluetoothOff)],
            DeviceSearchPhase.searching => [
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(texts.searching, style: theme.textTheme.titleSmall),
              Text(
                texts.hint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              for (final device in state.found)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(texts.icon),
                  title: Text(device.name ?? texts.unnamed),
                  subtitle: Text(
                    device.rssi > _nearRssi ? l10n.strapNear : l10n.strapFar,
                  ),
                  trailing: remembered?.address == device.address
                      ? const Icon(LucideIcons.check)
                      : null,
                  onTap: () {
                    bloc.add(
                      RecordingEventDeviceChosen(
                        kind,
                        // The one remembered keeps its wheel (D49).
                        remembered?.address == device.address
                            ? remembered!
                            : KnownDevice(
                                address: device.address,
                                name: device.name,
                              ),
                      ),
                    );
                    Navigator.of(context).pop();
                  },
                ),
            ],
          },
        ),
      ),
      footer: remembered == null
          ? null
          : OutlinedButton(
              onPressed: () {
                bloc.add(RecordingEventDeviceForgotten(kind));
                Navigator.of(context).pop();
              },
              child: Text(texts.forget),
            ),
    );
  }
}
