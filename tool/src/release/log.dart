/// Reading git's log as commits.
library;

import 'version.dart';

/// The format [parseLog] reads, for `git log --format=<it> --name-only`:
/// each commit's hash, subject and body between separators no message holds,
/// the files it changed after them.
const logFormat = '%x1e%H%x1f%s%x1f%b%x1f';

/// The commits in [output], as `git log --format=$logFormat --name-only`
/// writes them, in its order.
List<Commit> parseLog(String output) => [
  for (final record in output.split('\x1e'))
    if (record.trim().isNotEmpty) _commit(record),
];

Commit _commit(String record) {
  final fields = record.split('\x1f');
  return Commit(
    hash: fields[0].trim(),
    subject: fields[1],
    body: fields[2],
    files: [
      for (final line in fields.length > 3 ? fields[3].split('\n') : <String>[])
        if (line.trim().isNotEmpty) line.trim(),
    ],
  );
}
