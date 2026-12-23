import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// The instances the device keeps an account on, in the order they were
/// added, and the one in use.
typedef InstanceList = ({Instance current, List<Instance> known});

/// Where the device keeps which instances it has accounts on.
abstract interface class InstanceStore() {
  /// The instances kept; null when none was chosen yet, or the list can't
  /// be read.
  Future<InstanceList?> read();

  /// Keeps [instances].
  Future<void> write(InstanceList instances);
}

/// [InstanceStore] as a JSON document on the device's shelf
/// (`instances.json`); one that can't be read counts as no choice made.
class DocumentInstanceStore(final StoredDocument _document)
    implements InstanceStore {
  @override
  Future<InstanceList?> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return null;
      }
      final json = jsonDecode(text);
      if (json case {
        'current': final String current,
        'known': final List<Object?> known,
      }) {
        final instances = [
          for (final address in known.whereType<String>())
            ?Instance.parse(address),
        ];
        if (Instance.parse(current) case final current?) {
          return (
            current: current,
            known: [
              ...instances,
              if (!instances.contains(current)) current,
            ],
          );
        }
      }
      return null;
    } on DocumentStorageException {
      return null;
    } on FormatException catch (error) {
      log('The instances are unreadable', name: 'Instances', error: error);
      return null;
    }
  }

  @override
  Future<void> write(InstanceList instances) => _document.write(
    jsonEncode({
      'current': '${instances.current}',
      'known': [for (final instance in instances.known) '$instance'],
    }),
  );
}
