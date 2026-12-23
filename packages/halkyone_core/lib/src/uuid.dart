import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Generates a v4 (random) UUID as a lowercase hyphenated string.
///
/// Thin wrapper over `package:uuid` so Halkyon code doesn't need to import
/// it directly. If we ever need to swap the UUID library, this is the only
/// site that changes.
String generateUuid() => _uuid.v4();

/// Generates a v7 (time-ordered) UUID as a lowercase hyphenated string.
///
/// Its leading bits are the time in milliseconds, so ids made later sort
/// after earlier ones: what rows and records written in order want (ADR
/// 0080, D3, which took this from Serverpod's client re-export of
/// `package:uuid`).
String generateUuidV7() => _uuid.v7();
