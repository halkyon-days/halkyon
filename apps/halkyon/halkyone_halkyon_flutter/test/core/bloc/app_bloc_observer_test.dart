import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/core/bloc/app_bloc_observer.dart';

void main() {
  test('what the observer logs of the password sheets never holds an '
      "authenticator's secret, recovery codes or the address", () {
    final logged = <String>[];
    final observer = AppBlocObserver(
      write: (message, {required name}) => logged.add('$name: $message'),
    );
    const secret = 'JBSWY3DPEHPK3PXP';
    const codes = ['K7QX-M2PD', 'AAAA-0001'];
    const authenticator = AuthenticatorSetup(
      id: 'a1',
      uri: 'otpauth://totp/learn.halkyon.eu:anna?secret=$secret',
    );
    final cubit = SecurityStepCubit<List<String>>();
    addTearDown(cubit.close);

    observer
      ..onChange(
        cubit,
        const Change(
          currentState: PasswordSignInState(address: 'anna@example.org'),
          nextState: PasswordSignInState(
            step: PasswordSignInStep.recoveryCodes,
            address: 'anna@example.org',
            authenticator: authenticator,
            recoveryCodes: codes,
          ),
        ),
      )
      ..onChange(
        cubit,
        const Change(
          currentState: SecurityStepState<List<String>>(busy: true),
          nextState: SecurityStepState<List<String>>(result: codes),
        ),
      );

    expect(logged, hasLength(2));
    for (final line in logged) {
      for (final kept in [secret, ...codes, 'anna@example.org']) {
        expect(line, isNot(contains(kept)), reason: line);
      }
    }
  });
}
