import 'package:halkyone_app/src/sharing/widget/space_members.dart';
import 'package:test/test.dart';

/// The invite dialog's one field: a handle until it reads as an address,
/// which no handle can (letters, digits and underscores alone).
void main() {
  test('an address is noticed once it is one', () {
    expect(invitesByEmail('ann@example.org'), isTrue);
    expect(invitesByEmail(' ann.k+halkyon@mail.example.org '), isTrue);
  });

  test('a handle, with its @ or without, and an address half written are '
      'handles', () {
    for (final written in [
      'ann',
      '@ann',
      '@ann_k',
      'ann@',
      'ann@example',
      '@ann@example.org',
      'ann @example.org',
      '',
    ]) {
      expect(invitesByEmail(written), isFalse, reason: written);
    }
  });
}
