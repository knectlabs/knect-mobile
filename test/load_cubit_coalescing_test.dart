import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:knect_mobile/core/async/async_value.dart';

void main() {
  test(
      'a burst queues one fresh read without concurrent requests or stale final data',
      () async {
    final first = Completer<int>();
    final second = Completer<int>();
    var reads = 0;
    final cubit = LoadCubit<int>(
        () => ++reads == 1 ? first.future : second.future,
        autoload: false);
    final initial = cubit.load();
    final refresh = cubit.load();
    final another = cubit.load();
    expect(reads, 1);
    first.complete(1);
    await Future<void>.delayed(Duration.zero);
    expect(reads, 2);
    expect(cubit.state.valueOrPrevious, 1);
    second.complete(2);
    await Future.wait([initial, refresh, another]);
    expect(reads, 2);
    expect((cubit.state as AsyncData<int>).value, 2);
    await cubit.close();
  });

  test('a failed read releases the load guard and permits retry', () async {
    var reads = 0;
    final cubit = LoadCubit<int>(() async {
      if (++reads == 1) throw StateError('offline');
      return 2;
    }, autoload: false);
    await cubit.load();
    expect(cubit.state, isA<AsyncError<int>>());
    await cubit.load();
    expect((cubit.state as AsyncData<int>).value, 2);
    await cubit.close();
    await cubit.load();
    expect(reads, 2);
  });

  test('closing during a read suppresses queued work and state emission',
      () async {
    final value = Completer<int>();
    var reads = 0;
    final cubit = LoadCubit<int>(() {
      reads++;
      return value.future;
    }, autoload: false);
    final load = cubit.load();
    cubit.load();
    await cubit.close();
    value.complete(1);
    await load;
    expect(reads, 1);
  });
}
