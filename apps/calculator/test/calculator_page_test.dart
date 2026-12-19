import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_page.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_view_model.dart';
import 'package:klaku_window/klaku_window.dart';

void main() {
  late CalculatorViewModel vm;

  Future<void> pumpPage(WidgetTester tester, {AppWindow window = const FramedWindow()}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    vm = CalculatorViewModel();
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: CalculatorPage(viewModel: vm, window: window),
      ),
    );
  }

  Future<void> tapKey(WidgetTester tester, String label) async {
    // The keypad is last: the answer line above may show the same figure.
    await tester.tap(find.text(label).last);
    await tester.pump();
  }

  testWidgets('works out a sum from the keypad onto the tape', (tester) async {
    await pumpPage(tester);
    for (final key in ['1', '2', '×', '4', '=']) {
      await tapKey(tester, key);
    }
    expect(find.text('12 × 4 = 48'), findsOneWidget);
    // And left up as the answer.
    expect(find.text('48'), findsOneWidget);
  });

  testWidgets('the keypad leaves the focus in the sum', (tester) async {
    await pumpPage(tester);
    await tapKey(tester, '7');
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('a key gives the focus back to the sum', (tester) async {
    await pumpPage(tester);
    final field = tester.widget<EditableText>(find.byType(EditableText)).focusNode;
    field.unfocus();
    await tester.pump();
    await tapKey(tester, '7');
    expect(field.hasFocus, isTrue);
  });

  testWidgets('typing and Enter work a sum out', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(EditableText), '6*7');
    await tester.pump();
    expect(find.text('42'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('6 × 7 = 42'), findsOneWidget);
    expect(vm.tape, hasLength(1));
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
  });

  testWidgets('the top-left key takes back a character while a sum is written', (tester) async {
    await pumpPage(tester);
    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
    await tapKey(tester, '1');
    await tapKey(tester, '2');
    await tester.tap(find.bySemanticsLabel('Backspace'));
    await tester.pump();
    expect(vm.input.text, '1');
    await tester.longPress(find.bySemanticsLabel('Backspace'));
    await tester.pump();
    expect(vm.input.text, '');
    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
  });

  testWidgets('Escape clears the sum', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(EditableText), '12');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(vm.input.text, '');
  });

  testWidgets('says why a sum has no answer', (tester) async {
    await pumpPage(tester);
    for (final key in ['1', '÷', '0', '=']) {
      await tapKey(tester, key);
    }
    expect(find.text("Can't divide by zero"), findsOneWidget);
  });

  testWidgets('a sum on the tape goes back into the sum', (tester) async {
    await pumpPage(tester);
    for (final key in ['2', '+', '2', '=']) {
      await tapKey(tester, key);
    }
    await tester.tap(find.text('2 + 2 = 4'));
    await tester.pump();
    expect(vm.input.text, '4');
  });

  testWidgets('a frameless window is moved and closed from the header', (tester) async {
    final window = _FakeWindow();
    await pumpPage(tester, window: window);
    // The band's empty left end: no title there, but it moves the window.
    await tester.tapAt(tester.getTopLeft(find.byType(WindowBar)) + const Offset(40, 12));
    expect(find.text('calculator'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Close'));
    expect(window.calls, ['move', 'close']);
  });

  testWidgets('a framed window has no close of its own', (tester) async {
    await pumpPage(tester);
    expect(find.bySemanticsLabel('Close'), findsNothing);
  });
}

class _FakeWindow implements AppWindow {
  final calls = <String>[];

  @override
  bool get frameless => true;

  @override
  bool makeSeeThrough() => false;

  @override
  void beginMove() => calls.add('move');

  @override
  void beginResize(WindowEdge edge) => calls.add('resize ${edge.name}');

  @override
  void close() => calls.add('close');
}
