import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// What an edit nobody signed is (ADR 0019, the final reading of 22 Oct).
enum UnsignedEditKind() {
  card,
  note,
  path,
  step,
  pdf,
  studyset,
  answer,
  practice,
}

/// An edit in a private studyset written readable without the account's
/// signature (a device without the keys, while the studyset was made
/// private; or the instance): locked until the person, having seen it,
/// takes it in. Taken in, exactly this row is sealed, and only while it
/// still says [payload].
final class const UnsignedEdit({
  required final UnsignedEditKind kind,

  /// The table the row is in.
  required final String table,

  /// The row's id.
  required final String id,

  /// What it says, shortened, for the person to see; empty for none.
  required final String preview,

  /// Its payload as listed.
  required final ByteData payload,
}) with Equatable {
  @override
  List<Object?> get props => [
    kind,
    table,
    id,
    preview,
    Uint8List.sublistView(payload),
  ];
}
