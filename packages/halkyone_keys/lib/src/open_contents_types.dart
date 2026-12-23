import 'package:halkyone_keys/src/sealed_content.dart';

/// One content to open: `sealed`, stored in `context` (`openContents`).
typedef ContentToOpen = ({SealedContent sealed, List<int> context});

/// One signature to check: `signature` over `message` (`verifySignatures`).
typedef SignatureToCheck = ({List<int> message, List<int> signature});
