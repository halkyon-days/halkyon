import 'package:flutter/services.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';

/// [Passkeys] through halkyone_app's Android plugin (`PasskeyChannel.java`):
/// Credential Manager on Android 14 on, which asks the password managers
/// through the system, without Google's services in the app (ADR 0077, D3).
class const AndroidPasskeys() implements Passkeys {
  static const _channel = MethodChannel('one.halky/passkeys');

  @override
  Future<bool> supported() async =>
      await _channel.invokeMethod<bool>('supported') ?? false;

  @override
  Future<PasskeyAnswer> create(String optionsJson) =>
      _ask('create', optionsJson);

  @override
  Future<PasskeyAnswer> get(String optionsJson) => _ask('get', optionsJson);

  Future<PasskeyAnswer> _ask(String method, String optionsJson) async {
    final String? response;
    try {
      response = await _channel.invokeMethod<String>(method, {
        'optionsJson': optionsJson,
      });
    } on PlatformException catch (refused) {
      throw PasskeyRefused(switch (refused.code) {
        'cancelled' => PasskeyRefusal.cancelled,
        'none' => PasskeyRefusal.none,
        'unsupported' => PasskeyRefusal.unsupported,
        _ => PasskeyRefusal.failed,
      }, refused.message);
    }
    if (response == null) {
      throw const PasskeyRefused(PasskeyRefusal.failed, 'no answer');
    }
    return PasskeyAnswer.of(response);
  }
}
