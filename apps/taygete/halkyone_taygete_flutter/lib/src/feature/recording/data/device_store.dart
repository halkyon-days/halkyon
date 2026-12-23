import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:equatable/equatable.dart';

/// The circumference a speed sensor's wheel is taken to have until GPS
/// measures it (D49): a road bike's 700×25C.
const defaultWheelMm = 2105;

/// The person's heart-rate strap, rower or bike's sensor on this device
/// (ADR 0030, D27, D28, D49): where it is and what it is called, and for a
/// speed sensor its wheel's circumference in millimetres, measured by GPS
/// or as the person typed it ([wheelTyped]). Never synced, as each phone
/// finds it anew.
final class const KnownDevice({
  required final String address,
  final String? name,
  final int? wheelMm,
  final bool wheelTyped = false,
}) with Equatable {
  /// As it is, its wheel [mm] round, typed or measured; null forgets it.
  KnownDevice withWheel(int? mm, {required bool typed}) => KnownDevice(
    address: address,
    name: name,
    wheelMm: mm,
    wheelTyped: mm != null && typed,
  );

  @override
  List<Object?> get props => [address, name, wheelMm, wheelTyped];
}

/// Remembers a [KnownDevice] in a file of the person's folder; a file it
/// can't read is none.
class DeviceStore(final File _file) {
  KnownDevice? read() {
    if (!_file.existsSync()) {
      return null;
    }
    try {
      return switch (jsonDecode(_file.readAsStringSync())) {
        {
              'address': final String address,
              'name': final String? name,
            } &&
            final json =>
          KnownDevice(
            address: address,
            name: name,
            wheelMm: switch (json['wheelMm']) {
              final int mm => mm,
              _ => null,
            },
            wheelTyped: json['wheelTyped'] == true,
          ),
        _ => null,
      };
    } on FormatException {
      log('A device not read', name: 'Recording');
      return null;
    }
  }

  void save(KnownDevice device) => _file.writeAsStringSync(
    jsonEncode({
      'address': device.address,
      'name': device.name,
      'wheelMm': ?device.wheelMm,
      if (device.wheelTyped) 'wheelTyped': true,
    }),
  );

  void forget() {
    if (_file.existsSync()) {
      _file.deleteSync();
    }
  }
}
