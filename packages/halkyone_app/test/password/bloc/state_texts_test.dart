import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

/// What a debug build's bloc observer logs of every state must never hold a
/// secret: Equatable's own text lists every field.
void main() {
  const secret = 'JBSWY3DPEHPK3PXP';
  const authenticator = AuthenticatorSetup(
    id: 'a1',
    uri: 'otpauth://totp/learn.halkyon.eu:anna?secret=$secret&issuer=x',
  );
  const codes = ['K7QX-M2PD', 'AAAA-0001'];
  const address = 'anna@example.org';

  void expectNoSecret(Object state) {
    final text = '$state';
    for (final kept in [secret, ...codes, address]) {
      expect(text, isNot(contains(kept)), reason: text);
    }
  }

  test('no state of signing in, setting up, getting back in or the account '
      'section says a secret, a code or the address', () {
    expectNoSecret(authenticator);
    expectNoSecret(
      const PasswordSignInState(
        step: PasswordSignInStep.recoveryCodes,
        address: address,
        authenticator: authenticator,
        recoveryCodes: codes,
      ),
    );
    expectNoSecret(const AccountRecoveryState(address: address));
    expectNoSecret(
      const AddAuthenticatorState(
        step: AddAuthenticatorStep.recoveryCodes,
        setup: authenticator,
        recoveryCodes: codes,
      ),
    );
    expectNoSecret(const SecurityStepState<List<String>>(result: codes));
    expectNoSecret(
      const SecurityStepState<AuthenticatorSetup>(result: authenticator),
    );
  });

  test('they still say where they stand', () {
    expect(
      '${const PasswordSignInState(step: PasswordSignInStep.secondFactor, busy: true)}',
      contains('secondFactor'),
    );
    expect(
      '${const SecurityStepState<List<String>>(result: codes)}',
      contains('result'),
    );
  });
}
