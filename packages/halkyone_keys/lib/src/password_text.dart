import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// A password as RFC 8265's OpaqueString profile takes it (decided 20 Oct
/// 2026), before anything is derived from it: every space other than the
/// plain one becomes the plain one, and the text is composed (Unicode NFC),
/// so a password typed on another system (macOS can write an accent as a
/// letter and a combining mark) unlocks the same keys. Nothing else changes:
/// case, width and every other character stay as typed. Refused
/// ([PasswordRefused]) when empty or holding a control character.
///
/// Once an account exists its password's normalisation must never change:
/// the library is pinned exactly, and NFC is stable for every assigned
/// character by Unicode's own policy.
String normalizePassword(String password) {
  final spaced = String.fromCharCodes([
    for (final rune in password.runes)
      if (_otherSpaces.contains(rune)) 0x20 else rune,
  ]);
  final normalized = unorm.nfc(spaced);
  if (normalized.isEmpty) {
    throw const PasswordRefused(PasswordRefusal.empty);
  }
  if (normalized.runes.any(_isControl)) {
    throw const PasswordRefused(PasswordRefusal.controlCharacter);
  }
  return normalized;
}

/// The fewest characters (Unicode code points, once normalised) a new
/// password has (decided 20 Oct 2026, at the second reading): should the
/// register's database leak, its verifier and the keys wrapped under it
/// fall to guessing, at Argon2id's cost per guess, and the register can't
/// check a password it never sees.
const newPasswordMinLength = 12;

/// [password] as [normalizePassword] takes it, for a new password: refused
/// ([PasswordRefused], [PasswordRefusal.tooShort]) below
/// [newPasswordMinLength] characters too. Signing in takes any length: the
/// minimum holds only where a password is set.
String checkNewPassword(String password) {
  final normalized = normalizePassword(password);
  if (normalized.runes.length < newPasswordMinLength) {
    throw const PasswordRefused(PasswordRefusal.tooShort);
  }
  return normalized;
}

/// Unicode's spaces (category Zs) other than U+0020.
const _otherSpaces = {
  0x00a0, 0x1680, 0x2000, 0x2001, 0x2002, 0x2003, 0x2004, 0x2005, 0x2006, //
  0x2007, 0x2008, 0x2009, 0x200a, 0x202f, 0x205f, 0x3000,
};

/// Unicode's control characters (category Cc).
bool _isControl(int rune) => rune <= 0x1f || (rune >= 0x7f && rune <= 0x9f);

/// Why a password can't be taken.
final class const PasswordRefused(
  /// Why.
  final PasswordRefusal reason,
) implements Exception {
  @override
  String toString() => 'PasswordRefused(${reason.name})';
}

/// Why a password was refused.
enum PasswordRefusal() {
  /// Nothing was typed.
  empty,

  /// It holds a control character (a tab, a line break, …), which no
  /// keyboard types the same way everywhere.
  controlCharacter,

  /// A new password shorter than [newPasswordMinLength].
  tooShort,
}
