import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/sent_passages.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_app.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:material_ui/material_ui.dart';

/// The reading companion on the instance in use (Halkyon's ADR 0047, D13):
/// as `HalkyonSessions`, but each signed-in person gets the companion's
/// slim app ([CompanionApp]), never the whole app. The passages [sent] from
/// pages reach whoever is signed in (step 4a).
class const CompanionSessions({required final SentPassages sent, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RepositoryProvider.value(
    value: sent,
    child: DeviceSettingsScope(
      child: SessionGate(
        look: (context) => context.watch<DeviceSettingsBloc>().state.look,
        app: (person) => CompanionApp(person: person),
      ),
    ),
  );
}
