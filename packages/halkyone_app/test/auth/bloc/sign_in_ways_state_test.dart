import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

void main() {
  test("what the sign-in ways' state logs never holds the address (the "
      'reading of the fixes)', () {
    const state = SignInWaysState(
      loaded: true,
      emailAddress: 'anna@example.org',
    );

    expect('$state', isNot(contains('anna')));
    expect('$state', contains('loaded'));
  });
}
