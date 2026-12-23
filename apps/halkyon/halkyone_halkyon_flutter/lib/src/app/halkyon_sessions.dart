import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/app/person_app.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

/// Halkyon on the instance in use, below halkyone_app's `InstanceGate`:
/// the device's own settings ([DeviceSettingsScope]), which outlive every
/// person, around halkyone_app's [SessionGate], which shows each signed-in
/// person their own [PersonApp], opened at [initialLocation].
class const HalkyonSessions({
  /// Where every person's app opens.
  final String initialLocation = RoutePaths.home,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DeviceSettingsScope(
    child: SessionGate(
      look: (context) => context.watch<DeviceSettingsBloc>().state.look,
      app: (person) =>
          PersonApp(person: person, initialLocation: initialLocation),
    ),
  );
}
