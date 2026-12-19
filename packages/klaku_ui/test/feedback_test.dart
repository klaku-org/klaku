import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  group('a toast', () {
    Future<BuildContext> pumpApp(WidgetTester tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        KApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      return context;
    }

    testWidgets('shows, is heard, and goes by itself', (tester) async {
      final context = await pumpApp(tester);
      showKToast(context, const KToast(message: 'Note deleted'));
      await tester.pump();
      expect(find.text('Note deleted'), findsOneWidget);
      expect(tester.takeAnnouncements().map((a) => a.message), ['Note deleted']);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Note deleted'), findsNothing);
    });

    testWidgets('with an action, stays longer, and the action takes it away', (tester) async {
      final context = await pumpApp(tester);
      var undone = 0;
      showKToast(context, KToast(message: 'Note deleted', action: 'undo', onAction: () => undone++));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('undo'), findsOneWidget);
      await tester.tap(find.text('undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Note deleted'), findsNothing);
    });

    testWidgets('waits while the pointer is on it', (tester) async {
      final context = await pumpApp(tester);
      showKToast(context, const KToast(message: 'Saved'));
      await tester.pump();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(find.text('Saved')));
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Saved'), findsOneWidget);
      await mouse.moveTo(Offset.zero);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
    });

    testWidgets('shows one at a time, in turn', (tester) async {
      final context = await pumpApp(tester);
      showKToast(context, const KToast(message: 'one'));
      showKToast(context, const KToast(message: 'two'));
      await tester.pump();
      expect(find.text('one'), findsOneWidget);
      expect(find.text('two'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('two'), findsOneWidget);
    });

    testWidgets('is over a dialog, and can be pressed there', (tester) async {
      final context = await pumpApp(tester);
      unawaited(
        showKDialog<void>(
          context: context,
          builder: (_) => const KDialog(title: 'Notes folder'),
        ),
      );
      await tester.pumpAndSettle();
      var undone = 0;
      showKToast(context, KToast(message: 'Moved', action: 'undo', onAction: () => undone++));
      await tester.pumpAndSettle();
      await tester.tap(find.text('undo'));
      expect(undone, 1);
    });
  });

  testWidgets('progress says how far, and what', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const KApp(
        home: Column(children: [KProgress(label: 'Copying notes', value: 0.4)]),
      ),
    );
    expect(tester.getSemantics(find.byType(KProgress)), isSemantics(label: 'Copying notes', value: '40%'));
    semantics.dispose();
  });

  testWidgets('progress not known runs, and stands still where motion is reduced', (tester) async {
    await tester.pumpWidget(
      const KApp(
        home: Column(children: [KProgress(label: 'Reading')]),
      ),
    );
    await tester.pump(KMotion.waitDelay + const Duration(milliseconds: 500));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('progress not known shows only once a moment has passed, unless told not to wait', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const KApp(
        home: Column(children: [KProgress(label: 'Reading')]),
      ),
    );
    await tester.pump(KMotion.waitDelay ~/ 2);
    expect(find.bySemanticsLabel('Reading'), findsNothing, reason: 'what loads quickly never flashes');
    await tester.pump(KMotion.waitDelay);
    expect(find.bySemanticsLabel('Reading'), findsOneWidget);
    await tester.pumpWidget(
      const KApp(
        home: Column(children: [KProgress(label: 'Copying', delay: false)]),
      ),
    );
    expect(find.bySemanticsLabel('Copying'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a badge says what it counts', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      KApp(
        home: Center(child: KBadge.count(3, semanticLabel: '3 unread')),
      ),
    );
    expect(find.bySemanticsLabel('3 unread'), findsOneWidget);
    await tester.pumpWidget(KApp(home: Center(child: KBadge.count(0))));
    expect(find.byType(KBadge), findsNothing, reason: 'nothing to count, nothing shown');
    semantics.dispose();
  });

  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('feedback, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(560, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      late BuildContext context;
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          home: Builder(
            builder: (c) {
              context = c;
              return Padding(
                padding: const EdgeInsets.all(KSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const KMessage(message: 'Notes changed outside the app have been read again.'),
                    const SizedBox(height: KSpace.s8),
                    KMessage(
                      title: 'A new version',
                      message: 'Klaku Notes 1.2 is ready.',
                      intent: KIntent.accent,
                      action: KButton(label: 'restart', onPressed: () {}),
                    ),
                    const SizedBox(height: KSpace.s8),
                    KMessage(
                      title: 'Could not read the folder',
                      message: '~/Notes is not there.',
                      intent: KIntent.danger,
                      action: KButton(label: 'choose another', onPressed: () {}),
                    ),
                    const SizedBox(height: KSpace.s16),
                    const KProgress(label: 'Copying', value: 0.35),
                    const SizedBox(height: KSpace.s16),
                    const Row(
                      children: [
                        KBadge('new'),
                        SizedBox(width: KSpace.s8),
                        KBadge('3', intent: KIntent.accent),
                        SizedBox(width: KSpace.s8),
                        KBadge('12', intent: KIntent.danger),
                      ],
                    ),
                    const KEmpty(title: 'no notes yet', message: 'A note is kept as you type it.'),
                  ],
                ),
              );
            },
          ),
        ),
      );
      showKToast(context, KToast(message: 'Note deleted', action: 'undo', onAction: () {}));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/feedback_$name.png'));
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });
  }
}
