import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart';

/// The email address each person signs in with, as this device knows it:
/// the instance keeps only a keyed hash of it, so only the device that
/// typed it can show it. Tests keep it in memory.
abstract interface class SignInAddresses() {
  /// The address [authUserId] signed in with on this device; null when they
  /// didn't, or did elsewhere.
  Future<String?> of(String authUserId);

  /// Remembers that [authUserId] signs in with [address].
  Future<void> remember(String authUserId, String address);
}

/// [SignInAddresses] as a JSON document on each person's shelf, under the
/// instance's people (`<person>/sign_in.json`), going with their shelf.
class DocumentSignInAddresses(final DocumentShelf _people)
    implements SignInAddresses {
  @override
  Future<String?> of(String authUserId) async {
    try {
      final text = await _documentOf(authUserId).read();
      return switch (text == null ? null : jsonDecode(text)) {
        {'email': final String address} => address,
        _ => null,
      };
    } on DocumentStorageException {
      return null;
    } on FormatException catch (error) {
      // Its type only: its message holds the document's text, the address.
      log('Unreadable sign_in.json: ${error.runtimeType}', name: 'Auth');
      return null;
    }
  }

  @override
  Future<void> remember(String authUserId, String address) =>
      _documentOf(authUserId).write(jsonEncode({'email': address}));

  StoredDocument _documentOf(String authUserId) =>
      _people.shelf(authUserId).document('sign_in.json');
}
