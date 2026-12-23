import 'package:halkyone_app/src/look/data/look_store.dart';
import 'package:halkyone_app/src/look/model/look.dart';

/// Keeps the device's look in memory, [look] at first, and every write in
/// [writes].
class MemoryLookStore([var Look look = const Look()]) implements LookStore {
  /// What was written, in order.
  final writes = <Look>[];

  @override
  Future<Look> read() async => look;

  @override
  Future<void> write(Look look) async {
    this.look = look;
    writes.add(look);
  }
}
