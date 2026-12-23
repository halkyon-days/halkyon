import 'package:halkyone_app/src/password/widget/secret_screen.dart';

/// [ScreenGuard] counting what is held, as a test reads it.
class FakeScreenGuard() implements ScreenGuard {
  /// How many secrets show.
  int held = 0;

  @override
  Future<void> hold() async => held++;

  @override
  Future<void> release() async => held--;
}
