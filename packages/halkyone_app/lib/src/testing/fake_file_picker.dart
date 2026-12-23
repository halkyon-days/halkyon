import 'package:halkyone_app/src/files/file_picker.dart';

/// A [FilePicker] that "picks" [next], if set, and notes what it was asked
/// for.
class FakeFilePicker() implements FilePicker {
  /// What the next pick gives; null as if the person cancelled.
  PickedFile? next;

  /// What the next pick of several gives; [next] alone if null.
  List<PickedFile>? nextMany;

  /// What the next large pick gives; [next] without a path if null.
  PickedLargeFile? nextLarge;

  /// What every pick throws, if set, as a platform's dialog that won't open.
  Error? failWith;

  /// The extensions of each pick asked for, in order.
  final asked = <List<String>>[];

  @override
  Future<PickedFile?> pick({
    required String label,
    required List<String> extensions,
  }) async {
    asked.add(extensions);
    if (failWith case final error?) {
      throw error;
    }
    return next;
  }

  @override
  Future<List<PickedFile>> pickMany({
    required String label,
    required List<String> extensions,
  }) async {
    asked.add(extensions);
    if (failWith case final error?) {
      throw error;
    }
    return nextMany ?? [?next];
  }

  @override
  Future<PickedLargeFile?> pickLarge({
    required String label,
    required List<String> extensions,
  }) async {
    asked.add(extensions);
    if (failWith case final error?) {
      throw error;
    }
    if (nextLarge case final large?) {
      return large;
    }
    return switch (next) {
      (:final name, :final bytes) => (
        name: name,
        path: null,
        read: () => Future.value(bytes),
      ),
      null => null,
    };
  }
}
