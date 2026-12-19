import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  testWidgets('a press that takes a while shows it, past a moment, and takes no second press', (tester) async {
    final semantics = tester.ensureSemantics();
    final done = Completer<void>();
    var pressed = 0;
    await tester.pumpWidget(
      KApp(
        home: Center(
          child: KButton(
            label: 'save',
            semanticIdentifier: 'save',
            onPressed: () {
              pressed++;
              return done.future;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('save'));
    await tester.pump(KMotion.busyDelay ~/ 2);
    expect(
      tester.getSemantics(find.bySemanticsIdentifier('save')).value,
      isEmpty,
      reason: 'not yet: a quick one would flicker',
    );
    await tester.pump(KMotion.busyDelay);
    expect(tester.getSemantics(find.bySemanticsIdentifier('save')).value, 'Working');
    await tester.tap(find.bySemanticsIdentifier('save'), warnIfMissed: false);
    expect(pressed, 1, reason: 'busy, a press does nothing');
    done.complete();
    await tester.pump();
    await tester.pump();
    expect(tester.getSemantics(find.bySemanticsIdentifier('save')).value, isEmpty);
    await tester.tap(find.text('save'));
    expect(pressed, 2);
    semantics.dispose();
  });

  testWidgets('what goes wrong is reported, and the button is free again', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      KApp(
        home: Center(
          child: KIconButton(
            icon: KIcons.refreshCw,
            tooltip: 'Refresh',
            onPressed: () async {
              pressed++;
              throw StateError('offline');
            },
          ),
        ),
      ),
    );
    await tester.tap(find.byType(KIconButton));
    await tester.pump();
    expect(tester.takeException(), isA<StateError>());
    await tester.tap(find.byType(KIconButton));
    await tester.pump();
    tester.takeException();
    expect(pressed, 2);
  });

  testWidgets('waiting on a dialog it opened, it shows nothing until the dialog is gone', (tester) async {
    final semantics = tester.ensureSemantics();
    final deleted = Completer<void>();
    await tester.pumpWidget(
      KApp(
        home: Builder(
          builder: (context) => Center(
            child: KButton(
              label: 'Delete',
              semanticIdentifier: 'delete',
              onPressed: () async {
                if (await showKConfirm(context, title: 'Delete?', confirmLabel: 'Yes')) await deleted.future;
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete?'), findsOneWidget, reason: 'settles: nothing runs behind the dialog');
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.getSemantics(find.bySemanticsIdentifier('delete')).value,
      'Working',
      reason: 'still deleting, its screen back on top',
    );
    deleted.complete();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('a press that returns nothing is done at once', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      KApp(
        home: Center(
          child: KCommandButton(icon: KIcons.plus, label: 'new', onPressed: () => pressed++),
        ),
      ),
    );
    await tester.tap(find.text('new'));
    await tester.tap(find.text('new'));
    expect(pressed, 2);
  });
}
