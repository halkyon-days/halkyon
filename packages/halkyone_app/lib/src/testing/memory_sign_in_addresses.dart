import 'package:halkyone_app/src/auth/data/sign_in_addresses.dart';

/// [SignInAddresses] in memory.
class MemorySignInAddresses() implements SignInAddresses {
  /// The addresses remembered, by person.
  final addresses = <String, String>{};

  @override
  Future<String?> of(String authUserId) async => addresses[authUserId];

  @override
  Future<void> remember(String authUserId, String address) async {
    addresses[authUserId] = address;
  }
}
