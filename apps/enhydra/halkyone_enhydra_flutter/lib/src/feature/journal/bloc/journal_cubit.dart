import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';

/// The person's dreams, the newest night first, once read.
final class const JournalState({
  final bool loaded = false,
  final List<StoredDream> dreams = const [],
}) with Equatable {
  /// The dream [id], where it is kept and opens here.
  Dream? dreamOf(String id) {
    for (final stored in dreams) {
      if (stored.id == id) {
        return stored.dream;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [loaded, dreams];
}

/// Holds the person's dreams for the Journal, Today's morning card and
/// Profile's figures (ADR 0038, D14), read again whenever they change, here
/// or on another device; writes go through it.
class JournalCubit(final DreamRepository _dreams) extends Cubit<JournalState> {
  this : super(const JournalState());

  StreamSubscription<void>? _changes;

  /// Reads them again when asked while a read runs, once after it.
  late final _reads = CoalescingRunner(
    _read,
    onError: (error, stackTrace) =>
        log('The journal not read: $error', name: 'Journal'),
  );

  /// Reads them, and follows them.
  void open() {
    _changes = _dreams.changes.listen((_) => unawaited(_reads.run()));
    unawaited(_reads.run());
  }

  Future<void> _read() async {
    final dreams = await _dreams.all();
    if (!isClosed) {
      emit(JournalState(loaded: true, dreams: dreams));
    }
  }

  /// Keeps a new [dream] and returns its ID; throws `KeysMissing` where
  /// this device can't seal.
  Future<String> add(Dream dream) => _dreams.add(dream);

  /// Keeps the dream [id] as [dream]; throws `KeysMissing` where this
  /// device can't seal.
  Future<void> update(String id, Dream dream) => _dreams.update(id, dream);

  /// Deletes the dream [id].
  Future<void> delete(String id) => _dreams.delete(id);

  @override
  Future<void> close() {
    unawaited(_changes?.cancel());
    return super.close();
  }
}
