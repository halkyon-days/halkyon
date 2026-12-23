import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_link.dart';

/// The editors paired to practise in (ADR 0082, D7), for Settings' card.
class PracticeLinkCubit(final PracticeLink _link)
    extends Cubit<PracticeLinkState> {
  this : super(_link.state) {
    _following = _link.states.listen(emit);
  }

  late final StreamSubscription<PracticeLinkState> _following;

  /// Ends the pairing [id].
  Future<void> unpair(String id) => _link.unpair(id);

  @override
  Future<void> close() async {
    await _following.cancel();
    await super.close();
  }
}
