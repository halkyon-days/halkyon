# halkyone_practice_link

What Halkyon and its VS Code extension say to each other while practising (Halkyon's
ADR 0082, D7): the extension runs the VMs, Halkyon keeps the scenarios, the schedule and
the reviews, and answers the extension on the loopback interface.

- `PairingCode`: 128 random bits Halkyon shows once and the person pastes into the
  extension. Both make the same key and the same id from it.
- `RequestSeal` and `AnswerSeal` (`seal.dart`): a request is one HTTP `POST` to
  `practiceLinkPath` on the first of `practiceLinkPorts` that answers, its body the
  pairing's id and the ask sealed with the pairing's key (XChaCha20-Poly1305); the answer
  is sealed for that request alone. So no other program on the computer can read along,
  ask, or pose as Halkyon, and an ask overheard is refused when it is sent again.
- `PracticeAsk` and the answers (`messages.dart`): JSON. A field added later is passed
  over by what doesn't know it; an ask Halkyon doesn't know is answered
  `LinkRefusal.unknown`, and *Hello* says which messages it speaks (`messagesVersion`).

Pure Dart: the extension is compiled to JavaScript.

Licensed under the AGPL-3.0-or-later.
