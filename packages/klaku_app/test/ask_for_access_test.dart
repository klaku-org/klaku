import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';

void main() {
  Widget gate({required bool granted, required bool Function() has, VoidCallback? onAsk}) => Directionality(
    textDirection: TextDirection.ltr,
    child: AskForAccess(
      granted: granted,
      hasAccess: () async => has(),
      ask: () async => onAsk?.call(),
      builder: (context, ask) => GestureDetector(onTap: ask, child: const Text('allow')),
      child: const Text('files'),
    ),
  );

  testWidgets('an app with the access shows what it is at once', (tester) async {
    await tester.pumpWidget(gate(granted: true, has: () => true));
    expect(find.text('files'), findsOneWidget);
  });

  testWidgets('an app without it asks, then shows what it is once given it', (tester) async {
    var given = false;
    await tester.pumpWidget(gate(granted: false, has: () => given, onAsk: () => given = true));
    expect(find.text('allow'), findsOneWidget);
    await tester.tap(find.text('allow'));
    await tester.pump();
    expect(find.text('files'), findsOneWidget);
  });

  testWidgets('access given in the system\'s settings is seen as the app comes back', (tester) async {
    var given = false;
    await tester.pumpWidget(gate(granted: false, has: () => given));
    // Away in the system's settings, where the person gives it.
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    given = true;
    for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(find.text('files'), findsOneWidget);
  });
}
