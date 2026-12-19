import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

/// One screen, given its parts once, laid out according to input device and
/// width.
void main() {
  final searched = <String>[];
  var closed = 0;

  Widget screen({required KDensity density, bool sidebar = false}) => KApp(
    density: density,
    home: KPage(
      child: AppScreen(
        title: 'Trips',
        history: true,
        onBack: () {},
        onForward: null,
        trail: [KCrumb(label: 'Desktop', onPressed: () {}, semanticIdentifier: 'trail.Desktop')],
        search: AppSearch(placeholder: 'Search Trips', onChanged: searched.add),
        primary: KIconButton(
          icon: KIcons.plus,
          tooltip: 'Add here',
          primary: true,
          semanticIdentifier: 'add',
          onPressed: () {},
        ),
        actions: [KIconButton(icon: KIcons.ellipsis, tooltip: 'More', onPressed: () {})],
        sidebar: !sidebar
            ? null
            : (header) => KSidebar(
                label: 'Places',
                header: header,
                sections: [
                  KSidebarSection(
                    items: [KSidebarItem(label: 'Documents', icon: KIcons.folder, onPressed: () {})],
                  ),
                ],
              ),
        onClose: () => closed++,
        body: (context, heading) => Column(
          children: [
            ?heading,
            const Expanded(child: Text('the folder')),
          ],
        ),
      ),
    ),
  );

  Future<void> at(WidgetTester tester, double width, Widget app) async {
    tester.view.physicalSize = Size(width, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  Finder id(String identifier) =>
      find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == identifier);

  setUp(() {
    searched.clear();
    closed = 0;
  });

  testWidgets('under a finger: the top line, and search and the button at the foot', (tester) async {
    await at(tester, 390, screen(density: KDensity.comfortable, sidebar: true));
    expect(find.text('Trips'), findsOneWidget);
    expect(id('back'), findsOneWidget);
    expect(id('forward'), findsNothing, reason: 'a phone goes back, not on');
    expect(id('close'), findsNothing, reason: 'the system closes an app');
    expect(find.text('Documents'), findsNothing, reason: 'a phone’s places are its first screen');
    final field = tester.getRect(find.byType(KSearchField));
    final add = tester.getRect(id('add'));
    expect(field.top, greaterThan(600), reason: 'search is at the foot');
    expect(add.center.dy, closeTo(field.center.dy, 1), reason: 'beside what the screen makes');
  });

  testWidgets('a small window: one bar, the trail a menu, search a button, the sidebar over the content', (
    tester,
  ) async {
    await at(tester, 480, screen(density: KDensity.compact, sidebar: true));
    expect(id('back'), findsOneWidget);
    expect(id('forward'), findsOneWidget);
    expect(id('close'), findsOneWidget);
    expect(find.byType(KSearchField), findsNothing);
    expect(find.byType(KTrail), findsNothing);
    expect(find.text('Trips'), findsOneWidget, reason: 'the name is in the bar, not heading the content');
    expect(tester.getRect(id('add')).top, lessThan(40), reason: 'nothing at the foot under a pointer');

    await tester.tap(id('trail'));
    await tester.pumpAndSettle();
    expect(id('trail.Desktop'), findsOneWidget, reason: 'the folders above, in a menu');
    await tester.tapAt(const Offset(240, 500));
    await tester.pumpAndSettle();

    await tester.tap(id('search.open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'lis');
    expect(searched, ['lis']);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(KSearchField), findsNothing);
    expect(searched.last, '', reason: 'put away, the search is cleared');

    expect(find.text('Documents'), findsNothing);
    await tester.tap(id('sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Documents'), findsOneWidget);
  });

  testWidgets('a medium window: the trail whole, search a field, the title heading the content, places shut', (
    tester,
  ) async {
    await at(tester, 820, screen(density: KDensity.compact, sidebar: true));
    expect(find.byType(KTrail), findsOneWidget);
    expect(find.byType(KSearchField), findsOneWidget);
    expect(find.byType(KPageTitle), findsOneWidget, reason: 'the title heads the content');
    expect(find.text('Documents'), findsNothing);
    await tester.tap(id('close'));
    expect(closed, 1);
  });

  testWidgets('a large window: places open beside the content', (tester) async {
    await at(tester, 1280, screen(density: KDensity.compact, sidebar: true));
    expect(find.text('Documents'), findsOneWidget);
    expect(tester.getRect(find.byType(KSearchField)).width, 240);
  });
}
