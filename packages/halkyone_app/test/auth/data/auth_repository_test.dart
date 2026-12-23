import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

void main() {
  /// An anonymous account's session, left from before they went (ADR 0020,
  /// D25).
  const anonymous = SignedIn(authUserId: 'anonymous-1', isIdentified: false);

  group('AuthRepository.isAnonymous', () {
    test('tells a session without an identity, left from before', () {
      expect(
        AuthRepository(
          FakeAuthGateway(status: anonymous),
          MemorySignInAddresses(),
        ).isAnonymous,
        isTrue,
      );
    });

    test("not an account's, nor nobody signed in", () {
      expect(
        AuthRepository(FakeAuthGateway(), MemorySignInAddresses()).isAnonymous,
        isFalse,
      );
      expect(
        AuthRepository(
          FakeAuthGateway(status: const SignedOut()),
          MemorySignInAddresses(),
        ).isAnonymous,
        isFalse,
      );
    });
  });

  group('AuthRepository.endAnonymousSession', () {
    test('deletes the anonymous account, which nobody could sign into '
        'again', () async {
      final gateway = FakeAuthGateway(status: anonymous);

      await AuthRepository(
        gateway,
        MemorySignInAddresses(),
      ).endAnonymousSession();

      expect(gateway.accountDeletions, 1);
      expect(gateway.signOuts, 0);
      expect(gateway.status, const SignedOut());
    });

    test('gives it up all the same when deleting it fails, as while the '
        'instance is out of reach: the device signs out, the account left '
        'to the pruning', () async {
      final gateway = FakeAuthGateway(status: anonymous)
        ..deletionError = Exception('Internal server error');

      await AuthRepository(
        gateway,
        MemorySignInAddresses(),
      ).endAnonymousSession();

      expect(gateway.accountDeletions, 1);
      expect(gateway.signOuts, 1);
      expect(gateway.status, const SignedOut());
    });
  });

  test('signing out only signs out on this device, deleting nothing', () async {
    final gateway = FakeAuthGateway();

    await AuthRepository(gateway, MemorySignInAddresses()).signOut();

    expect(gateway.signOuts, 1);
    expect(gateway.accountDeletions, 0);
  });

  test('deletes the account of whoever is signed in', () async {
    final gateway = FakeAuthGateway();

    await AuthRepository(gateway, MemorySignInAddresses()).deleteAccount();

    expect(gateway.accountDeletions, 1);
    expect(gateway.status, const SignedOut());
  });
}
