import 'dart:typed_data';

import 'package:halkyone_content/src/privacy/unlocked_account_keys.dart';
import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:sodium/sodium_sumo.dart';

/// New key pairs for an account without a password to wrap them under:
/// an agent's (Halkyon's ADR 0044, D6), kept where it runs, its public
/// halves set on the register once.
Future<UnlockedAccountKeys> newAccountKeys() async {
  final sodium = await SodiumSumoInit.init();
  final keys = AccountKeys.generate(sodium);
  try {
    return UnlockedAccountKeys(
      encryptionPublicKey: Uint8List.fromList(keys.encryptionPublicKey),
      // extractBytes copies already.
      encryptionSecretKey: keys.encryption.secretKey.extractBytes(),
      signingPublicKey: Uint8List.fromList(keys.signingPublicKey),
      signingSecretKey: keys.signing.secretKey.extractBytes(),
    );
  } finally {
    keys.dispose();
  }
}
