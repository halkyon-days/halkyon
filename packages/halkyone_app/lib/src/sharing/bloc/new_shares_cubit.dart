import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// The shared spaces new to the person (Halkyon's ADR 0044, D40): someone else
/// made them a member, and they haven't seen it since. The Inbox lists them,
/// the Profile tab's badge counts them, and an app marks their items New
/// (Halkyon's library cards). Read as the person's data opens and after every
/// sync that merged something, as a share brings its space's rows; an instance
/// out of reach keeps what was read last.
class NewSharesCubit(
  final SharedSpaceGateway _spaces,

  /// What a sync merged, after which the spaces are read again.
  final Stream<void> _merges, {

  /// Hears every list of the person's spaces read, all of them (the
  /// Library's tabs, `SpaceOwnersCubit`).
  final void Function(List<SpaceInfo> spaces)? _onRead,
}) extends Cubit<List<SpaceInfo>> {
  this : super(const []) {
    _merged = _merges.listen((_) => unawaited(refresh()));
  }

  late final StreamSubscription<void> _merged;

  /// Whether [space] is new to the person; false for none.
  bool isNew(String? space) =>
      space != null && state.any((shared) => shared.id == space);

  /// Reads the spaces new to the person again.
  Future<void> refresh() async {
    try {
      final spaces = await _spaces.mine();
      _onRead?.call(spaces);
      final fresh = [
        for (final space in spaces)
          if (space.isNew) space,
      ];
      if (!isClosed) {
        emit(fresh);
      }
    } on Object {
      // Out of reach: what was read last stays.
    }
  }

  /// Marks [space] seen, as the person opened it; nothing for one not new.
  Future<void> seen(String space) async {
    if (!isNew(space)) {
      return;
    }
    emit([
      for (final shared in state)
        if (shared.id != space) shared,
    ]);
    try {
      await _spaces.markSeen(space);
    } on Object {
      // Out of reach: it is new again at the next reading, and seen then.
    }
  }

  /// Leaves [space], which someone shared with the person; whether it went.
  Future<bool> leave(String space) async {
    try {
      await _spaces.leave(space);
    } on Object {
      return false;
    }
    await refresh();
    return true;
  }

  @override
  Future<void> close() async {
    // Unawaited: a cancel future may never complete under a test's fake
    // clock (AGENTS.md, Testing).
    unawaited(_merged.cancel());
    await super.close();
  }
}
