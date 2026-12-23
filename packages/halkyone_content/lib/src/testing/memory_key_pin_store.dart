import 'package:halkyone_content/src/shared_space/key_pins.dart';

/// [KeyPinStore] in memory; [book] is what a file would hold.
class MemoryKeyPinStore() implements KeyPinStore {
  PinBook book = (pins: {}, spaces: {});

  @override
  Future<PinBook> read() async => _copy(book);

  @override
  Future<void> write(PinBook book) async => this.book = _copy(book);

  static PinBook _copy(PinBook book) => (
    pins: {...book.pins},
    spaces: {
      for (final MapEntry(:key, :value) in book.spaces.entries) key: {...value},
    },
  );
}
