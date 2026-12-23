import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:halkyone_browser/src/worker/worker_task.dart';

/// [value], a plain value ([checkPlain]), as the JavaScript value that
/// crosses to or from a worker. With [transfer], each byte array's buffer is
/// added to it, so that `postMessage` moves it rather than copying: under
/// dart2wasm `toJS` copies a [Uint8List] already, and under dart2js a list
/// that is a view on part of its buffer is copied first, so that what is
/// moved is the bytes alone and no buffer is named twice.
JSAny? plainToJS(Object? value, {JSArray<JSArrayBuffer>? transfer}) {
  switch (value) {
    case null:
      return null;
    case final bool flag:
      return flag.toJS;
    case final num number:
      return number.toJS;
    case final String text:
      return text.toJS;
    case final Uint8List bytes:
      final whole =
          bytes.offsetInBytes == 0 &&
          bytes.lengthInBytes == bytes.buffer.lengthInBytes;
      final js = (whole ? bytes : Uint8List.fromList(bytes)).toJS;
      final buffer = js.getProperty<JSArrayBuffer>('buffer'.toJS);
      if (transfer != null &&
          !transfer.callMethod<JSBoolean>('includes'.toJS, buffer).toDart) {
        transfer.add(buffer);
      }
      return js;
    case final List<Object?> list:
      return [for (final item in list) plainToJS(item, transfer: transfer)]
          .toJS;
    case final Map<Object?, Object?> map:
      final object = JSObject();
      for (final MapEntry(:key, value: entry) in map.entries) {
        object[key! as String] = plainToJS(entry, transfer: transfer);
      }
      return object;
    default:
      // Refused with its reason.
      checkPlain(value);
      throw StateError('unreachable');
  }
}

/// The plain value ([checkPlain]) [value] crossed as: numbers that are
/// integral as ints, byte arrays as [Uint8List]s, arrays as lists and
/// other objects as maps of their own properties.
Object? plainFromJS(JSAny? value) {
  if (value == null || value.isUndefinedOrNull) {
    return null;
  }
  if (value.isA<JSBoolean>()) {
    return (value as JSBoolean).toDart;
  }
  if (value.isA<JSNumber>()) {
    final number = (value as JSNumber).toDartDouble;
    return number.isFinite && number == number.truncateToDouble()
        ? number.toInt()
        : number;
  }
  if (value.isA<JSString>()) {
    return (value as JSString).toDart;
  }
  if (value.isA<JSUint8Array>()) {
    return (value as JSUint8Array).toDart;
  }
  if (value.isA<JSArray>()) {
    return [
      for (final item in (value as JSArray<JSAny?>).toDart) plainFromJS(item),
    ];
  }
  if (value.isA<JSObject>()) {
    final object = value as JSObject;
    return {
      for (final key in _objectKeys(object).toDart)
        key.toDart: plainFromJS(object[key.toDart]),
    };
  }
  throw ArgumentError.value(value, 'value', 'not a plain value');
}

@JS('Object.keys')
external JSArray<JSString> _objectKeys(JSObject object);
