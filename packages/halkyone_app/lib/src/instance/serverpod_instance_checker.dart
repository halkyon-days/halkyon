import 'package:halkyone_app/src/base/base_client.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_checker.dart';
import 'package:halkyone_app/src/instance/instance_locations.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart';
import 'package:http/http.dart' as http;

/// Asks the instance about itself (halkyone_base's `instance.basics()`),
/// with a client of its own that holds no session. Only an instance of
/// [app] answers: another app's is no place for this one's people.
class ServerpodInstanceChecker({
  /// The app's id, as its server configures halkyone_base (`learn`).
  required final String app,

  /// What the client sends through; tests give a fake one.
  final http.Client Function()? _httpClient,
}) implements InstanceChecker {
  @override
  Future<bool> answers(Instance instance) async =>
      await _basics(instance) != null;

  @override
  Future<InstanceLocations?> locationsOf(Instance instance) async =>
      switch (await _basics(instance)) {
        final basics? => InstanceLocations(
          data: basics.dataLocation,
          backups: basics.backupLocation,
        ),
        null => null,
      };

  /// None: halkyone_base's basics name no oldest build yet (ADR 0084).
  @override
  Future<int?> minimumBuildOf(Instance instance) async => null;

  Future<InstanceBasics?> _basics(Instance instance) async {
    final client = BaseClient(
      '${instance.url}',
      httpClientOverride: _httpClient?.call(),
    );
    try {
      final basics = await client.modules.instance.basics().timeout(
        const Duration(seconds: 15),
      );
      return basics.app == app ? basics : null;
    } on Object {
      return null;
    } finally {
      client.close();
    }
  }
}
