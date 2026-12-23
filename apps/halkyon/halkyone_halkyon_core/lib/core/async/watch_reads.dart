import 'dart:async';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;

/// [read]'s value now and after every event of [changes], for each listener
/// on its own: one read at a time, changes during a read making one more
/// after it rather than one each, so an older value never overtakes a newer
/// one. A failed read is logged under [logName] as reading [what] and
/// arrives as an error; the next change reads again.
Stream<T> watchReads<T>(
  Stream<void> changes,
  Future<T> Function() read, {
  required String what,
  required String logName,
}) => Stream.multi((listener) {
  var cancelled = false;
  final reads = CoalescingRunner(
    () async {
      if (cancelled) {
        return;
      }
      final value = await read();
      if (!cancelled) {
        listener.add(value);
      }
    },
    onError: (error, stackTrace) {
      log('Reading $what failed', name: logName, error: error);
      if (!cancelled) {
        listener.addError(error, stackTrace);
      }
    },
  );
  final subscription = changes.listen((_) => unawaited(reads.run()));
  listener.onCancel = () {
    cancelled = true;
    return subscription.cancel();
  };
  unawaited(reads.run());
});
