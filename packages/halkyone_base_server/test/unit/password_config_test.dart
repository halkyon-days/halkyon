import 'package:halkyone_base_server/base.dart';
import 'package:test/test.dart';

void main() {
  group("The instance's keys for password sign-in", () {
    final long = 'k' * passwordKeyMinLength;

    test('are read from the passwords, all three or none', () {
      final keys = passwordKeysFrom(
        {
          'totpKey': '${long}t',
          'recoveryCodeKey': '${long}r',
          'signInDecoyKey': '${long}d',
        }.get,
      );
      expect(keys, (
        totpKey: '${long}t',
        recoveryCodeKey: '${long}r',
        decoyKey: '${long}d',
      ));
      expect(passwordKeysFrom(<String, String>{}.get), isNull);
      expect(
        passwordKeysFrom({'totpKey': long, 'recoveryCodeKey': long}.get),
        isNull,
      );
    });

    test('count empty values as unset, as Compose passes them on', () {
      expect(
        passwordKeysFrom(
          {'totpKey': '', 'recoveryCodeKey': long, 'signInDecoyKey': long}.get,
        ),
        isNull,
      );
    });

    test('are refused when one is set but too short, so the server stops', () {
      for (final name in ['totpKey', 'recoveryCodeKey', 'signInDecoyKey']) {
        expect(
          () => passwordKeysFrom(
            {
              'totpKey': long,
              'recoveryCodeKey': long,
              'signInDecoyKey': long,
              name: 'k' * (passwordKeyMinLength - 1),
            }.get,
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains(name),
            ),
          ),
          reason: name,
        );
      }
      expect(
        () => passwordKeysFrom({'totpKey': 'short'}.get),
        throwsStateError,
      );
    });
  });
}

extension on Map<String, String> {
  String? get(String name) => this[name];
}
