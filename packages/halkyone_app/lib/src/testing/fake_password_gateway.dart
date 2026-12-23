import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_app/src/auth/data/auth_gateway.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:halkyone_app/src/auth/model/session_grant.dart';
import 'package:halkyone_app/src/auth/model/sign_ups.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/password_gateway.dart';
import 'package:halkyone_app/src/password/data/proof_digests.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_passkey.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/testing/fake_account_crypto.dart';
import 'package:halkyone_app/src/testing/fake_auth_gateway.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;

/// The code every authenticator of [FakePasswordGateway] shows.
const fakeTotpCode = '123456';

/// How long its resets wait, as the instance's do.
const fakeResetDelay = Duration(hours: 72);

/// An account of [FakePasswordGateway].
final class FakePasswordAccount(
  /// The person's ID.
  final String person,

  /// The address, in lower case.
  final String address,
) {
  /// The password, as [FakeAccountCrypto]'s verifier holds it; null for
  /// none.
  String? password;
  protocol.WrappedKeys? passwordKeys;
  protocol.WrappedKeys? recoveryKeys;

  /// The public half of the recovery phrase's proof key.
  ByteData? recoveryProofKey;
  ByteData encryptionPublicKey = ByteData(32);
  ByteData signingPublicKey = ByteData(32);
  final authenticators = <AccountAuthenticator>[];
  final recoveryCodes = <String>[];

  /// The passkeys, by credential ID, with the keys wrapped for each.
  final passkeys =
      <String, ({AccountPasskey passkey, protocol.WrappedKeys keys})>{};

  /// When a reset of the authenticators, or of the account, takes effect.
  DateTime? authenticatorReset;
  DateTime? accountReset;

  /// Until when no code is taken, after too many wrong ones in a row.
  DateTime? codesWaitUntil;

  /// When a session of the account was last ended for its wrong proofs:
  /// the owner's warning, until dismissed or a new password.
  DateTime? sessionEndedForProofsAt;

  bool get finished => authenticators.any((each) => each.confirmed);
}

/// A [PasswordGateway] without a server, as an instance's register behaves
/// in what an app sees (ADR 0017): accounts by address ([accounts]), codes
/// by mail `CODE-1`, `CODE-2`, … ([mailed]), every authenticator showing
/// [fakeTotpCode], ten recovery codes `AAAA-0001` … per account, and
/// passwords proved by [FakeAccountCrypto]'s answers. The signed-in person
/// is [_auth]'s. [failing] makes every call fail as without a connection.
class FakePasswordGateway(final AuthGateway _auth) implements PasswordGateway {
  @override
  String get instanceUrl => 'https://halkyon.example/';

  /// Whether the instance offers password sign-in.
  bool offered = true;

  /// The accounts, by address in lower case.
  final accounts = <String, FakePasswordAccount>{};

  /// People's handles, by ID (ADR 0020, D5): signing up gives one, as does
  /// a first password where the person has none (D28).
  final handles = <String, String>{};

  /// The handles checked, in order.
  final handlesChecked = <String>[];

  /// Who waits for the instance's operator (Halkyon's ADR 0021, D31),
  /// by ID: signing in or up gives them their wait, no session. A sign-up
  /// waits where new accounts need approval (`fakeSignUpsOf`).
  final accountWaits = <String, AccountWait>{};

  /// The codes mailed, in order.
  final mailed =
      <
        ({
          String address,
          String language,
          MailCodePurpose purpose,
          String code,
        })
      >[];

  /// The calls made, by name, in order.
  final calls = <String>[];

  /// The address and language the last sign-in's second step named, for
  /// telling its owner should codes come to wait.
  ({String? address, String? language})? lastCompletedFor;

  /// Thrown by every call while set.
  PasswordFailed? failing;

  /// Whether its M2 proves it holds the password's verifier; false as an
  /// impostor's.
  bool provesPassword = true;

  var _people = 0;
  var _sessions = 0;
  var _authenticators = 0;

  /// The [n]th authenticator's ID: a UUID, as the register's are.
  static String _authenticatorId(int n) =>
      '00000000-0000-7000-8000-${n.toRadixString(16).padLeft(12, '0')}';
  final _challenges = <String, String>{};
  final _keyProofs = <String, String>{};

  /// The account of [person].
  FakePasswordAccount accountOf(String person) =>
      accounts.values.firstWhere((each) => each.person == person);

  /// An account at [address] with [password] (an authenticator confirmed
  /// unless [finished] is false), as [crypto] wraps its keys: one that
  /// signed up before the test.
  FakePasswordAccount addAccount(
    String address, {
    required String password,
    required FakeAccountCrypto crypto,
    bool finished = true,
    String phrase = fakePhraseForTests,
  }) {
    final account = FakePasswordAccount(_newPerson(), address.toLowerCase());
    final keys = crypto.keysNumbered(200 + accounts.length);
    account
      ..password = password
      ..passwordKeys = FakeAccountCrypto.wrap(password, keys)
      ..recoveryKeys = FakeAccountCrypto.wrap(phrase, keys)
      ..recoveryProofKey = FakeAccountCrypto.proofKeyOf(phrase)
      ..encryptionPublicKey = ByteData.sublistView(keys.encryptionPublicKey)
      ..signingPublicKey = ByteData.sublistView(keys.signingPublicKey);
    if (finished) {
      account.authenticators.add(
        AccountAuthenticator(
          id: _authenticatorId(++_authenticators),
          name: 'Phone',
          confirmed: true,
          addedAt: clock.now(),
        ),
      );
      account.recoveryCodes.addAll(_newRecoveryCodes());
    }
    accounts[account.address] = account;
    return account;
  }

  /// An account at [address] without a password yet, as codes by mail
  /// left accounts (ADR 0017), [person]'s or a new person's: its first
  /// password takes a code mailed there.
  FakePasswordAccount addAddressOnly(String address, {String? person}) {
    final account = FakePasswordAccount(
      person ?? _newPerson(),
      address.toLowerCase(),
    );
    accounts[account.address] = account;
    return account;
  }

  /// The last code mailed to [address].
  String codeFor(String address) =>
      mailed.lastWhere((mail) => mail.address == address.toLowerCase()).code;

  String _newPerson() =>
      '00000000-0000-4000-8000-${(++_people).toString().padLeft(12, '0')}';

  List<String> _newRecoveryCodes() => [
    for (var i = 1; i <= 10; i++) 'AAAA-${i.toString().padLeft(4, '0')}',
  ];

  Future<T> _call<T>(String name, T Function() answer) async {
    calls.add(name);
    if (failing case final failure?) {
      throw failure;
    }
    return answer();
  }

  /// The address [request] was mailed to, for its [code]; refused as the
  /// instance refuses a wrong or old code.
  /// The address a [code] for [request] proves, asked for [purpose]: one
  /// asked for anything else proves nothing, as the instance takes it.
  String _proven(String? request, String? code, MailCodePurpose purpose) {
    final number = int.tryParse(request?.replaceFirst('request-', '') ?? '');
    if (number == null ||
        number > mailed.length ||
        mailed[number - 1].purpose != purpose) {
      throw const PasswordFailed(PasswordProblem.mailCodeExpired);
    }
    final mail = mailed[number - 1];
    if (mail.code != code?.trim().toUpperCase()) {
      throw const PasswordFailed(PasswordProblem.wrongMailCode);
    }
    return mail.address;
  }

  /// Why [handle] can't be someone's first, by the module's own rule
  /// (`isHandle`), as the instance says; null where it can.
  HandleProblem? _handleProblem(String handle) {
    if (!RegExp(r'^[A-Za-z0-9_]{1,30}$').hasMatch(handle)) {
      return HandleProblem.invalid;
    }
    if (handle.toLowerCase() == 'admin') {
      return HandleProblem.reserved;
    }
    if (handles.values.any(
      (each) => each.toLowerCase() == handle.toLowerCase(),
    )) {
      return HandleProblem.taken;
    }
    return null;
  }

  /// Refuses [handle] as the instance refuses a first one: missing where
  /// [person] has none, given where they have one, or one [_handleProblem]
  /// names.
  void _refuseHandle(String? person, String? handle) {
    if (person != null && handles.containsKey(person) == (handle != null)) {
      throw const PasswordFailed(PasswordProblem.handleInvalid);
    }
    if (handle != null) {
      if (_handleProblem(handle) case final problem?) {
        throw PasswordFailed(switch (problem) {
          HandleProblem.invalid => PasswordProblem.handleInvalid,
          HandleProblem.reserved => PasswordProblem.handleReserved,
          HandleProblem.taken => PasswordProblem.handleTaken,
          HandleProblem.tooManyChecks => PasswordProblem.tooManyHandleChecks,
        });
      }
    }
  }

  String _signedIn() => switch (_auth.status) {
    SignedIn(:final authUserId) => authUserId,
    SignedOut() ||
    Waiting() => throw const PasswordFailed(PasswordProblem.failed),
  };

  FakePasswordAccount? _accountOfPerson(String person) =>
      accounts.values.where((each) => each.person == person).firstOrNull;

  /// A session for [person]; none but their wait while they wait for the
  /// operator ([accountWaits]).
  SessionGrant _grant(String person) {
    if (accountWaits[person] case final wait?) {
      throw AccountWaits(wait);
    }
    return SessionGrant(person, 'session-${++_sessions}');
  }

  @override
  Future<bool> offers() => _call('offers', () => offered);

  @override
  Future<String> sendCode(
    String address, {
    required String language,
    required MailCodePurpose purpose,
  }) => _call('sendCode', () {
    final to = address.trim().toLowerCase();
    if (!to.contains('@')) {
      throw const PasswordFailed(PasswordProblem.notAnAddress);
    }
    mailed.add((
      address: to,
      language: language,
      purpose: purpose,
      code: 'CODE-${mailed.length + 1}',
    ));
    return 'request-${mailed.length}';
  });

  protocol.PasswordChallenge _challengeFor(String address) {
    final id = protocol.UuidValue.fromString(
      '00000000-0000-4000-9000-${(_challenges.length + 1).toString().padLeft(12, '0')}',
    );
    _challenges[id.uuid] = address.toLowerCase();
    return protocol.PasswordChallenge(
      challenge: id,
      salt: ByteData(16),
      costs: protocol.PasswordCosts(
        algorithm: 'argon2id13',
        opsLimit: 3,
        memLimit: 64 * 1024 * 1024,
      ),
      serverValue: ByteData(384),
    );
  }

  @override
  Future<protocol.PasswordChallenge> begin(String address) =>
      _call('begin', () => _challengeFor(address));

  /// The account [challenge] (taken) and [answer] prove the password of,
  /// the answer made for [purpose] with the [digest] of what it sets
  /// ([FakeAccountCrypto.bindingOf], as the register works them out from
  /// the call); refused alike for none.
  FakePasswordAccount _proved(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    srp.PasswordProofPurpose purpose = srp.PasswordProofPurpose.signIn,
    List<int> digest = const [],
  }) {
    final address = _challenges.remove(challenge.challenge.uuid);
    if (address == null) {
      throw const PasswordFailed(PasswordProblem.challengeExpired);
    }
    final account = accounts[address];
    final typed = utf8.decode(Uint8List.sublistView(answer.clientProof));
    if (account?.password == null ||
        account!.password != typed ||
        !FakeAccountCrypto.binds(answer, purpose: purpose, digest: digest)) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    return account;
  }

  /// Whether the second factor signs [account] in, and whether an
  /// authenticator must be set up then.
  bool _secondFactor(
    FakePasswordAccount account, {
    String? totpCode,
    String? recoveryCode,
  }) {
    final now = clock.now();
    final resetDue =
        account.authenticatorReset != null &&
        !account.authenticatorReset!.isAfter(now);
    if (!account.finished) {
      if (resetDue) {
        return true;
      }
      throw const PasswordFailed(PasswordProblem.setupIncomplete);
    }
    final waitUntil = account.codesWaitUntil;
    if (waitUntil != null &&
        waitUntil.isAfter(now) &&
        ((totpCode ?? '').isNotEmpty || (recoveryCode ?? '').isNotEmpty)) {
      throw PasswordFailed(PasswordProblem.codesWait, takesEffectAt: waitUntil);
    }
    if (totpCode != null && totpCode.isNotEmpty) {
      if (totpCode == fakeTotpCode) {
        account
          ..authenticatorReset = null
          ..accountReset = null;
        return false;
      }
    } else if (recoveryCode != null && recoveryCode.isNotEmpty) {
      if (account.recoveryCodes.remove(recoveryCode.trim().toUpperCase())) {
        account
          ..authenticatorReset = null
          ..accountReset = null;
        return false;
      }
    } else if (resetDue) {
      account
        ..authenticators.clear()
        ..recoveryCodes.clear();
      return true;
    } else if (account.authenticatorReset case final at?) {
      throw PasswordFailed(PasswordProblem.notDue, takesEffectAt: at);
    }
    throw const PasswordFailed(PasswordProblem.wrongCredentials);
  }

  @override
  Future<PasswordSignedIn> complete(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
    required String address,
    required String language,
  }) => _call('complete', () {
    lastCompletedFor = (address: address, language: language);
    final account = _proved(challenge, answer);
    // The address begun with, checked before any code.
    _requireAddress(account, address);
    final bool needsAuthenticator;
    if (request != null && code != null && !account.finished) {
      if (_proven(request, code, MailCodePurpose.finishSetup) !=
          account.address) {
        throw const PasswordFailed(PasswordProblem.wrongCredentials);
      }
      account.accountReset = null;
      needsAuthenticator = true;
    } else {
      needsAuthenticator = _secondFactor(
        account,
        totpCode: totpCode,
        recoveryCode: recoveryCode,
      );
    }
    final grant = _grant(account.person);
    return PasswordSignedIn(
      grant: grant,
      answer: protocol.PasswordSignedIn(
        serverProof: ByteData.sublistView(
          utf8.encode(provesPassword ? 'M2' : 'not M2'),
        ),
        encryptionPublicKey: account.encryptionPublicKey,
        signingPublicKey: account.signingPublicKey,
        passwordKeys: account.passwordKeys!,
        needsAuthenticator: needsAuthenticator,
        sessionEndedForProofsAt: account.sessionEndedForProofsAt,
        authStrategy: 'session',
        token: grant.session as String,
        authUserId: protocol.UuidValue.fromString(account.person),
        scopeNames: {'identified'},
      ),
    );
  });

  /// Refused as the register refuses [address] when it isn't [account]'s:
  /// before any code is checked.
  void _requireAddress(FakePasswordAccount account, String address) {
    if (address.trim().toLowerCase() != account.address) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
  }

  void _setUp(FakePasswordAccount account, protocol.PasswordSetup setup) {
    account
      ..password = utf8.decode(Uint8List.sublistView(setup.verifier))
      ..passwordKeys = setup.passwordKeys
      ..recoveryKeys = setup.recoveryKeys
      ..recoveryProofKey = setup.recoveryProofKey
      ..encryptionPublicKey = setup.encryptionPublicKey
      ..signingPublicKey = setup.signingPublicKey;
  }

  @override
  Future<HandleProblem?> checkSignUpHandle({
    required String request,
    required String handle,
  }) => _call('checkSignUpHandle', () {
    final number = int.tryParse(request.replaceFirst('request-', ''));
    if (number == null ||
        number > mailed.length ||
        mailed[number - 1].purpose != MailCodePurpose.signUp) {
      throw const PasswordFailed(PasswordProblem.mailCodeExpired);
    }
    handlesChecked.add(handle);
    return _handleProblem(handle);
  });

  @override
  Future<HandleProblem?> checkHandle(String handle) => _call('checkHandle', () {
    _signedIn();
    handlesChecked.add(handle);
    return _handleProblem(handle);
  });

  @override
  Future<SessionGrant> signUp(
    protocol.PasswordSetup setup, {
    required String request,
    required String code,
    required String handle,
  }) => _call('signUp', () {
    // Before the code is used, as the instance checks it.
    _refuseHandle(null, handle);
    final address = _proven(request, code, MailCodePurpose.signUp);
    final before = accounts[address];
    if (before?.password != null) {
      throw const PasswordFailed(PasswordProblem.passwordExists);
    }
    // Only once the code proved the address, as the instance refuses it; an
    // account of before (an address, no password) takes its password.
    final signUps = before == null ? fakeSignUpsOf(_auth) : SignUps.open;
    if (signUps == SignUps.closed) {
      throw const PasswordFailed(PasswordProblem.signUpsClosed);
    }
    final account = before ?? FakePasswordAccount(_newPerson(), address);
    accounts[address] = account;
    if (signUps == SignUps.approval) {
      accountWaits[account.person] = fakeWaitOf(account.person, handle: handle);
    }
    _setUp(account, setup);
    handles.putIfAbsent(account.person, () => handle);
    return _grant(account.person);
  });

  @override
  Future<void> setPassword(
    protocol.PasswordSetup setup, {
    String? request,
    String? code,
    String? handle,
  }) => _call('setPassword', () {
    final person = _signedIn();
    final account = _accountOfPerson(person);
    // A session alone sets none: their own address proves them (the
    // fourth reading), and a person without one has nothing to prove (ADR
    // 0020, D36).
    if (account == null || request == null || code == null) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    // Before any code is used, as the instance checks it (ADR 0020, D28).
    _refuseHandle(person, handle);
    final address = _proven(request, code, MailCodePurpose.firstPassword);
    if (address != account.address) {
      throw const PasswordFailed(PasswordProblem.otherAddressLinked);
    }
    if (account.password != null && account.finished) {
      throw const PasswordFailed(PasswordProblem.passwordExists);
    }
    _setUp(account, setup);
    if (handle != null) {
      handles[person] = handle;
    }
  });

  FakePasswordAccount _accountAs(SessionGrant? grant, {String? waiting}) {
    if (waiting != null) {
      return _accountWaiting(waiting);
    }
    final person = grant?.authUserId ?? _signedIn();
    return _accountOfPerson(person) ??
        (throw const PasswordFailed(PasswordProblem.noPassword));
  }

  /// The new account [pass] waits with, while it may set up its first
  /// authenticator; refused as the instance refuses (a pass unknown, a
  /// suspended account, one with an authenticator confirmed).
  FakePasswordAccount _accountWaiting(String pass) {
    for (final MapEntry(key: person, value: wait) in accountWaits.entries) {
      if (wait.pass != pass) {
        continue;
      }
      final account = _accountOfPerson(person);
      if (account == null ||
          wait.state == AccountWaitState.suspended ||
          account.finished) {
        break;
      }
      return account;
    }
    throw const PasswordFailed(PasswordProblem.sessionEnded);
  }

  @override
  Future<AuthenticatorSetup> enrol({
    required String name,
    required String label,
    SessionGrant? as,
    String? waiting,
  }) => _call('enrol', () {
    final account = _accountAs(as, waiting: waiting);
    final id = _authenticatorId(++_authenticators);
    account.authenticators.add(
      AccountAuthenticator(
        id: id,
        name: name,
        confirmed: false,
        addedAt: clock.now(),
      ),
    );
    return AuthenticatorSetup(
      id: id,
      uri:
          'otpauth://totp/Test:${Uri.encodeComponent(label)}'
          '?secret=JBSWY3DPEHPK3PXP&issuer=Test',
    );
  });

  @override
  Future<List<String>> confirm(
    String id,
    String code, {
    OwnerAnswer? owner,
    SessionGrant? as,
    String? waiting,
  }) => _call('confirm', () {
    final account = _accountAs(as, waiting: waiting);
    final index = account.authenticators.indexWhere((each) => each.id == id);
    if (index < 0 || account.authenticators[index].confirmed) {
      throw const PasswordFailed(PasswordProblem.unknownAuthenticator);
    }
    if (code != fakeTotpCode) {
      throw const PasswordFailed(PasswordProblem.wrongCode);
    }
    final first = !account.finished;
    if (owner == null) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    if (!first) {
      _ownerProved(
        owner,
        purpose: srp.PasswordProofPurpose.addAuthenticator,
        digest: authenticatorDigestOf(id),
      );
    } else {
      // The first takes the password alone (the fourth reading).
      final proved = _proved(
        owner.challenge,
        owner.answer,
        purpose: srp.PasswordProofPurpose.firstAuthenticator,
        digest: authenticatorDigestOf(id),
      );
      if (proved.person != account.person) {
        throw const PasswordFailed(PasswordProblem.wrongCredentials);
      }
      if ((owner.totpCode ?? '').isNotEmpty ||
          (owner.recoveryCode ?? '').isNotEmpty) {
        throw const PasswordFailed(PasswordProblem.invalidSetup);
      }
    }
    final added = account.authenticators[index];
    account.authenticators[index] = AccountAuthenticator(
      id: added.id,
      name: added.name,
      confirmed: true,
      addedAt: added.addedAt,
    );
    account.authenticatorReset = null;
    if (!first) {
      return const <String>[];
    }
    account.recoveryCodes
      ..clear()
      ..addAll(_newRecoveryCodes());
    return [...account.recoveryCodes];
  });

  @override
  Future<List<AccountAuthenticator>> authenticators() =>
      _call('authenticators', () => [..._accountAs(null).authenticators]);

  @override
  Future<void> remove(String id, {OwnerAnswer? owner}) => _call('remove', () {
    final account = _accountAs(null);
    final authenticator = account.authenticators
        .where((each) => each.id == id)
        .firstOrNull;
    if (authenticator == null) {
      throw const PasswordFailed(PasswordProblem.unknownAuthenticator);
    }
    if (authenticator.confirmed) {
      if (account.authenticators.where((each) => each.confirmed).length < 2) {
        throw const PasswordFailed(PasswordProblem.lastAuthenticator);
      }
      if (owner == null) {
        throw const PasswordFailed(PasswordProblem.wrongCredentials);
      }
      _ownerProved(
        owner,
        purpose: srp.PasswordProofPurpose.removeAuthenticator,
        digest: authenticatorDigestOf(id),
      );
    } else if (owner != null) {
      throw const PasswordFailed(PasswordProblem.invalidSetup);
    }
    account.authenticators.remove(authenticator);
  });

  @override
  Future<List<String>> newRecoveryCodes(OwnerAnswer owner) => _call(
    'newRecoveryCodes',
    () {
      final account = _ownerProved(
        owner,
        purpose: srp.PasswordProofPurpose.newRecoveryCodes,
      );
      account.recoveryCodes
        ..clear()
        ..addAll([
          for (var i = 1; i <= 10; i++) 'BBBB-${i.toString().padLeft(4, '0')}',
        ]);
      return [...account.recoveryCodes];
    },
  );

  /// The passkey ceremonies begun, for whom (null: a sign-in).
  final _ceremonies = <String, String?>{};
  var _passkeys = 0;

  protocol.PasskeyOptions _beginCeremony(String? person) {
    final id = _authenticatorId(0x1000 + _ceremonies.length);
    _ceremonies[id] = person;
    return protocol.PasskeyOptions(
      ceremony: protocol.UuidValue.fromString(id),
      options: jsonEncode({
        'challenge': base64Url.encode(utf8.encode(id)).replaceAll('=', ''),
        if (person == null)
          'rpId': 'halkyon.example'
        else ...{
          'rp': {'id': 'halkyon.example', 'name': 'Halkyon'},
          'user': {
            'id': base64Url.encode(utf8.encode(person)).replaceAll('=', ''),
          },
        },
        'extensions': {
          'prf': {
            'eval': {'first': 'c2FsdA'},
          },
        },
      }),
    );
  }

  /// The credential [response] names, once [ceremony] is taken for [person].
  String _answered(String ceremony, String response, String? person) {
    final answer = jsonDecode(response) as Map<String, Object?>;
    if (((answer['clientExtensionResults'] as Map?)?['prf']
            as Map?)?['results'] !=
        null) {
      throw const PasswordFailed(PasswordProblem.invalidSetup);
    }
    if (!_ceremonies.containsKey(ceremony) || _ceremonies[ceremony] != person) {
      throw const PasswordFailed(PasswordProblem.challengeExpired);
    }
    _ceremonies.remove(ceremony);
    return answer['rawId']! as String;
  }

  @override
  Future<protocol.PasskeyOptions> beginPasskeySignIn() =>
      _call('beginPasskeySignIn', () => _beginCeremony(null));

  @override
  Future<PasskeySignedIn> completePasskeySignIn(
    String ceremony,
    String response,
  ) => _call('completePasskeySignIn', () {
    final id = _answered(ceremony, response, null);
    final account = accounts.values
        .where((each) => each.passkeys.containsKey(id))
        .firstOrNull;
    if (account == null) {
      throw const PasswordFailed(PasswordProblem.passkeyRefused);
    }
    final grant = _grant(account.person);
    return PasskeySignedIn(
      grant: grant,
      answer: protocol.PasskeySignedIn(
        credentialId: id,
        encryptionPublicKey: account.encryptionPublicKey,
        signingPublicKey: account.signingPublicKey,
        passkeyKeys: account.passkeys[id]!.keys,
        needsAuthenticator: !account.finished,
        sessionEndedForProofsAt: account.sessionEndedForProofsAt,
        authStrategy: 'session',
        token: 'token',
        authUserId: protocol.UuidValue.fromString(account.person),
        scopeNames: const {},
      ),
    );
  });

  @override
  Future<protocol.PasskeyOptions> beginPasskey() =>
      _call('beginPasskey', () => _beginCeremony(_signedIn()));

  @override
  Future<void> addPasskey(
    OwnerAnswer owner, {
    required String ceremony,
    required String response,
    required protocol.WrappedKeys keys,
  }) => _call('addPasskey', () {
    final account = _ownerProved(
      owner,
      purpose: srp.PasswordProofPurpose.addPasskey,
      digest: passkeyDigestOf(ceremony, response, keys),
    );
    final id = _answered(ceremony, response, account.person);
    account.passkeys[id] = (
      passkey: AccountPasskey(
        id: _authenticatorId(0x2000 + ++_passkeys),
        provider: 'Proton Pass',
        host: 'halkyon.example',
        addedAt: clock.now(),
      ),
      keys: keys,
    );
  });

  @override
  Future<List<AccountPasskey>> passkeys() => _call(
    'passkeys',
    () => [
      for (final (:passkey, keys: _) in _accountAs(
        null,
      ).passkeys.values.toList().reversed)
        passkey,
    ],
  );

  @override
  Future<void> removePasskey(String id, OwnerAnswer owner) => _call(
    'removePasskey',
    () => _ownerProved(
      owner,
      purpose: srp.PasswordProofPurpose.removePasskey,
      digest: passkeyRemovalDigestOf(id),
    ).passkeys.removeWhere((_, kept) => kept.passkey.id == id),
  );

  @override
  Future<void> callOffResets(OwnerAnswer owner) => _call(
    'callOffResets',
    () => _ownerProved(
      owner,
      purpose: srp.PasswordProofPurpose.callOffResets,
    ),
  );

  @override
  Future<PasswordWays> ways() => _call('ways', () {
    final person = _signedIn();
    final account = _accountOfPerson(person);
    return (
      email: account != null,
      password: account?.password != null,
      handle: handles.containsKey(person),
      authenticator: account?.finished ?? false,
      secondFactorWorks:
          (account?.finished ?? false) &&
          (account?.authenticatorReset?.isAfter(clock.now()) ?? true),
      sessionEndedForProofsAt: account?.sessionEndedForProofsAt,
      // Not carried out: one of its authenticators still confirmed.
      authenticatorResetAt: (account?.finished ?? false)
          ? account?.authenticatorReset
          : null,
      accountResetAt: account?.accountReset,
    );
  });

  @override
  Future<void> dismissSessionEndedWarning({SessionGrant? as}) =>
      _call('dismissSessionEndedWarning', () {
        _accountAs(as).sessionEndedForProofsAt = null;
      });

  @override
  Future<protocol.PasswordChallenge> beginChange({
    SessionGrant? as,
    String? waiting,
  }) => _call('beginChange', () {
    final account = _accountAs(as, waiting: waiting);
    if (account.password == null) {
      throw const PasswordFailed(PasswordProblem.noPassword);
    }
    return _challengeFor(account.address);
  });

  @override
  Future<void> deleteAccount(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
  }) async {
    final account = await _call('deleteAccount', () {
      final proved = _proved(
        challenge,
        answer,
        purpose: srp.PasswordProofPurpose.deleteAccount,
      );
      if (proved.person != _signedIn()) {
        throw const PasswordFailed(PasswordProblem.wrongCredentials);
      }
      if ((totpCode ?? '').isNotEmpty || (recoveryCode ?? '').isNotEmpty) {
        return _ownerCoded(proved, totpCode, recoveryCode);
      }
      // No second factor works: the password and a code by mail asked for
      // deleting, as the register takes them.
      final works =
          proved.finished &&
          (proved.authenticatorReset?.isAfter(clock.now()) ?? true);
      if (works ||
          request == null ||
          (code ?? '').trim().isEmpty ||
          _proven(request, code, MailCodePurpose.deletion) != proved.address) {
        throw const PasswordFailed(PasswordProblem.wrongCredentials);
      }
      return proved;
    });
    accounts.remove(account.address);
    await _auth.deleteAccount();
  }

  @override
  Future<void> change(
    OwnerAnswer owner, {
    required protocol.NewPassword password,
  }) => _call('change', () {
    _ownerProved(
        owner,
        purpose: srp.PasswordProofPurpose.newPassword,
        digest: newPasswordDigestOf(password),
      )
      ..password = utf8.decode(Uint8List.sublistView(password.verifier))
      ..passwordKeys = password.passwordKeys
      ..codesWaitUntil = null
      ..sessionEndedForProofsAt = null;
  });

  /// The signed-in person's account, once the [owner]'s proof proved its
  /// password, made for [purpose] with the [digest] of what it sets, and a
  /// code came: refused as the register refuses a change.
  FakePasswordAccount _ownerProved(
    OwnerAnswer owner, {
    required srp.PasswordProofPurpose purpose,
    List<int> digest = const [],
  }) => _ownerCoded(
    _proved(owner.challenge, owner.answer, purpose: purpose, digest: digest),
    owner.totpCode,
    owner.recoveryCode,
  );

  /// [account], whose password proved right, once it is the signed-in
  /// person's and a code from it came: refused as the register refuses a
  /// change. Never held back by the account's waits, as the register's
  /// signed-in proofs aren't.
  FakePasswordAccount _ownerCoded(
    FakePasswordAccount account,
    String? totpCode,
    String? recoveryCode,
  ) {
    if (account.person != _signedIn()) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    if (!account.finished) {
      throw const PasswordFailed(PasswordProblem.setupIncomplete);
    }
    final totp = totpCode?.trim() ?? '';
    final recovery = recoveryCode?.trim().toUpperCase() ?? '';
    if (totp.isNotEmpty
        ? totp != fakeTotpCode
        : !account.recoveryCodes.remove(recovery)) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    account
      ..authenticatorReset = null
      ..accountReset = null;
    return account;
  }

  @override
  Future<void> setRecoveryKeys(
    OwnerAnswer owner, {
    required protocol.WrappedKeys keys,
    required ByteData proofKey,
  }) => _call('setRecoveryKeys', () {
    _ownerProved(
        owner,
        purpose: srp.PasswordProofPurpose.newPhrase,
        digest: newPhraseDigestOf(keys, proofKey),
      )
      ..recoveryKeys = keys
      ..recoveryProofKey = proofKey;
  });

  @override
  Future<DateTime> resetAuthenticator(
    protocol.PasswordChallenge challenge,
    SrpAnswer answer, {
    required String address,
    required String language,
    String? request,
    String? code,
    protocol.KeyProofChallenge? keyChallenge,
    ByteData? signature,
  }) => _call('resetAuthenticator', () {
    final account = _proved(
      challenge,
      answer,
      purpose: srp.PasswordProofPurpose.authenticatorReset,
    );
    if (request != null && code != null) {
      if (_proven(request, code, MailCodePurpose.authenticatorReset) !=
          account.address) {
        throw const PasswordFailed(PasswordProblem.wrongCredentials);
      }
    } else if (keyChallenge == null ||
        signature == null ||
        accounts[_keyProofs.remove(keyChallenge.challenge.uuid)] != account ||
        !FakeAccountCrypto.proves(signature, account.recoveryProofKey)) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    return account.authenticatorReset ??= clock.now().add(fakeResetDelay);
  });

  @override
  Future<protocol.KeyProofChallenge> beginKeyProof(
    String address,
  ) => _call('beginKeyProof', () {
    final typed = address.trim().toLowerCase();
    final account = accounts[typed];
    final id = protocol.UuidValue.fromString(
      '00000000-0000-4000-a000-${(_keyProofs.length + 1).toString().padLeft(12, '0')}',
    );
    _keyProofs[id.uuid] = typed;
    return protocol.KeyProofChallenge(
      challenge: id,
      nonce: ByteData(32),
      encryptionPublicKey: account?.encryptionPublicKey ?? ByteData(32),
      signingPublicKey: account?.signingPublicKey ?? ByteData(32),
      recoveryKeys:
          account?.recoveryKeys ??
          protocol.WrappedKeys(
            nonce: ByteData(24),
            cipherText: ByteData.sublistView(
              utf8.encode(jsonEncode({'opener': '(a decoy)'})),
            ),
          ),
    );
  });

  @override
  Future<SessionGrant> resetPassword(
    protocol.KeyProofChallenge challenge,
    ByteData signature, {
    required protocol.NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String address,
    required String language,
  }) => _call('resetPassword', () {
    // The challenge names the account, whose phrase's proof key must have
    // signed: never the account's own keys.
    final account = accounts[_keyProofs.remove(challenge.challenge.uuid)];
    if (account?.password == null ||
        !FakeAccountCrypto.proves(signature, account!.recoveryProofKey)) {
      throw const PasswordFailed(PasswordProblem.wrongCredentials);
    }
    _requireAddress(account, address);
    _secondFactor(account, totpCode: totpCode, recoveryCode: recoveryCode);
    account
      ..password = utf8.decode(Uint8List.sublistView(password.verifier))
      ..passwordKeys = password.passwordKeys
      ..sessionEndedForProofsAt = null;
    return _grant(account.person);
  });

  @override
  Future<DateTime> startAccountReset({
    required String address,
    required String language,
    required String request,
    required String code,
  }) => _call('startAccountReset', () {
    final proven = _proven(request, code, MailCodePurpose.accountReset);
    final account = accounts[proven];
    if (proven != address.trim().toLowerCase() || account?.password == null) {
      throw const PasswordFailed(PasswordProblem.noPassword);
    }
    return account!.accountReset ??= clock.now().add(fakeResetDelay);
  });

  @override
  Future<SessionGrant> completeAccountReset(
    protocol.PasswordSetup setup, {
    required String address,
    required String request,
    required String code,
  }) => _call('completeAccountReset', () {
    final proven = _proven(request, code, MailCodePurpose.accountReset);
    final account = accounts[proven];
    if (proven != address.trim().toLowerCase() || account == null) {
      throw const PasswordFailed(PasswordProblem.noReset);
    }
    final at = account.accountReset;
    if (at == null) {
      throw const PasswordFailed(PasswordProblem.noReset);
    }
    if (at.isAfter(clock.now())) {
      throw PasswordFailed(PasswordProblem.notDue, takesEffectAt: at);
    }
    _setUp(account, setup);
    account
      ..accountReset = null
      ..authenticators.clear()
      ..recoveryCodes.clear()
      ..authenticatorReset = clock.now()
      ..sessionEndedForProofsAt = null;
    return _grant(account.person);
  });
}

/// The recovery phrase accounts added with
/// [FakePasswordGateway.addAccount] open with.
const fakePhraseForTests = fakePhrase;
