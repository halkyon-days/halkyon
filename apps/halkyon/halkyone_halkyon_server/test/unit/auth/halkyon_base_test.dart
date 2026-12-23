import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/auth/halkyon_base.dart';
import 'package:test/test.dart';

void main() {
  test("Learn's instances name the app `learn`, the only instances Learn's "
      'apps accept', () {
    expect(halkyonBase().app, 'halkyon');
  });

  group("Learn's part in the instance's accounts (ADR 0016)", () {
    test('is the register, telling the members the operator names', () {
      final accounts = halkyonAccounts(const {
        'INSTANCE_MEMBERS': 'http://todo:8082',
      });

      expect(accounts.members, [Uri.parse('http://todo:8082')]);
      expect(halkyonBase(accounts: accounts).accounts, same(accounts));
    });

    test('is the register with no members unless the operator names some', () {
      expect(halkyonAccounts(const {}).members, isEmpty);
      expect(halkyonBase().accounts, isA<HoldsRegister>());
    });

    test('is never a member: Explore searches the profiles in its own '
        'database', () {
      expect(
        () => halkyonAccounts(const {
          'ACCOUNT_REGISTER_URL': 'http://todo:8082',
        }),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('ACCOUNT_REGISTER_URL'),
          ),
        ),
      );
    });
  });
}
