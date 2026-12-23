/// `DocumentShelf`s in the browser's IndexedDB; `dart:js_interop`, so only
/// imported where the app is built for the web (`file_documents.dart` is the
/// devices').
library;

export 'src/documents/indexed_db_document_shelf.dart'
    show IndexedDbDocumentShelf;
