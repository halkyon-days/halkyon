import 'package:halkyone_app/src/passkey/passkeys.dart';

/// [Passkeys] where none can be made or used here (yet): the web apps, Windows
/// and Apple's systems. The account's passkeys still list and remove.
class const NoPasskeys() implements Passkeys {
  @override
  Future<bool> supported() async => false;

  @override
  Future<PasskeyAnswer> create(String optionsJson) =>
      throw const PasskeyRefused(PasskeyRefusal.unsupported);

  @override
  Future<PasskeyAnswer> get(String optionsJson) =>
      throw const PasskeyRefused(PasskeyRefusal.unsupported);
}
