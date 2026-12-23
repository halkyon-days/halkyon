import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

void main() {
  /// The handles asked of the instance, in order.
  late List<String> asked;

  /// The instance's answers: 'admin' reserved, 'broken' unanswered,
  /// everything else free.
  Future<HandleProblem?> check(String handle) async {
    asked.add(handle);
    return switch (handle) {
      'admin' => HandleProblem.reserved,
      'broken' => throw StateError('offline'),
      _ => null,
    };
  }

  setUp(() => asked = []);

  test('asks once typing pauses, only for the handle typed last', () {
    fakeAsync((async) {
      final cubit = HandleCheckCubit(check)
        ..typed('b')
        ..typed('be')
        ..typed('ben');
      expect(
        cubit.state,
        const HandleCheckState(handle: 'ben', check: HandleCheck.checking),
      );
      async.elapse(HandleCheckCubit.pause - const Duration(milliseconds: 1));
      expect(asked, isEmpty);

      async.elapse(const Duration(milliseconds: 1));
      expect(asked, ['ben']);
      expect(
        cubit.state,
        const HandleCheckState(handle: 'ben', check: HandleCheck.free),
      );
      unawaited(cubit.close());
    });
  });

  test('says why a handle is refused, for that handle only', () {
    fakeAsync((async) {
      final cubit = HandleCheckCubit(check)..typed(' @admin ');
      async.elapse(HandleCheckCubit.pause);

      expect(
        cubit.state,
        const HandleCheckState(
          handle: 'admin',
          check: HandleCheck.refused,
          problem: HandleProblem.reserved,
        ),
      );
      expect(cubit.state.refuses('@admin'), isTrue);
      expect(cubit.state.refuses('admin_2'), isFalse);
      unawaited(cubit.close());
    });
  });

  test("drops an answer for a handle that isn't typed any more", () {
    fakeAsync((async) {
      final slow = Completer<HandleProblem?>();
      final cubit = HandleCheckCubit((handle) {
        asked.add(handle);
        return handle == 'anna' ? slow.future : Future.value();
      })..typed('anna');
      async.elapse(HandleCheckCubit.pause);
      cubit.typed('anna_m');
      slow.complete(HandleProblem.taken);
      async.flushMicrotasks();

      expect(
        cubit.state,
        const HandleCheckState(handle: 'anna_m', check: HandleCheck.checking),
      );
      async.elapse(HandleCheckCubit.pause);
      expect(asked, ['anna', 'anna_m']);
      expect(cubit.state.check, HandleCheck.free);
      unawaited(cubit.close());
    });
  });

  test('asks nothing for nothing typed, nor again for the same handle', () {
    fakeAsync((async) {
      final cubit = HandleCheckCubit(check)..typed(' @ ');
      expect(cubit.state, const HandleCheckState());
      cubit.typed('ben');
      async.elapse(HandleCheckCubit.pause);
      cubit.typed('@ben ');
      async.elapse(HandleCheckCubit.pause);

      expect(asked, ['ben']);
      expect(cubit.state.check, HandleCheck.free);
      unawaited(cubit.close());
    });
  });

  test("takes the instance's suggestion as free without asking", () {
    fakeAsync((async) {
      final cubit = HandleCheckCubit(check, free: 'anna_m')..typed('anna_m');
      expect(
        cubit.state,
        const HandleCheckState(handle: 'anna_m', check: HandleCheck.free),
      );
      async.elapse(HandleCheckCubit.pause);
      expect(asked, isEmpty);
      unawaited(cubit.close());
    });
  });

  test("says nothing it doesn't know where the instance can't be asked", () {
    fakeAsync((async) {
      final cubit = HandleCheckCubit(check)..typed('broken');
      async.elapse(HandleCheckCubit.pause);

      expect(
        cubit.state,
        const HandleCheckState(handle: 'broken', check: HandleCheck.unknown),
      );
      expect(cubit.state.refuses('broken'), isFalse);
      unawaited(cubit.close());
    });
  });

  test('asks nothing once closed', () {
    fakeAsync((async) {
      unawaited((HandleCheckCubit(check)..typed('ben')).close());
      async.elapse(HandleCheckCubit.pause);
      expect(asked, isEmpty);
    });
  });
}
