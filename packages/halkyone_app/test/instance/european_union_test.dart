import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

void main() {
  test("the European Union's members are its 27 states, each by the code "
      "ISO gives it (Greece as GR, not the Union's own EL)", () {
    expect(europeanUnionMembers, {
      'AT', 'BE', 'BG', 'CY', 'CZ', 'DE', 'DK', 'EE', 'ES', 'FI', 'FR', //
      'GR', 'HR', 'HU', 'IE', 'IT', 'LT', 'LU', 'LV', 'MT', 'NL', 'PL', //
      'PT', 'RO', 'SE', 'SI', 'SK',
    });
    expect(europeanUnionMembers, hasLength(27));
  });
}
