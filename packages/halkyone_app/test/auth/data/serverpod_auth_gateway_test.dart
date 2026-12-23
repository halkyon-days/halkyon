import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// A session kept in memory, as no test reaches the system's storage.
final class _MemoryStorage() implements ClientAuthSuccessStorage {
  AuthSuccess? _session;

  @override
  Future<AuthSuccess?> get() async => _session;

  @override
  Future<void> set(AuthSuccess? data) async => _session = data;
}

/// An instance's halkyone_base as the network shows it: a sign-up makes
/// Ben, signed in with `ben-token`.
final class _Instance() {
  static final anonymous = UuidValue.withValidation(
    '0191f0c4-1111-7000-8000-000000000001',
  );
  static final ben = UuidValue.withValidation(
    '0191f0c4-2222-7000-8000-000000000002',
  );

  /// Each call, by its endpoint and method, with the session it carried.
  final calls = <({String call, String? session})>[];

  /// What each call sent, by its endpoint and method.
  final bodies = <String, String>{};

  /// Who may sign up, as the basics say.
  SignUpMode signUp = SignUpMode.open;

  /// Where the wait stands for the pass `ben-pass`, as `waiting.look` says.
  WaitingState waiting = WaitingState.waiting;

  /// Whether a sign-up waits for the operator: a pass in place of the
  /// session (Halkyon's ADR 0021, D31).
  bool signUpWaits = false;

  http.Client client() => MockClient((request) async {
    final call = request.url.path.substring(1);
    calls.add((call: call, session: request.headers['authorization']));
    bodies[call] = request.body;
    String sent(Object? body) => jsonEncode(body);
    return switch (call) {
      'halkyone_base.passwordSignIn/signUp' when signUpWaits => http.Response(
        sent({
          // As the instance names it: by its module.
          'className': 'halkyone_base.AccountWaitingException',
          'data': AccountWaitingException(
            pass: 'ben-pass',
            words: ['abandon', 'ability', 'able', 'about'],
            handle: 'ben',
            suspended: false,
          ).toJson(),
        }),
        400,
      ),
      'halkyone_base.passwordSignIn/signUp' => http.Response(
        sent(_session(ben, 'ben-token', identified: true)),
        200,
      ),
      'halkyone_base.instance/basics' => http.Response(
        sent(
          InstanceBasics(
            app: 'learn',
            emailSignIn: true,
            sourceCodeUrl: 'https://code.example.org/halkyon',
            minimumAppBuild: 1,
            signUp: signUp,
          ).toJson(),
        ),
        200,
      ),
      'halkyone_base.waiting/look' => http.Response(
        sent(waiting.toJson()),
        200,
      ),
      'halkyone_base.waiting/deleteAccount' => http.Response(
        sent(waiting == WaitingState.waiting),
        200,
      ),
      'halkyone_base.waiting/forget' => http.Response('null', 200),
      _ => http.Response('', 404),
    };
  });

  static Map<String, dynamic> _session(
    UuidValue person,
    String token, {
    required bool identified,
  }) => AuthSuccess(
    authStrategy: 'session',
    token: token,
    authUserId: person,
    scopeNames: {if (identified) 'identified'},
  ).toJson();
}

/// A setup for a sign-up as a test sends it: none of it is read.
PasswordSetup _setup() => PasswordSetup(
  salt: ByteData(16),
  costs: PasswordCosts(
    algorithm: 'argon2id13',
    opsLimit: 3,
    memLimit: 64 * 1024 * 1024,
  ),
  verifier: ByteData(384),
  encryptionPublicKey: ByteData(32),
  signingPublicKey: ByteData(32),
  passwordKeys: WrappedKeys(nonce: ByteData(24), cipherText: ByteData(112)),
  recoveryKeys: WrappedKeys(nonce: ByteData(24), cipherText: ByteData(112)),
  recoveryProofKey: ByteData(32),
);

void main() {
  late _Instance instance;
  late BaseClient app;
  late MemoryAccountWaitStore waits;
  late ServerpodAuthGateway gateway;

  setUp(() async {
    instance = _Instance();
    app =
        BaseClient(
            'https://learn.example.org/',
            httpClientOverride: instance.client(),
          )
          ..authSessionManager = FlutterAuthSessionManager(
            storage: _MemoryStorage(),
          );
    await app.auth.initialize();
    waits = MemoryAccountWaitStore();
    gateway = ServerpodAuthGateway(app, base: app.modules, waits: waits);
    addTearDown(() async {
      await gateway.dispose();
      app.close();
    });
  });

  test("tells who is signed in from the session it holds: an account's "
      "has its identity; one without is an anonymous account's, left from "
      'before they went (ADR 0020, D25)', () async {
    expect(gateway.status, const SignedOut());

    await app.auth.updateSignedInUser(
      AuthSuccess.fromJson(
        _Instance._session(_Instance.ben, 'ben-token', identified: true),
      ),
    );
    expect(
      gateway.status,
      SignedIn(authUserId: '${_Instance.ben}', isIdentified: true),
    );

    await app.auth.updateSignedInUser(
      AuthSuccess.fromJson(
        _Instance._session(
          _Instance.anonymous,
          'anonymous-token',
          identified: false,
        ),
      ),
    );
    expect(
      gateway.status,
      SignedIn(authUserId: '${_Instance.anonymous}', isIdentified: false),
    );
  });

  test('a session granted elsewhere (a sign-up with a password, signed '
      'out) takes its place', () async {
    final passwords = ServerpodPasswordGateway(
      app,
      base: app.modules,
      httpClient: instance.client,
    );

    final grant = await passwords.signUp(
      _setup(),
      request: '0191f0c4-3333-7000-8000-000000000003',
      code: 'K7QXM2PD',
      handle: 'ben',
    );
    await gateway.useSession(grant);

    expect(
      gateway.status,
      SignedIn(authUserId: '${_Instance.ben}', isIdentified: true),
    );
    final signUp = instance.calls.singleWhere(
      (call) => call.call == 'halkyone_base.passwordSignIn/signUp',
    );
    expect(signUp.session, isNull, reason: 'no session goes with it');
    expect(
      instance.calls.where(
        (call) => call.call == 'halkyone_base.account/delete',
      ),
      isEmpty,
    );
  });

  group("waiting for the operator (Halkyon's ADR 0021, D31)", () {
    const ben = AccountWait(
      pass: 'ben-pass',
      words: ['abandon', 'ability', 'able', 'about'],
      handle: 'ben',
    );

    test('a sign-up the instance lets wait hands the device a pass in '
        'place of a session', () async {
      instance.signUpWaits = true;
      final passwords = ServerpodPasswordGateway(
        app,
        base: app.modules,
        httpClient: instance.client,
      );

      await expectLater(
        passwords.signUp(
          _setup(),
          request: '0191f0c4-3333-7000-8000-000000000003',
          code: 'K7QXM2PD',
          handle: 'ben',
        ),
        throwsA(isA<AccountWaits>().having((w) => w.wait, 'wait', ben)),
      );
      expect(
        gateway.status,
        const SignedOut(),
        reason:
            'kept only by the '
            'repository, which hands it to the gateway',
      );
    });

    test('keeps the wait across starts, on the device alone, and tells it '
        'as the status until a session takes its place', () async {
      final changes = <AuthStatus>[];
      gateway.statusChanges.listen(changes.add);

      await gateway.wait(ben);

      expect(gateway.status, const Waiting(ben));
      expect(waits.kept, ben);
      final again = ServerpodAuthGateway(app, base: app.modules, waits: waits);
      addTearDown(again.dispose);
      expect(again.status, const SignedOut(), reason: 'not yet read');
      await again.initialize();
      expect(again.status, const Waiting(ben));

      await gateway.useSession(
        SessionGrant(
          '${_Instance.ben}',
          AuthSuccess.fromJson(
            _Instance._session(_Instance.ben, 'ben-token', identified: true),
          ),
        ),
      );
      expect(
        gateway.status,
        SignedIn(authUserId: '${_Instance.ben}', isIdentified: true),
      );
      expect(waits.kept, isNull);
      expect(changes.first, const Waiting(ben));
    });

    test('asks where the wait stands with the pass alone, and keeps what '
        'the instance says', () async {
      await gateway.wait(ben);

      expect(await gateway.lookWhileWaiting(), AccountWaitState.waiting);
      instance.waiting = WaitingState.suspended;
      expect(await gateway.lookWhileWaiting(), AccountWaitState.suspended);
      expect(gateway.status, Waiting(ben.standing(AccountWaitState.suspended)));
      instance.waiting = WaitingState.approved;
      expect(await gateway.lookWhileWaiting(), AccountWaitState.approved);
      expect(
        waits.kept,
        ben.standing(AccountWaitState.approved),
        reason:
            'the instance forgot the pass with that answer: the device '
            'remembers it was approved',
      );

      final look = instance.calls.lastWhere(
        (call) => call.call == 'halkyone_base.waiting/look',
      );
      expect(look.session, isNull);
      expect(jsonDecode(instance.bodies[look.call]!), {'pass': 'ben-pass'});
    });

    test('a pass the instance knows no more ends the wait', () async {
      await gateway.wait(ben);
      instance.waiting = WaitingState.unknown;

      expect(await gateway.lookWhileWaiting(), AccountWaitState.ended);
      expect(gateway.status, Waiting(ben.standing(AccountWaitState.ended)));
    });

    test('deletes a new account with its pass and stops waiting; a '
        'suspended one stays', () async {
      await gateway.wait(ben);
      instance.waiting = WaitingState.suspended;

      expect(await gateway.deleteWaitingAccount(), isFalse);
      expect(gateway.status, const Waiting(ben));

      instance.waiting = WaitingState.waiting;
      expect(await gateway.deleteWaitingAccount(), isTrue);
      expect(gateway.status, const SignedOut());
      expect(waits.kept, isNull);
    });

    test('stops waiting: the pass forgotten on the instance and here, but '
        'not asked of an instance that forgot it already', () async {
      await gateway.wait(ben);

      await gateway.stopWaiting();

      expect(gateway.status, const SignedOut());
      expect(waits.kept, isNull);
      expect(
        instance.calls.where((c) => c.call == 'halkyone_base.waiting/forget'),
        hasLength(1),
      );

      await gateway.wait(ben.standing(AccountWaitState.approved));
      await gateway.stopWaiting();
      expect(
        instance.calls.where((c) => c.call == 'halkyone_base.waiting/forget'),
        hasLength(1),
      );
    });

    test('says who may sign up, as the basics do', () async {
      expect(await gateway.signUps(), SignUps.open);
      instance.signUp = SignUpMode.approval;
      expect(await gateway.signUps(), SignUps.approval);
      instance.signUp = SignUpMode.closed;
      expect(await gateway.signUps(), SignUps.closed);
    });
  });
}
