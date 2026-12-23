import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/password_support.dart';
import '../test_tools/serverpod_test_tools.dart';

// The instance's operators named, taken back and listed on the host, by
// their address (`instance operator <address>`, ADR 0057, D4): the first
// operator of an instance that has none, without SQL.

void main() {
  withServerpod(
    'Operators on the host',
    // Operators change in transactions of their own, under a lock.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;

      /// Signed up, waiting for approval: the instance has no operator yet.
      late UuidValue olga;
      late UuidValue olgasLaptop;

      /// Identified, approved long ago; no operator.
      late UuidValue ben;

      Future<bool> operates(UuidValue person) async =>
          (await AuthUser.db.findById(
            session,
            person,
          ))!.scopeNames.contains(instanceOperator.name);

      Future<bool> waits(UuidValue person) async =>
          await WaitingAccount.db.count(
            session,
            where: (t) => t.authUserId.equals(person),
          ) >
          0;

      setUp(() async {
        useBase(sessionBuilder);
        session = sessionBuilder.build();
        await deleteAll(session);
        olga = await newPersonWithAddress(
          session,
          'olga@example.org',
          handle: 'Olga',
        );
        await WaitingAccount.db.insertRow(
          session,
          WaitingAccount(
            authUserId: olga,
            since: clock.now().toUtc(),
            words: 'apple river stone cloud',
          ),
        );
        olgasLaptop = await signInNewDevice(session, olga);
        ben = await newPersonWithAddress(
          session,
          'ben@example.org',
          handle: 'ben_k',
        );
      });

      tearDown(() => deleteAll(sessionBuilder.build()));

      group('naming one', () {
        test('approves a waiting account and names it operator, on the '
            'account and the sessions it has', () async {
          final said = await nameOperatorByAddress(session, 'olga@example.org');

          expect(said, 'olga@example.org: approved and named operator.');
          expect(await operates(olga), isTrue);
          expect(await waits(olga), isFalse);
          expect(
            (await ServerSideSession.db.findById(
              session,
              olgasLaptop,
            ))!.scopeNames,
            contains(instanceOperator.name),
          );
        });

        test('takes the address as people type it', () async {
          final said = await nameOperatorByAddress(
            session,
            '  Olga@Example.ORG ',
          );

          expect(said, 'olga@example.org: approved and named operator.');
          expect(await operates(olga), isTrue);
        });

        test('names an approved account without approving anything', () async {
          final said = await nameOperatorByAddress(session, 'ben@example.org');

          expect(said, 'ben@example.org: named operator.');
          expect(await operates(ben), isTrue);
          expect(await waits(olga), isTrue);
        });

        test('changes nothing a second time', () async {
          await nameOperatorByAddress(session, 'olga@example.org');

          final said = await nameOperatorByAddress(session, 'olga@example.org');

          expect(said, 'olga@example.org is operator already.');
          expect(await operates(olga), isTrue);
        });

        test('leaves everyone else as they are', () async {
          await nameOperatorByAddress(session, 'olga@example.org');

          expect(await operates(ben), isFalse);
        });

        test('is refused for an address nobody has, naming nobody', () async {
          await expectLater(
            nameOperatorByAddress(session, 'carla@example.org'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                'No account has the address carla@example.org.',
              ),
            ),
          );
          expect(await operates(olga), isFalse);
          expect(await operates(ben), isFalse);
        });

        test('is refused for what is no address', () async {
          await expectLater(
            nameOperatorByAddress(session, 'olga'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                'olga is no address.',
              ),
            ),
          );
        });

        test("is refused on a member of a register, whose accounts aren't "
            'its own', () async {
          useBase(
            sessionBuilder,
            accounts: MemberOfRegister(Uri.parse('https://halkyon.example')),
          );

          await expectLater(
            nameOperatorByAddress(session, 'olga@example.org'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                contains('ACCOUNT_REGISTER_URL'),
              ),
            ),
          );
          expect(await operates(olga), isFalse);
        });
      });

      group('taking one back', () {
        setUp(() async {
          await nameOperatorByAddress(session, 'olga@example.org');
          await nameOperatorByAddress(session, 'ben@example.org');
        });

        test('takes the role from the account and its sessions', () async {
          final said = await takeBackOperatorByAddress(
            session,
            'olga@example.org',
          );

          expect(said, 'olga@example.org is no operator any more.');
          expect(await operates(olga), isFalse);
          expect(
            (await ServerSideSession.db.findById(
              session,
              olgasLaptop,
            ))!.scopeNames,
            isNot(contains(instanceOperator.name)),
          );
          expect(await operates(ben), isTrue);
        });

        test('is refused for the last operator', () async {
          await takeBackOperatorByAddress(session, 'ben@example.org');

          await expectLater(
            takeBackOperatorByAddress(session, 'olga@example.org'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                'olga@example.org is the last operator: name another first.',
              ),
            ),
          );
          expect(await operates(olga), isTrue);
        });

        test('is refused for an account that is no operator', () async {
          await takeBackOperatorByAddress(session, 'ben@example.org');

          await expectLater(
            takeBackOperatorByAddress(session, 'ben@example.org'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                'ben@example.org is no operator.',
              ),
            ),
          );
        });

        test('is refused for an address nobody has', () async {
          await expectLater(
            takeBackOperatorByAddress(session, 'carla@example.org'),
            throwsA(isA<InstanceCommandRefused>()),
          );
          expect(await operates(olga), isTrue);
          expect(await operates(ben), isTrue);
        });
      });

      group('approving one waiting (22 Nov 2026: an operator who could not '
          'sign in could approve nobody)', () {
        test('approves the account, which signs in once more', () async {
          final said = await approveByAddress(session, ' Olga@Example.org');

          expect(said, 'olga@example.org: approved.');
          expect(await waits(olga), isFalse);
          expect(await operates(olga), isFalse);
        });

        test('is refused for an account that does not wait, changing '
            'nothing', () async {
          await expectLater(
            approveByAddress(session, 'ben@example.org'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                'ben@example.org is not waiting.',
              ),
            ),
          );
          expect(await waits(olga), isTrue);
        });

        test('is refused for an address nobody has', () async {
          await expectLater(
            approveByAddress(session, 'carla@example.org'),
            throwsA(
              isA<InstanceCommandRefused>().having(
                (e) => e.message,
                'message',
                'No account has the address carla@example.org.',
              ),
            ),
          );
          expect(await waits(olga), isTrue);
        });

        test("is refused on a member of a register, whose accounts aren't "
            'its own', () async {
          useBase(
            sessionBuilder,
            accounts: MemberOfRegister(Uri.parse('https://halkyon.example')),
          );

          await expectLater(
            approveByAddress(session, 'olga@example.org'),
            throwsA(isA<InstanceCommandRefused>()),
          );
          expect(await waits(olga), isTrue);
        });
      });

      group('listing those waiting', () {
        test('names each by handle with the four words its wait screen '
            'shows, to compare before approving', () async {
          expect(await waitingLines(session), [
            '@Olga  apple river stone cloud  $olga',
          ]);
        });

        test('says a suspended one is suspended', () async {
          final row = (await WaitingAccount.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(olga),
          ))!;
          await WaitingAccount.db.updateRow(
            session,
            row.copyWith(suspendedAt: clock.now().toUtc()),
          );

          expect(await waitingLines(session), [
            '@Olga  apple river stone cloud  $olga  (suspended)',
          ]);
        });

        test('says there is nobody waiting', () async {
          await approveByAddress(session, 'olga@example.org');

          expect(await waitingLines(session), ['Nobody is waiting.']);
        });
      });

      group('listing them', () {
        test('says there is none yet', () async {
          expect(await operatorLines(session), ['No operator yet.']);
        });

        test('names each by handle, with its account', () async {
          await nameOperatorByAddress(session, 'olga@example.org');
          await nameOperatorByAddress(session, 'ben@example.org');

          expect(await operatorLines(session), [
            '@ben_k  $ben',
            '@Olga  $olga',
          ]);
        });
      });
    },
  );
}
