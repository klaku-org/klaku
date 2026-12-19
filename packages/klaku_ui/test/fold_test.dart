import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  List<KCommandButton> commands(List<String> pressed) => [
    for (final name in ['new', 'search', 'share', 'rename', 'move', 'archive', 'delete'])
      KCommandButton(icon: KIcons.plus, label: name, onPressed: () => pressed.add(name)),
  ];

  testWidgets('a command bar too narrow folds its last commands into a menu', (tester) async {
    final pressed = <String>[];
    await tester.pumpWidget(
      KApp(
        density: KDensity.compact,
        home: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(width: 260, child: KCommandBar(children: commands(pressed))),
        ),
      ),
    );
    expect(find.text('new'), findsOneWidget, reason: 'the first stay');
    expect(find.text('delete'), findsNothing, reason: 'the last fold');
    await tester.tap(find.text('more'));
    await tester.pumpAndSettle();
    expect(find.text('delete'), findsOneWidget);
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(pressed, ['delete']);
  });

  testWidgets('wide enough, nothing folds and there is no "more"', (tester) async {
    await tester.pumpWidget(
      KApp(
        density: KDensity.compact,
        home: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(width: 900, child: KCommandBar(children: commands([]))),
        ),
      ),
    );
    expect(find.text('delete'), findsOneWidget);
    expect(find.text('more'), findsNothing);
  });

  testWidgets('a selection bar folds its actions after the count', (tester) async {
    await tester.pumpWidget(
      KApp(
        density: KDensity.compact,
        home: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: 280,
            child: KSelectionBar(selection: KSelection<int>()..start(1), actions: commands([])),
          ),
        ),
      ),
    );
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('more'), findsOneWidget);
    expect(find.text('delete'), findsNothing);
  });

  testWidgets('segments that do not fit are a select of them', (tester) async {
    Widget segmented(double width) => KApp(
      density: KDensity.compact,
      home: Center(
        child: SizedBox(
          width: width,
          child: KSegmented<int>(
            label: 'Text size',
            segments: const [
              KSegment(value: 1, label: 'small'),
              KSegment(value: 2, label: 'medium'),
              KSegment(value: 3, label: 'large'),
              KSegment(value: 4, label: 'larger still'),
            ],
            selected: 2,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpWidget(segmented(600));
    expect(find.byType(KSelect<int>), findsNothing);
    expect(find.text('small'), findsOneWidget);
    await tester.pumpWidget(segmented(140));
    expect(find.byType(KSelect<int>), findsOneWidget);
    expect(find.text('medium'), findsOneWidget, reason: 'the chosen one shows');
    expect(find.text('small'), findsNothing);
  });
}
