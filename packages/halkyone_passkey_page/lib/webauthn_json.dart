/// WebAuthn's JSON as the server writes it and reads it, and the shapes the
/// browser's `navigator.credentials` takes and gives, in pure Dart: the bytes
/// base64url in one, [Uint8List]s in the other. The page turns these into
/// JavaScript's objects and back; written by hand, not by the browsers'
/// `parse…FromJSON` and `toJSON`, as not every browser does PRF's fields in
/// them.
library;

import 'dart:typed_data';

import 'package:halkyone_passkey_page/hand_off.dart';

/// PublicKeyCredentialCreationOptionsJSON [json] with its bytes decoded: the
/// challenge, the user's ID, the passkeys excluded, the PRF's salts.
Map<String, Object?> creationOptions(Map<String, Object?> json) {
  final options = _copy(json);
  options['challenge'] = unbase64Url(options['challenge']! as String);
  final user = options['user']! as Map<String, Object?>;
  user['id'] = unbase64Url(user['id']! as String);
  _credentials(options, 'excludeCredentials');
  _salts(options);
  return options;
}

/// PublicKeyCredentialRequestOptionsJSON [json] with its bytes decoded: the
/// challenge, the passkeys allowed, the PRF's salts.
Map<String, Object?> requestOptions(Map<String, Object?> json) {
  final options = _copy(json);
  options['challenge'] = unbase64Url(options['challenge']! as String);
  _credentials(options, 'allowCredentials');
  _salts(options);
  return options;
}

/// The options asking the passkey [id], just made for [creation] (its JSON),
/// for its PRF output, where making it gave none: [challenge] is the page's
/// own, as the answer goes nowhere but to read its PRF output.
Map<String, Object?> prfRequestOptions(
  Map<String, Object?> creation,
  Uint8List id,
  Uint8List challenge,
) => requestOptions({
  'challenge': toBase64Url(challenge),
  'rpId': ?(creation['rp'] as Map?)?['id'],
  'timeout': ?creation['timeout'],
  'allowCredentials': [
    {'type': 'public-key', 'id': toBase64Url(id)},
  ],
  'userVerification': 'required',
  'extensions': {'prf': (creation['extensions']! as Map)['prf']},
});

/// RegistrationResponseJSON of a passkey made: its parts as the browser gave
/// them, its PRF output under `clientExtensionResults`, where there is one.
Map<String, Object?> registrationJson({
  required Uint8List rawId,
  required Uint8List clientDataJson,
  required Uint8List attestationObject,
  List<String> transports = const [],
  String? attachment,
  Uint8List? prf,
}) => {
  'id': toBase64Url(rawId),
  'rawId': toBase64Url(rawId),
  'type': 'public-key',
  'authenticatorAttachment': ?attachment,
  'response': {
    'clientDataJSON': toBase64Url(clientDataJson),
    'attestationObject': toBase64Url(attestationObject),
    'transports': transports,
  },
  'clientExtensionResults': _prfResults(prf),
};

/// AuthenticationResponseJSON of a sign-in: its parts as the browser gave
/// them, its PRF output under `clientExtensionResults`, where there is one.
Map<String, Object?> authenticationJson({
  required Uint8List rawId,
  required Uint8List clientDataJson,
  required Uint8List authenticatorData,
  required Uint8List signature,
  Uint8List? userHandle,
  String? attachment,
  Uint8List? prf,
}) => {
  'id': toBase64Url(rawId),
  'rawId': toBase64Url(rawId),
  'type': 'public-key',
  'authenticatorAttachment': ?attachment,
  'response': {
    'clientDataJSON': toBase64Url(clientDataJson),
    'authenticatorData': toBase64Url(authenticatorData),
    'signature': toBase64Url(signature),
    if (userHandle != null) 'userHandle': toBase64Url(userHandle),
  },
  'clientExtensionResults': _prfResults(prf),
};

Map<String, Object?> _prfResults(Uint8List? prf) => {
  if (prf != null)
    'prf': {
      'results': {'first': toBase64Url(prf)},
    },
};

void _credentials(Map<String, Object?> options, String field) {
  final credentials = options[field];
  if (credentials is List) {
    for (final credential in credentials.cast<Map<String, Object?>>()) {
      credential['id'] = unbase64Url(credential['id']! as String);
    }
  }
}

void _salts(Map<String, Object?> options) {
  final extensions = options['extensions'];
  if (extensions is! Map<String, Object?>) {
    return;
  }
  final prf = extensions['prf'];
  if (prf is! Map<String, Object?>) {
    return;
  }
  final eval = prf['eval'];
  if (eval is Map<String, Object?>) {
    for (final salt in ['first', 'second']) {
      if (eval[salt] case final String encoded) {
        eval[salt] = unbase64Url(encoded);
      }
    }
  }
  // per passkey, which the server never asks: left out rather than half done
  prf.remove('evalByCredential');
}

/// A deep copy of [json]'s maps and lists, to change.
Map<String, Object?> _copy(Map<String, Object?> json) =>
    _copied(json)! as Map<String, Object?>;

Object? _copied(Object? value) => switch (value) {
  final Map<Object?, Object?> map => <String, Object?>{
    for (final MapEntry(:key, :value) in map.entries)
      key! as String: _copied(value),
  },
  final List<Object?> list => [for (final item in list) _copied(item)],
  _ => value,
};
