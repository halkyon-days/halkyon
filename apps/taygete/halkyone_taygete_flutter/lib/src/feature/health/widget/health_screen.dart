import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/bloc/health_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Health Connect screen over [context]'s.
Future<void> openHealthScreen(BuildContext context) {
  final health = PersonScope.of<TaygetePerson>(context).health!;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => HealthCubit(health)..open(),
        child: const HealthScreen(),
      ),
    ),
  );
}

/// Opens Taygete's rationale over [context]'s.
Future<void> openHealthRationale(BuildContext context) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const HealthRationaleScreen(),
      ),
    );

/// Health Connect on this phone (ADR 0030, D31): whether Taygete writes its
/// workouts there, each switch asking Health Connect as it is turned on;
/// Health Connect's own settings; why Taygete asks.
class const HealthScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<HealthCubit, HealthState>(
      listenWhen: (before, now) => !before.refused && now.refused,
      listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.healthRefused),
          action: SnackBarAction(
            label: l10n.healthOpenSettings,
            onPressed: () => context.read<HealthCubit>().openSettings(),
          ),
        ),
      ),
      builder: (context, state) {
        final settings = state.settings;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.healthTitle)),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: switch (state.availability) {
                  null => const AppLoadingIndicator(),
                  HealthAvailability.unavailable => _Message(
                    l10n.healthUnavailable,
                  ),
                  HealthAvailability.needsUpdate => _Message(
                    l10n.healthNeedsUpdate,
                  ),
                  HealthAvailability.available => ListView(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(LucideIcons.upload),
                        title: Text(l10n.healthWrite),
                        subtitle: Text(
                          settings.writeRefused && !settings.writes
                              ? l10n.healthTakenBack
                              : l10n.healthWriteHint,
                        ),
                        value: settings.writes,
                        onChanged: state.asking
                            ? null
                            : (on) => context.read<HealthCubit>().setWriting(
                                on: on,
                              ),
                      ),
                      SwitchListTile(
                        secondary: const Icon(LucideIcons.download),
                        title: Text(l10n.healthRead),
                        subtitle: Text(
                          settings.readRefused && !settings.reads
                              ? l10n.healthTakenBack
                              : l10n.healthReadHint,
                        ),
                        value: settings.reads,
                        onChanged: state.asking
                            ? null
                            : (on) => context.read<HealthCubit>().setReading(
                                on: on,
                              ),
                      ),
                      if (settings.reads) ...[
                        ListTile(
                          title: Text(
                            l10n.healthApps,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        if (settings.apps.isEmpty)
                          ListTile(subtitle: Text(l10n.healthAppsEmpty))
                        else
                          for (final MapEntry(key: app, value: source)
                              in settings.apps.entries)
                            SwitchListTile(
                              title: Text(source.name ?? app),
                              subtitle: source.name == null ? null : Text(app),
                              value: source.on,
                              onChanged: (on) => context
                                  .read<HealthCubit>()
                                  .setApp(app, on: on),
                            ),
                      ],
                      // Other apps' weights (D64), where Taygete has a
                      // store for them.
                      if (context.select<HealthCubit, bool>(
                        (cubit) => cubit.readsWeightsHere,
                      ))
                        SwitchListTile(
                          secondary: const Icon(LucideIcons.weight),
                          title: Text(l10n.healthReadWeight),
                          subtitle: Text(
                            settings.weightsRefused && !settings.readsWeights
                                ? l10n.healthTakenBack
                                : l10n.healthReadWeightHint,
                          ),
                          value: settings.readsWeights,
                          onChanged: state.asking
                              ? null
                              : (on) => context
                                    .read<HealthCubit>()
                                    .setReadingWeights(on: on),
                        ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(LucideIcons.settings),
                        title: Text(l10n.healthOpenSettings),
                        onTap: () => context.read<HealthCubit>().openSettings(),
                      ),
                      ListTile(
                        leading: const Icon(LucideIcons.info),
                        title: Text(l10n.healthWhy),
                        onTap: () => openHealthRationale(context),
                      ),
                    ],
                  ),
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class const _Message(final String _text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(_text, textAlign: TextAlign.center),
  );
}

/// Why Taygete asks for Health Connect's permissions (D31), which Health
/// Connect links to from its own screens.
class const HealthRationaleScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme.bodyLarge;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthRationaleTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final paragraph in [
                  l10n.healthRationaleWrite,
                  l10n.healthRationaleRead,
                  l10n.healthRationaleWeight,
                  l10n.healthRationaleNothingElse,
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(paragraph, style: text),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Over [child], which is under the navigator: shows Taygete's rationale
/// whenever Health Connect asks for it, and reads what other apps wrote
/// whenever the app comes to the front (D31).
class const HealthConnectListener({
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<HealthConnectListener> createState() => _HealthConnectListenerState();
}

class _HealthConnectListenerState() extends State<HealthConnectListener> {
  StreamSubscription<void>? _requests;
  AppLifecycleListener? _lifecycle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final health = PersonScope.of<TaygetePerson>(context).health;
    if (health == null || _requests != null) {
      return;
    }
    _requests = health.platform.rationaleRequests.listen((_) {
      if (mounted) {
        unawaited(openHealthRationale(context));
      }
    });
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(health.read()));
  }

  @override
  void dispose() {
    unawaited(_requests?.cancel());
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
