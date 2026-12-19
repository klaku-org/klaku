import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  testWidgets('a disabled button that says why is reached by Tab, and does nothing', (tester) async {
    await tester.pumpWidget(
      const KApp(
        density: KDensity.compact,
        home: Column(
          children: [
            KButton(label: 'plain', onPressed: null),
            KButton(label: 'sync', onPressed: null, disabledReason: 'No network, so nothing to sync with'),
          ],
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      Focus.of(tester.element(find.text('sync'))).hasFocus,
      isTrue,
      reason: 'the plain one is passed over, this one is not',
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
  });

  testWidgets('its reason is its tooltip, for a pointer and a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const KApp(
        density: KDensity.compact,
        home: Center(
          child: KIconButton(icon: KIcons.refreshCw, tooltip: 'Sync', onPressed: null, disabledReason: 'No network'),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(KSurface)),
      isSemantics(
        label: 'Sync',
        hint: 'No network',
        isButton: true,
        hasEnabledState: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(KIconButton)));
    await tester.pump(KMotion.hoverDelay + const Duration(milliseconds: 200));
    expect(find.text('No network'), findsOneWidget);
    await mouse.removePointer();
    semantics.dispose();
  });

  testWidgets('enabled, it shows its name and is not told a reason', (tester) async {
    await tester.pumpWidget(
      KApp(
        density: KDensity.compact,
        home: Center(
          child: KIconButton(icon: KIcons.refreshCw, tooltip: 'Sync', disabledReason: 'No network', onPressed: () {}),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(KIconButton)));
    await tester.pump(KMotion.hoverDelay + const Duration(milliseconds: 200));
    expect(find.text('Sync'), findsOneWidget);
    expect(find.text('No network'), findsNothing);
    await mouse.removePointer();
  });
}
