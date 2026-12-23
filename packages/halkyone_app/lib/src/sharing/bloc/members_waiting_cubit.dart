import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

/// How many things each member of a space waits on the person for, by
/// their handle (Halkyon's ADR 0065, D17), as the app's `count` reads them
/// through [_read]: nothing until read, and nothing where reading fails, as
/// a dot missing for a moment costs less than a screen saying so.
class MembersWaitingCubit(final Future<Map<String, int>> Function() _read)
    extends Cubit<Map<String, int>> {
  this : super(const {});

  /// Reads the counts again.
  Future<void> load() async {
    try {
      final counts = await _read();
      if (!isClosed) {
        emit({
          for (final MapEntry(:key, :value) in counts.entries)
            if (value > 0) key: value,
        });
      }
    } on Object catch (error) {
      log(
        'Reading what members wait for failed',
        name: 'Sharing',
        error: error,
      );
    }
  }
}
