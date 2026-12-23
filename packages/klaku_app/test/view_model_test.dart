import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

sealed class Said {}

class Done extends Said {
  Done(this.what);
  final String what;
}

class Failed extends Said {
  Failed(this.why);
  final Exception why;
}

class Counter extends KViewModel<Said> {
  var starts = 0;
  var disposals = 0;
  final gate = Completer<int>();

  @override
  Future<void> start() async => starts++;

  Future<int?> fetch() => run('fetch', () => gate.future, onError: Failed.new);

  Future<int?> fetchUnguarded() => run('fetch', () => gate.future);

  void say(String what) => tell(Done(what));

  @override
  void dispose() {
    disposals++;
    super.dispose();
  }
}

void main() {
  test('work run under a key is running until it ends, and listeners hear both', () async {
    final vm = Counter();
    var heard = 0;
    vm.addListener(() => heard++);
    final fetched = vm.fetch();
    expect(vm.running('fetch'), isTrue);
    expect(heard, 1);
    vm.gate.complete(3);
    expect(await fetched, 3);
    expect(vm.running('fetch'), isFalse);
    expect(heard, 2);
  });

  test('an exception in work becomes a notice, or is thrown on without one', () async {
    final vm = Counter();
    final told = vm.notices.first;
    final fetched = vm.fetch();
    vm.gate.completeError(Exception('offline'));
    expect(await fetched, isNull);
    expect(await told, isA<Failed>());

    final other = Counter();
    final thrown = other.fetchUnguarded();
    other.gate.completeError(Exception('offline'));
    await expectLater(thrown, throwsException);
  });

  test('once disposed, it notifies and tells nothing', () async {
    final vm = Counter();
    final fetched = vm.fetch();
    final told = <Said>[];
    vm.notices.listen(told.add);
    vm.dispose();
    vm.gate.complete(1);
    await fetched;
    vm.say('late');
    await pumpEventQueue();
    expect(told, isEmpty);
  });

  testWidgets('a scope that makes its view model starts it, shows its notices, and disposes it', (tester) async {
    late Counter vm;
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: ViewModelScope(
          create: () => vm = Counter(),
          builder: (context, viewModel) => Text('${viewModel.running('fetch')}'),
          // The notice's type, written here, is what types the scope's.
          toast: (context, Said notice) => KToast(
            message: switch (notice) {
              Done(:final what) => what,
              Failed() => 'failed',
            },
          ),
        ),
      ),
    );
    expect(vm.starts, 1);
    expect(find.text('false'), findsOneWidget);
    unawaited(vm.fetch());
    await tester.pump();
    expect(find.text('true'), findsOneWidget);

    vm.say('saved');
    await tester.pump();
    await tester.pump();
    expect(find.text('saved'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
    expect(vm.disposals, 1);
  });

  testWidgets('a scope given a view model neither starts nor disposes it', (tester) async {
    final vm = Counter();
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: ViewModelScope.value(value: vm, builder: (context, viewModel) => const SizedBox()),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    expect(vm.starts, 0);
    expect(vm.disposals, 0);
  });
}
