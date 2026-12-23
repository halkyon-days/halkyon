import 'dart:typed_data';

import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/account_steps.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_content/halkyone_content.dart';

// The account's cryptography as tasks of the crypto worker (Halkyon's ADR
// 0046, D17): each step of `account_steps.dart` with its argument and its
// result as plain values, a `PasswordFailed` crossing as its problem's
// name. `WorkerAccountCrypto` sends them, `web/crypto_worker.dart` runs
// them. Pure Dart, so every codec is tested on the VM.

/// What [AccountCrypto.keepingKeys] takes.
typedef KeepingKeysArgument = ({
  String password,
  UnlockedAccountKeys keys,
  String? phrase,
});

/// What [AccountCrypto.unlock] takes.
typedef UnlockArgument = ({
  String password,
  Uint8List salt,
  protocol.PasswordCosts costs,
});

/// What [answerStep] takes: SRP's x alone of what the password unlocked.
typedef AnswerArgument = ({
  Uint8List srpSecret,
  protocol.PasswordChallenge challenge,
  String instanceUrl,
  srp.PasswordProofPurpose purpose,
  List<int> digest,
});

/// What [openKeysStep] takes: the key-encryption key alone of what the
/// password unlocked.
typedef OpenKeysArgument = ({
  Uint8List keyEncryptionKey,
  protocol.WrappedKeys wrapped,
  Uint8List encryptionPublicKey,
  Uint8List signingPublicKey,
});

/// What [AccountCrypto.newPassword] takes.
typedef PasswordForKeysArgument = ({String password, UnlockedAccountKeys keys});

/// What [AccountCrypto.openWithPhrase] takes.
typedef OpenWithPhraseArgument = ({
  String phrase,
  protocol.WrappedKeys wrapped,
  Uint8List encryptionPublicKey,
  Uint8List signingPublicKey,
});

/// What [AccountCrypto.signKeyProof] takes.
typedef SignKeyProofArgument = ({
  String phrase,
  protocol.KeyProofChallenge challenge,
  String instanceUrl,
  protocol.NewPassword? password,
});

/// What [AccountCrypto.wrapForPasskey] takes.
typedef WrapForPasskeyArgument = ({
  Uint8List prf,
  Uint8List passkeyId,
  UnlockedAccountKeys keys,
});

/// What [AccountCrypto.openWithPasskey] takes.
typedef OpenWithPasskeyArgument = ({
  Uint8List prf,
  Uint8List passkeyId,
  protocol.WrappedKeys wrapped,
  Uint8List encryptionPublicKey,
  Uint8List signingPublicKey,
});

/// [AccountCrypto.newAccount]'s step.
const newAccountTask = WorkerTask<String, NewAccountMaterial>(
  name: 'newAccount',
  encodeArgument: _same,
  decodeArgument: _string,
  encodeResult: _encodeAccountMaterial,
  decodeResult: _decodeAccountMaterial,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [AccountCrypto.keepingKeys]'s step.
const keepingKeysTask = WorkerTask<KeepingKeysArgument, NewAccountMaterial>(
  name: 'keepingKeys',
  encodeArgument: _encodeKeepingKeys,
  decodeArgument: _decodeKeepingKeys,
  encodeResult: _encodeAccountMaterial,
  decodeResult: _decodeAccountMaterial,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [AccountCrypto.unlock]'s step.
const unlockTask = WorkerTask<UnlockArgument, PasswordUnlock>(
  name: 'unlock',
  encodeArgument: _encodeUnlock,
  decodeArgument: _decodeUnlock,
  encodeResult: _encodePasswordUnlock,
  decodeResult: _decodePasswordUnlock,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [answerStep].
const answerTask = WorkerTask<AnswerArgument, SrpStep>(
  name: 'answer',
  encodeArgument: _encodeAnswer,
  decodeArgument: _decodeAnswer,
  encodeResult: _encodeSrpStep,
  decodeResult: _decodeSrpStep,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [openKeysStep].
const openKeysTask = WorkerTask<OpenKeysArgument, UnlockedAccountKeys>(
  name: 'openKeys',
  encodeArgument: _encodeOpenKeys,
  decodeArgument: _decodeOpenKeys,
  encodeResult: _encodeKeys,
  decodeResult: _decodeKeys,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [AccountCrypto.newPassword]'s step.
const newPasswordTask =
    WorkerTask<PasswordForKeysArgument, protocol.NewPassword>(
      name: 'newPassword',
      encodeArgument: _encodePasswordForKeys,
      decodeArgument: _decodePasswordForKeys,
      encodeResult: _encodeModel,
      decodeResult: _decodeNewPassword,
      codeOf: passwordFailedCode,
      errorOf: passwordFailedOf,
    );

/// [AccountCrypto.openWithPhrase]'s step.
const openWithPhraseTask =
    WorkerTask<OpenWithPhraseArgument, UnlockedAccountKeys>(
      name: 'openWithPhrase',
      encodeArgument: _encodeOpenWithPhrase,
      decodeArgument: _decodeOpenWithPhrase,
      encodeResult: _encodeKeys,
      decodeResult: _decodeKeys,
      codeOf: passwordFailedCode,
      errorOf: passwordFailedOf,
    );

/// [AccountCrypto.signKeyProof]'s step.
const signKeyProofTask = WorkerTask<SignKeyProofArgument, ByteData>(
  name: 'signKeyProof',
  encodeArgument: _encodeSignKeyProof,
  decodeArgument: _decodeSignKeyProof,
  encodeResult: _encodeByteData,
  decodeResult: _decodeByteData,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [AccountCrypto.newPhrase]'s step.
const newPhraseTask = WorkerTask<UnlockedAccountKeys, NewPhraseMaterial>(
  name: 'newPhrase',
  encodeArgument: _encodeKeys,
  decodeArgument: _decodeKeys,
  encodeResult: _encodePhraseMaterial,
  decodeResult: _decodePhraseMaterial,
  codeOf: passwordFailedCode,
  errorOf: passwordFailedOf,
);

/// [AccountCrypto.wrapForPasskey]'s step.
const wrapForPasskeyTask =
    WorkerTask<WrapForPasskeyArgument, protocol.WrappedKeys>(
      name: 'wrapForPasskey',
      encodeArgument: _encodeWrapForPasskey,
      decodeArgument: _decodeWrapForPasskey,
      encodeResult: _encodeModel,
      decodeResult: _decodeWrapped,
      codeOf: passwordFailedCode,
      errorOf: passwordFailedOf,
    );

/// [AccountCrypto.openWithPasskey]'s step.
const openWithPasskeyTask =
    WorkerTask<OpenWithPasskeyArgument, UnlockedAccountKeys>(
      name: 'openWithPasskey',
      encodeArgument: _encodeOpenWithPasskey,
      decodeArgument: _decodeOpenWithPasskey,
      encodeResult: _encodeKeys,
      decodeResult: _decodeKeys,
      codeOf: passwordFailedCode,
      errorOf: passwordFailedOf,
    );

/// Every task of the crypto worker.
const accountTasks = <WorkerTask<Object?, Object?>>[
  newAccountTask,
  keepingKeysTask,
  unlockTask,
  answerTask,
  openKeysTask,
  newPasswordTask,
  openWithPhraseTask,
  signKeyProofTask,
  newPhraseTask,
  wrapForPasskeyTask,
  openWithPasskeyTask,
];

/// The code a `PasswordFailed` crosses as: its problem's name. Only what
/// the steps throw crosses; `takesEffectAt` is the register's alone.
String? passwordFailedCode(Object error) =>
    error is PasswordFailed ? error.problem.name : null;

/// The `PasswordFailed` of [code]; a [WorkerFailed] for a name no problem
/// has.
Exception passwordFailedOf(String code) {
  for (final problem in PasswordProblem.values) {
    if (problem.name == code) {
      return PasswordFailed(problem);
    }
  }
  return WorkerFailed('error $code');
}

Object? _same(Object? value) => value;

String _string(Object? plain) => plain! as String;

Map<String, Object?> _map(Object? plain) => plain! as Map<String, Object?>;

Uint8List _bytes(Object? plain) => plain! as Uint8List;

Map<String, Object?> _encodeModel(protocol.SerializableModel model) =>
    model.toJson() as Map<String, Object?>;

ByteData _decodeByteData(Object? plain) => ByteData.sublistView(_bytes(plain));

Uint8List _encodeByteData(ByteData data) => Uint8List.sublistView(data);

protocol.NewPassword _decodeNewPassword(Object? plain) =>
    protocol.NewPassword.fromJson(_map(plain));

Map<String, Object?> _encodeKeys(UnlockedAccountKeys keys) => {
  'encryptionPublicKey': keys.encryptionPublicKey,
  'encryptionSecretKey': keys.encryptionSecretKey,
  'signingPublicKey': keys.signingPublicKey,
  'signingSecretKey': keys.signingSecretKey,
};

UnlockedAccountKeys _decodeKeys(Object? plain) {
  final map = _map(plain);
  return UnlockedAccountKeys(
    encryptionPublicKey: _bytes(map['encryptionPublicKey']),
    encryptionSecretKey: _bytes(map['encryptionSecretKey']),
    signingPublicKey: _bytes(map['signingPublicKey']),
    signingSecretKey: _bytes(map['signingSecretKey']),
  );
}

Map<String, Object?> _encodeAccountMaterial(NewAccountMaterial material) => {
  'setup': material.setup.toJson(),
  'phrase': material.phrase,
  'keys': _encodeKeys(material.keys),
};

NewAccountMaterial _decodeAccountMaterial(Object? plain) {
  final map = _map(plain);
  return NewAccountMaterial(
    setup: protocol.PasswordSetup.fromJson(_map(map['setup'])),
    phrase: _string(map['phrase']),
    keys: _decodeKeys(map['keys']),
  );
}

Map<String, Object?> _encodePasswordUnlock(PasswordUnlock unlock) => {
  'salt': unlock.salt,
  'costs': unlock.costs.toJson(),
  'srpSecret': unlock.srpSecret,
  'keyEncryptionKey': unlock.keyEncryptionKey,
};

PasswordUnlock _decodePasswordUnlock(Object? plain) {
  final map = _map(plain);
  return PasswordUnlock(
    salt: _bytes(map['salt']),
    costs: protocol.PasswordCosts.fromJson(_map(map['costs'])),
    srpSecret: _bytes(map['srpSecret']),
    keyEncryptionKey: _bytes(map['keyEncryptionKey']),
  );
}

Map<String, Object?> _encodeKeepingKeys(KeepingKeysArgument argument) => {
  'password': argument.password,
  'keys': _encodeKeys(argument.keys),
  'phrase': argument.phrase,
};

KeepingKeysArgument _decodeKeepingKeys(Object? plain) {
  final map = _map(plain);
  return (
    password: _string(map['password']),
    keys: _decodeKeys(map['keys']),
    phrase: map['phrase'] as String?,
  );
}

Map<String, Object?> _encodeUnlock(UnlockArgument argument) => {
  'password': argument.password,
  'salt': argument.salt,
  'costs': argument.costs.toJson(),
};

UnlockArgument _decodeUnlock(Object? plain) {
  final map = _map(plain);
  return (
    password: _string(map['password']),
    salt: _bytes(map['salt']),
    costs: protocol.PasswordCosts.fromJson(_map(map['costs'])),
  );
}

Map<String, Object?> _encodeAnswer(AnswerArgument argument) => {
  'srpSecret': argument.srpSecret,
  'challenge': argument.challenge.toJson(),
  'instanceUrl': argument.instanceUrl,
  'purpose': argument.purpose.name,
  'digest': Uint8List.fromList(argument.digest),
};

AnswerArgument _decodeAnswer(Object? plain) {
  final map = _map(plain);
  return (
    srpSecret: _bytes(map['srpSecret']),
    challenge: protocol.PasswordChallenge.fromJson(_map(map['challenge'])),
    instanceUrl: _string(map['instanceUrl']),
    purpose: srp.PasswordProofPurpose.values.byName(_string(map['purpose'])),
    digest: _bytes(map['digest']),
  );
}

Map<String, Object?> _encodeSrpStep(SrpStep step) => {
  'clientValue': step.clientValue,
  'clientProof': step.clientProof,
  'serverProof': step.serverProof,
};

SrpStep _decodeSrpStep(Object? plain) {
  final map = _map(plain);
  return (
    clientValue: _bytes(map['clientValue']),
    clientProof: _bytes(map['clientProof']),
    serverProof: _bytes(map['serverProof']),
  );
}

Map<String, Object?> _encodeOpenKeys(OpenKeysArgument argument) => {
  'keyEncryptionKey': argument.keyEncryptionKey,
  'wrapped': argument.wrapped.toJson(),
  'encryptionPublicKey': argument.encryptionPublicKey,
  'signingPublicKey': argument.signingPublicKey,
};

OpenKeysArgument _decodeOpenKeys(Object? plain) {
  final map = _map(plain);
  return (
    keyEncryptionKey: _bytes(map['keyEncryptionKey']),
    wrapped: protocol.WrappedKeys.fromJson(_map(map['wrapped'])),
    encryptionPublicKey: _bytes(map['encryptionPublicKey']),
    signingPublicKey: _bytes(map['signingPublicKey']),
  );
}

Map<String, Object?> _encodePasswordForKeys(
  PasswordForKeysArgument argument,
) => {'password': argument.password, 'keys': _encodeKeys(argument.keys)};

PasswordForKeysArgument _decodePasswordForKeys(Object? plain) {
  final map = _map(plain);
  return (password: _string(map['password']), keys: _decodeKeys(map['keys']));
}

Map<String, Object?> _encodeOpenWithPhrase(OpenWithPhraseArgument argument) => {
  'phrase': argument.phrase,
  'wrapped': argument.wrapped.toJson(),
  'encryptionPublicKey': argument.encryptionPublicKey,
  'signingPublicKey': argument.signingPublicKey,
};

OpenWithPhraseArgument _decodeOpenWithPhrase(Object? plain) {
  final map = _map(plain);
  return (
    phrase: _string(map['phrase']),
    wrapped: protocol.WrappedKeys.fromJson(_map(map['wrapped'])),
    encryptionPublicKey: _bytes(map['encryptionPublicKey']),
    signingPublicKey: _bytes(map['signingPublicKey']),
  );
}

protocol.WrappedKeys _decodeWrapped(Object? plain) =>
    protocol.WrappedKeys.fromJson(_map(plain));

Map<String, Object?> _encodeWrapForPasskey(WrapForPasskeyArgument argument) => {
  'prf': argument.prf,
  'passkeyId': argument.passkeyId,
  'keys': _encodeKeys(argument.keys),
};

WrapForPasskeyArgument _decodeWrapForPasskey(Object? plain) {
  final map = _map(plain);
  return (
    prf: _bytes(map['prf']),
    passkeyId: _bytes(map['passkeyId']),
    keys: _decodeKeys(map['keys']),
  );
}

Map<String, Object?> _encodeOpenWithPasskey(
  OpenWithPasskeyArgument argument,
) => {
  'prf': argument.prf,
  'passkeyId': argument.passkeyId,
  'wrapped': argument.wrapped.toJson(),
  'encryptionPublicKey': argument.encryptionPublicKey,
  'signingPublicKey': argument.signingPublicKey,
};

OpenWithPasskeyArgument _decodeOpenWithPasskey(Object? plain) {
  final map = _map(plain);
  return (
    prf: _bytes(map['prf']),
    passkeyId: _bytes(map['passkeyId']),
    wrapped: _decodeWrapped(map['wrapped']),
    encryptionPublicKey: _bytes(map['encryptionPublicKey']),
    signingPublicKey: _bytes(map['signingPublicKey']),
  );
}

Map<String, Object?> _encodeSignKeyProof(SignKeyProofArgument argument) => {
  'phrase': argument.phrase,
  'challenge': argument.challenge.toJson(),
  'instanceUrl': argument.instanceUrl,
  'password': argument.password?.toJson(),
};

SignKeyProofArgument _decodeSignKeyProof(Object? plain) {
  final map = _map(plain);
  return (
    phrase: _string(map['phrase']),
    challenge: protocol.KeyProofChallenge.fromJson(_map(map['challenge'])),
    instanceUrl: _string(map['instanceUrl']),
    password: map['password'] == null
        ? null
        : protocol.NewPassword.fromJson(_map(map['password'])),
  );
}

Map<String, Object?> _encodePhraseMaterial(NewPhraseMaterial material) => {
  'phrase': material.phrase,
  'recoveryKeys': material.recoveryKeys.toJson(),
  'recoveryProofKey': _encodeByteData(material.recoveryProofKey),
};

NewPhraseMaterial _decodePhraseMaterial(Object? plain) {
  final map = _map(plain);
  return (
    phrase: _string(map['phrase']),
    recoveryKeys: protocol.WrappedKeys.fromJson(_map(map['recoveryKeys'])),
    recoveryProofKey: _decodeByteData(map['recoveryProofKey']),
  );
}
