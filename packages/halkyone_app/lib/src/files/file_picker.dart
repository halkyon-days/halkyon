import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;

/// A file the person picked: its name and its content.
typedef PickedFile = ({String name, Uint8List bytes});

/// A file the person picked that may be too large to hold in memory whole
/// (an archive of a library, hundreds of megabytes): its name, its path on
/// the device where it has one, and its content read only when asked, on
/// the web, which gives no path.
typedef PickedLargeFile = ({
  String name,
  String? path,
  Future<Uint8List> Function() read,
});

/// Lets the person pick a file of this device.
abstract interface class FilePicker() {
  /// The file the person picked, of a type [label] names with [extensions];
  /// null if they picked none.
  Future<PickedFile?> pick({
    required String label,
    required List<String> extensions,
  });

  /// The files the person picked, of a type [label] names with
  /// [extensions]; none if they picked none.
  Future<List<PickedFile>> pickMany({
    required String label,
    required List<String> extensions,
  });

  /// As [pick], the file left where it is: read from its path, or, where
  /// there is none, through its `read`.
  Future<PickedLargeFile?> pickLarge({
    required String label,
    required List<String> extensions,
  });
}

/// [FilePicker] with the platform's own dialog (`file_selector`).
class FileSelectorFilePicker() implements FilePicker {
  @override
  Future<PickedFile?> pick({
    required String label,
    required List<String> extensions,
  }) async {
    final file = await openFile(
      acceptedTypeGroups: typeGroupsFor(label, extensions),
    );
    return file == null
        ? null
        : (name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<List<PickedFile>> pickMany({
    required String label,
    required List<String> extensions,
  }) async => [
    for (final file in await openFiles(
      acceptedTypeGroups: typeGroupsFor(label, extensions),
    ))
      (name: file.name, bytes: await file.readAsBytes()),
  ];

  @override
  Future<PickedLargeFile?> pickLarge({
    required String label,
    required List<String> extensions,
  }) async {
    final file = await openFile(
      acceptedTypeGroups: typeGroupsFor(label, extensions),
    );
    return file == null
        ? null
        : (
            name: file.name,
            // a browser's is a blob's address, read through the file alone
            path: kIsWeb || file.path.isEmpty ? null : file.path,
            read: file.readAsBytes,
          );
  }
}

/// The filter [FileSelectorFilePicker] offers for [extensions] under
/// [label]: none for any file (no [extensions]), which every platform takes;
/// Linux refuses a group naming neither extensions nor media types, so a
/// group with only `public.data` made Attach fail there before its dialog.
@visibleForTesting
List<XTypeGroup> typeGroupsFor(String label, List<String> extensions) => [
  // Android filters by media type, which extensions like Anki's lack, so
  // it offers every file there; what isn't one is refused later. A browser
  // has no Platform, and filters by extension.
  if (extensions.isNotEmpty && (kIsWeb || !Platform.isAndroid))
    XTypeGroup(
      label: label,
      extensions: extensions,
      uniformTypeIdentifiers: const ['public.data'],
    ),
];
