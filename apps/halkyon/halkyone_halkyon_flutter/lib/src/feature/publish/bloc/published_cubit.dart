import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';

/// Which of the person's studysets are out on Explore, by id, for the
/// library to mark them public: as the device last knew at once, then as
/// the instance says, and every publish and withdrawal after.
class PublishedCubit(
  final PublishRepository _publishing,
) extends Cubit<Set<String>> {
  this : super(const {}) {
    _subscription = _publishing.watchPublished().listen(emit);
    unawaited(refresh());
  }

  late final StreamSubscription<Set<String>> _subscription;

  /// Asks the instance again; what the device knew stands when it can't be
  /// reached.
  Future<void> refresh() async {
    try {
      await _publishing.refreshPublished();
    } on Object catch (error) {
      log('Asking what is published failed', name: 'Publish', error: error);
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
