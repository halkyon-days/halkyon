# halkyone_content

What seals and opens a person's synced content, in pure Dart (Halkyon's ADR 0044, D49), so
that Halkyon's agent, which runs without Flutter, seals and opens rows as the apps do. The apps
take it through halkyone_app, which exports `halkyone_content.dart`, and rich text through
halkyone_editor, which exports `rich_text.dart`.

| Library | What it holds |
|---|---|
| `halkyone_content.dart` | The envelope every synced row is sealed in (`PayloadEnvelope` on a `ContentCipher`, `SodiumContentCipher`; ADR 0019), a file sealed alike (`SealedFile`, HLKF); the account's unlocked keys (`UnlockedAccountKeys`) and new ones for an account without a password (`newAccountKeys`, an agent's); shared spaces' members as the apps show them (`SpaceMember`, `SpaceRole`, `SpaceInfo`) and a join link's token (`joinTokenOf`), the spaces themselves the core's (ADR 0071); what a member writes signed by the key of their identity (`WriterSignatures`, `IdentitySignatures`; Myrmex's comments); people's files on the device and the instance's store (`FileCache`, `DirectoryFileCache`, `FileServerGateway`; ADR 0043); what a device or browser keeps of one person, their shelf, database and files (`PersonPlaces`, `PersonPlace`; ADR 0046, D11) |
| `rich_text.dart` | `RichContent`, the editor's document JSON, and the names of its blocks (`content_blocks.dart`), which halkyone_editor edits and shows |
| `testing.dart` | Fakes: `FakeContentCipher`, `FakeSharedKeysGateway`, `FakeSharedSpaceGateway`, `MemoryKeyPinStore`, `FakeFileServerGateway`, `MemoryFileCache` |

`sodium`'s build hook compiles libsodium, so every machine that builds or tests it needs a C
compiler and `make` (as for halkyone_keys). Licensed under the AGPL-3.0, as the apps.
