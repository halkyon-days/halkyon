import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// Where the device remembers which of the person's studysets are out on
/// Explore, as the instance last said, for the library to show while the
/// instance can't be reached.
abstract interface class PublishedStore() {
  /// The studysets remembered, by id; none when nothing is or it can't be
  /// read.
  Future<Set<String>> read();

  /// Remembers [ids].
  Future<void> write(Set<String> ids);
}

/// Remembers them as a JSON list in [_document], on the person's shelf,
/// which goes with them.
class DocumentPublishedStore(final StoredDocument _document)
    implements PublishedStore {
  @override
  Future<Set<String>> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return const {};
      }
      return {for (final id in jsonDecode(text) as List) id as String};
    } on Object catch (error) {
      log(
        'The published studysets are unreadable',
        name: 'Publish',
        error: error,
      );
      return const {};
    }
  }

  @override
  Future<void> write(Set<String> ids) => _document.write(jsonEncode([...ids]));
}
