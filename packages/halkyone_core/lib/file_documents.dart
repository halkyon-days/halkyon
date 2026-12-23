/// `DocumentShelf`s as folders of files, on devices; `dart:io`, so never
/// imported where the app is built for the web (`indexed_db_documents.dart`
/// is the browser's).
library;

export 'src/documents/file_document_shelf.dart' show FileDocumentShelf;
