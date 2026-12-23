// The instance's passkey page (Halkyon's ADR 0077, D6, D11), compiled to
// JavaScript and served by the server beside the page it runs in, whose texts
// it writes in the visitor's language as the `<main>`'s data
// attributes. It reads the app's hand-off from the address's fragment, takes
// it out of the address, asks the browser's passkeys at the person's click,
// and posts the answer, sealed to the app, to the app's loopback port.
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_passkey_page/hand_off.dart';
import 'package:halkyone_passkey_page/page_seal.dart';
import 'package:halkyone_passkey_page/webauthn_json.dart';
import 'package:web/web.dart';

void main() {
  final page = document.querySelector('main');
  final status = document.getElementById('status');
  final found = document.getElementById('go');
  if (page == null || status == null || !found.isA<HTMLButtonElement>()) {
    return;
  }
  final button = found! as HTMLButtonElement;
  String text(String name) => page.getAttribute('data-$name') ?? '';

  final HandOff handOff;
  try {
    handOff = HandOff.ofFragment(window.location.hash.replaceFirst('#', ''));
  } on FormatException {
    status.textContent = text('wrong');
    return;
  }
  // the hand-off leaves the address, so the browser's history keeps none
  window.history.replaceState(null, '', pagePath);
  status.textContent = text('ready');
  button
    ..removeAttribute('hidden')
    ..onClick.first.then((_) async {
      button.disabled = true;
      status.textContent = text('working');
      final handBack = await _ask(handOff);
      status.textContent = text('sending');
      final sealed = await sealHandBack(
        handOff.publicKey,
        handOff.state,
        handBack.toBytes(),
      );
      _post(handOff, sealed);
    }).ignore();
}

/// The browser's passkeys asked as [handOff] says; what goes wrong, said.
Future<HandBack> _ask(HandOff handOff) async {
  try {
    switch (handOff.kind) {
      case HandOffKind.create:
        return await _create(handOff.options);
      case HandOffKind.get:
        final got = await _get(requestOptions(handOff.options));
        return got == null
            ? const HandBackRefused(HandBackRefusal.cancelled)
            : HandBackAnswer(_answer(got));
    }
  } on Object catch (error) {
    return _refusal(error);
  }
}

/// A passkey made, with its PRF output: where making it gave none, asked of
/// it at once, as a sign-in whose answer goes nowhere else.
Future<HandBack> _create(Map<String, Object?> json) async {
  final made = await window.navigator.credentials
      .create(
        _js({'publicKey': creationOptions(json)})! as CredentialCreationOptions,
      )
      .toDart;
  if (made == null) {
    return const HandBackRefused(HandBackRefusal.cancelled);
  }
  final credential = made as PublicKeyCredential;
  final response = credential.response as AuthenticatorAttestationResponse;
  final rawId = _bytes(credential.rawId)!;
  var prf = _prf(credential);
  if (prf == null) {
    final challenge = Uint8List.fromList(
      List.generate(32, (_) => Random.secure().nextInt(256)),
    );
    final got = await _get(prfRequestOptions(json, rawId, challenge));
    if (got == null) {
      return const HandBackRefused(HandBackRefusal.cancelled);
    }
    prf = _prf(got);
    if (prf == null) {
      return const HandBackRefused(HandBackRefusal.noPrf);
    }
  }
  return HandBackAnswer(
    jsonEncode(
      registrationJson(
        rawId: rawId,
        clientDataJson: _bytes(response.clientDataJSON)!,
        attestationObject: _bytes(response.attestationObject)!,
        transports: [
          for (final transport in response.getTransports().toDart)
            transport.toDart,
        ],
        attachment: credential.authenticatorAttachment,
        prf: prf,
      ),
    ),
  );
}

/// A sign-in by a passkey for [options]; null where none came.
Future<PublicKeyCredential?> _get(Map<String, Object?> options) async {
  final got = await window.navigator.credentials
      .get(_js({'publicKey': options})! as CredentialRequestOptions)
      .toDart;
  return got as PublicKeyCredential?;
}

/// A sign-in's answer as JSON.
String _answer(PublicKeyCredential credential) {
  final response = credential.response as AuthenticatorAssertionResponse;
  return jsonEncode(
    authenticationJson(
      rawId: _bytes(credential.rawId)!,
      clientDataJson: _bytes(response.clientDataJSON)!,
      authenticatorData: _bytes(response.authenticatorData)!,
      signature: _bytes(response.signature)!,
      userHandle: _bytes(response.userHandle),
      attachment: credential.authenticatorAttachment,
      prf: _prf(credential),
    ),
  );
}

/// The PRF output [credential] gave for the first salt, 32 bytes; null where
/// none came.
Uint8List? _prf(PublicKeyCredential credential) {
  final outputs = credential.getClientExtensionResults() as JSObject;
  final prf = outputs.getProperty<JSObject?>('prf'.toJS);
  final results = prf?.getProperty<JSObject?>('results'.toJS);
  final first = _bytes(results?.getProperty<JSAny?>('first'.toJS));
  return first != null && first.length == 32 ? first : null;
}

/// What a rejected WebAuthn call says, as the app reads it.
HandBack _refusal(Object error) {
  // a DOMException, as WebAuthn rejects with, is caught as a JS object
  // ignore: invalid_runtime_check_with_js_interop_types
  if (error is JSObject && error.isA<DOMException>()) {
    final exception = error as DOMException;
    return switch (exception.name) {
      // closed, timed out, or no passkey there: browsers don't tell them apart
      'NotAllowedError' || 'AbortError' => const HandBackRefused(
        HandBackRefusal.cancelled,
      ),
      'NotSupportedError' => const HandBackRefused(
        HandBackRefusal.unsupported,
      ),
      _ => HandBackRefused(
        HandBackRefusal.failed,
        '${exception.name}: ${exception.message}',
      ),
    };
  }
  return HandBackRefused(HandBackRefusal.failed, '$error');
}

/// Posts [sealed] to the app's loopback port as a form: a navigation, which
/// no browser asks the person about, where a fetch to a loopback address is.
void _post(HandOff handOff, Uint8List sealed) {
  final form = HTMLFormElement()
    ..method = 'post'
    ..action = handOff.loopback.toString();
  for (final (name, value) in [
    ('state', handOff.state),
    ('box', toBase64Url(sealed)),
  ]) {
    form.append(
      HTMLInputElement()
        ..type = 'hidden'
        ..name = name
        ..value = value,
    );
  }
  document.body!.append(form);
  form.submit();
}

/// The bytes of an ArrayBuffer or a view of one; null for anything else.
Uint8List? _bytes(JSAny? value) {
  // the browser gives ArrayBuffers, some fields views of them
  if (value.isA<JSArrayBuffer>()) {
    return Uint8List.fromList((value! as JSArrayBuffer).toDart.asUint8List());
  }
  if (value.isA<JSUint8Array>()) {
    return Uint8List.fromList((value! as JSUint8Array).toDart);
  }
  return null;
}

/// [value], a JSON-like Dart value with [Uint8List]s for bytes, as
/// JavaScript's.
JSAny? _js(Object? value) {
  switch (value) {
    case null:
      return null;
    case final Uint8List bytes:
      return bytes.toJS;
    case final String text:
      return text.toJS;
    case final bool flag:
      return flag.toJS;
    case final num number:
      return number.toJS;
    case final Map<String, Object?> map:
      final object = JSObject();
      for (final MapEntry(:key, :value) in map.entries) {
        object.setProperty(key.toJS, _js(value));
      }
      return object;
    case final List<Object?> list:
      return [for (final item in list) _js(item)].toJS;
  }
  throw ArgumentError.value(value, 'value', 'not JSON-like');
}
