import 'dart:math';

/// Short codes people type, read off a screen or out of a mail: email
/// sign-in's codes, and whatever a host has people type likewise. Keep them
/// only hashed.

final _random = Random.secure();

/// The alphabet of short codes: Crockford's base 32, which leaves out I, L,
/// O and U, so what is read is typed right.
const _codeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// A new short code as people see it, eight characters in two groups:
/// `K7QX-M2PD` (40 bits).
String newShortCode() {
  final characters = [
    for (var i = 0; i < 8; i++) _codeAlphabet[_random.nextInt(32)],
  ].join();
  return '${characters.substring(0, 4)}-${characters.substring(4)}';
}

/// [typed] as the short code it means, as Crockford's base 32 reads it:
/// upper case, without spaces and dashes, O as 0, I and L as 1.
String normalizeShortCode(String typed) => typed
    .toUpperCase()
    .replaceAll(RegExp(r'[\s-]'), '')
    .replaceAll('O', '0')
    .replaceAll(RegExp('[IL]'), '1');
