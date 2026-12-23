/// The browser's halves of what halkyone_app keeps on a device (Halkyon's
/// ADR 0046): a person's place (`BrowserPersonPlaces`, D11), their files
/// for the session (`SessionFileCache`, D5), and documents kept sealed
/// (`SealedDocument` through a `TextSealer`, D14). Nothing here imports the
/// browser's APIs; `web_databases.dart` does.
library;

export 'src/browser_person_places.dart';
export 'src/sealed_document.dart';
export 'src/session_file_cache.dart';
