# halkyone_passkey_page

The instance's passkey page for the apps on Linux, which has no passkey API of its own
(Halkyon's ADR 0077, D3, D6, D11): the app opens the page in the person's browser, the
page asks the browser's passkeys, and hands the answer back to the app, sealed to it.

- `lib/hand_off.dart`: what the two say to each other. `HandOff`, what the app puts in
  the page's address's fragment (WebAuthn's options as the server gave them, the app's
  loopback port, its public key for this ask alone, a random state); `HandBack`, what
  the page seals (the passkey's answer, or why there is none); the paths.
- `lib/page_seal.dart`: the page's half of the seal, in pure Dart (X25519, HKDF-SHA-256,
  XChaCha20-Poly1305). The app opens it with libsodium (halkyone_keys'
  `openHandBack`); halkyone_app's `test/passkey/page_seal_test.dart` holds the two to
  each other, so that this package depends on nothing of the workspace.
- `lib/webauthn_json.dart`: WebAuthn's JSON turned into what the browser takes and its
  answers back, by hand, as not every browser does PRF's fields in `parse…FromJSON`
  and `toJSON`.
- `web/main.dart`: the page's script. The server writes the page (halkyone_base_server's
  `lib/src/passkey/passkey_page.dart`), its texts in the visitor's language as the
  `<main>`'s data attributes.

Build the script for a server run on the laptop with `dart run tool/passkey_page.dart`
from the repository's root; the servers' images build it themselves. The script is never
committed.

Licensed under the AGPL-3.0-or-later, as the servers, which serve it.
