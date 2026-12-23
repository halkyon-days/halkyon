import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The activities whose recordings announce their kilometres (ADR 0030,
/// D49), remembered in a file of the person's folder as the Record sheet's
/// switch last was for each; none at first. Never synced, as the strap
/// isn't.
class AnnounceStore(final File _file) {
  Set<Activity> read() {
    if (!_file.existsSync()) {
      return {};
    }
    try {
      return switch (jsonDecode(_file.readAsStringSync())) {
        {'activities': final List<Object?> names} => {
          for (final name in names) ?Activity.values.asNameMap()[name],
        },
        _ => {},
      };
    } on FormatException {
      log('The announcements not read', name: 'Recording');
      return {};
    }
  }

  void save(Set<Activity> activities) => _file.writeAsStringSync(
    jsonEncode({
      'activities': [for (final activity in activities) activity.name],
    }),
  );
}
