import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

Future<void> pumpK(WidgetTester tester, Widget child, {KDensity density = KDensity.compact}) => tester.pumpWidget(
  KApp(
    themeMode: KThemeMode.light,
    density: density,
    home: Center(child: child),
  ),
);

bool ringShown(WidgetTester tester, Finder within) =>
    tester.widgetList<KFocusRing>(find.descendant(of: within, matching: find.byType(KFocusRing))).any((r) => r.visible);

void main() {
  group('KButton', () {
    testWidgets('a click and Enter press it; disabled, neither does', (tester) async {
      var presses = 0;
      await pumpK(tester, KButton(label: 'Save', onPressed: () => presses++));
      await tester.tap(find.text('Save'));
      expect(presses, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(presses, 2);

      await pumpK(tester, const KButton(label: 'Save', onPressed: null));
      await tester.tap(find.text('Save'));
      expect(presses, 2);
    });

    testWidgets('focus shows from the keyboard, not after a click', (tester) async {
      await pumpK(tester, KButton(label: 'Save', onPressed: () {}));
      final button = find.byType(KButton);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.down(tester.getCenter(button));
      await mouse.up();
      await tester.pump();
      expect(ringShown(tester, button), isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ringShown(tester, button), isTrue);
    });

    testWidgets('a screen reader hears a button with its words', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpK(tester, KButton(label: 'Save', onPressed: () {}));
      expect(
        tester.getSemantics(find.byType(KButton)),
        isSemantics(
          label: 'Save',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  testWidgets('an icon button is named by its tooltip, which shows on hover', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpK(tester, KIconButton(icon: KIcons.plus, tooltip: 'New note', onPressed: () {}));
    expect(find.bySemanticsLabel('New note'), findsOneWidget);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(KIconButton)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('New note'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a tooltip hangs under what it names, clear of it, and never takes its press', (tester) async {
    var pressed = 0;
    await pumpK(tester, KIconButton(icon: KIcons.plus, tooltip: 'New note', onPressed: () => pressed++));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(KIconButton)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byType(KIconButton));
    final label = tester.getRect(find.text('New note'));
    expect(label.top, greaterThanOrEqualTo(button.bottom + KTooltip.gap), reason: 'under it, not over it');
    expect(label.center.dx, moreOrLessEquals(button.center.dx, epsilon: 1), reason: 'centred on it');
    await mouse.down(tester.getCenter(find.byType(KIconButton)));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(pressed, 1);
  });

  testWidgets('a tooltip with no room under what it names goes over it', (tester) async {
    await tester.pumpWidget(
      KApp(
        home: Align(
          alignment: Alignment.bottomCenter,
          child: KIconButton(icon: KIcons.plus, tooltip: 'New note', onPressed: () {}),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.byType(KIconButton)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('New note')).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(KIconButton)).top - KTooltip.gap),
    );
  });

  testWidgets('a touch target is 48px on a phone, whatever it draws', (tester) async {
    await pumpK(tester, KCheckbox(value: false, onChanged: (_) {}), density: KDensity.comfortable);
    expect(tester.getSize(find.byType(KPressable)), const Size(48, 48));
  });

  group('toggles', () {
    testWidgets('a checkbox and a switch flip, and say so', (tester) async {
      final semantics = tester.ensureSemantics();
      var checked = false;
      var on = false;
      await pumpK(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KCheckbox(value: checked, label: 'Bold', onChanged: (v) => setState(() => checked = v)),
              KSwitch(value: on, semanticLabel: 'Wrap', onChanged: (v) => setState(() => on = v)),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Bold'));
      await tester.tap(find.byType(KSwitch));
      await tester.pumpAndSettle();
      expect((checked, on), (true, true));
      expect(
        tester.getSemantics(find.byType(KCheckbox)),
        isSemantics(
          label: 'Bold',
          hasCheckedState: true,
          isChecked: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.byType(KSwitch)),
        isSemantics(
          label: 'Wrap',
          hasToggledState: true,
          isToggled: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('a segmented control chooses one', (tester) async {
      var size = 'm';
      await pumpK(
        tester,
        StatefulBuilder(
          builder: (context, setState) => KSegmented<String>(
            segments: const [
              KSegment(value: 's', label: 'Small'),
              KSegment(value: 'm', label: 'Medium'),
              KSegment(value: 'l', label: 'Large'),
            ],
            selected: size,
            onChanged: (v) => setState(() => size = v),
          ),
        ),
      );
      await tester.tap(find.text('Large'));
      expect(size, 'l');
    });

    testWidgets('a swatch picker chooses a colour, named for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      KSwatchName? chosen;
      await pumpK(
        tester,
        KSwatchPicker<KSwatchName>(
          values: KSwatchName.values,
          selected: KSwatchName.butter,
          onSelected: (v) => chosen = v,
          colorOf: (v) => KSwatches.light[v].paper,
          labelOf: (v) => v.name,
        ),
      );
      await tester.tap(find.bySemanticsLabel('sky'));
      expect(chosen, KSwatchName.sky);
      expect(
        tester.getSemantics(find.bySemanticsLabel('butter')),
        isSemantics(
          label: 'butter',
          isSelected: true,
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
          hasSelectedState: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('KPageTitle', () {
    for (final density in [KDensity.compact, KDensity.comfortable]) {
      testWidgets('one header line: the actions centred on the title, the last icon on the gutter, $density', (
        tester,
      ) async {
        await tester.pumpWidget(
          KApp(
            themeMode: KThemeMode.light,
            density: density,
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 360,
                child: KPageTitle(
                  title: 'notes',
                  actions: [
                    KIconButton(icon: KIcons.search, tooltip: 'Search', onPressed: () {}),
                    KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        );
        final title = tester.getRect(find.text('notes'));
        final margin = KLayoutGrid.of(tester.element(find.text('notes'))).margin;
        expect(title.left, margin);
        expect(
          tester.getRect(find.byType(KIconButton).first).top,
          moreOrLessEquals(density == KDensity.compact ? 8 : 4, epsilon: 1),
          reason: 'a header band padded as tightly as Primer\'s dialog header',
        );
        for (final icon
            in find.byType(Icon).evaluate().map((e) => tester.getRect(find.byElementPredicate((x) => x == e)))) {
          expect(icon.center.dy, moreOrLessEquals(title.center.dy, epsilon: 0.5));
        }
        final last = tester.getRect(find.byType(Icon).last);
        // The glyph, centred in the box Icon is given.
        expect(last.center.dx + density.iconSize / 2, moreOrLessEquals(360 - margin, epsilon: 0.5));
      });
    }
  });

  group('KListRow', () {
    testWidgets('a click opens and a right click asks for a menu where it was', (tester) async {
      var opened = 0;
      Offset? menuAt;
      await pumpK(
        tester,
        SizedBox(
          width: 320,
          child: KListRow(
            title: const Text('Groceries'),
            subtitle: const Text('Oat milk, lemons'),
            meta: const Text('09:12'),
            onPressed: () => opened++,
            onContextMenu: (at) => menuAt = at,
          ),
        ),
      );
      await tester.tap(find.text('Groceries'));
      expect(opened, 1);
      final at = tester.getCenter(find.text('Oat milk, lemons'));
      await tester.tapAt(at, buttons: kSecondaryButton);
      expect(menuAt, at);
    });
  });

  group('KTextField', () {
    testWidgets('types, submits, and shows its placeholder only while empty', (tester) async {
      String? submitted;
      final controller = TextEditingController();
      await pumpK(
        tester,
        SizedBox(
          width: 240,
          child: KTextField(controller: controller, placeholder: 'Search', onSubmitted: (v) => submitted = v),
        ),
      );
      expect(find.text('Search'), findsOneWidget);
      await tester.enterText(find.byType(KTextField), 'groc');
      await tester.pump();
      expect(find.text('Search'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(submitted, 'groc');
    });

    testWidgets('a right click offers cut, copy and paste', (tester) async {
      final controller = TextEditingController(text: 'oat milk');
      await pumpK(tester, SizedBox(width: 240, child: KTextField(controller: controller)));
      await tester.tap(find.byType(KTextField), kind: PointerDeviceKind.mouse);
      await tester.pump();
      controller.selection = const TextSelection(baseOffset: 0, extentOffset: 3);
      await tester.pump();
      await tester.tapAt(
        tester.getCenter(find.byType(EditableText)),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.byType(KTextContextMenu), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Cut'), findsOneWidget);
      final menu = tester.getSize(
        find.descendant(of: find.byType(KTextContextMenu), matching: find.byType(IntrinsicWidth)),
      );
      expect(
        menu.height,
        lessThan(5 * KMenuSizes.itemHeight(KDensity.compact) + KSpace.s16),
        reason: 'as tall as its items, not the window',
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('a right click into it shows no handles, which are for a finger', (tester) async {
      await pumpK(
        tester,
        SizedBox(
          width: 240,
          child: KTextField(controller: TextEditingController(text: 'lisbon')),
        ),
      );
      await tester.tapAt(
        tester.getCenter(find.byType(EditableText)),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.byType(KTextContextMenu), findsOneWidget);
      final editable = tester.state<EditableTextState>(find.byType(EditableText));
      expect(editable.selectionOverlay?.handlesAreVisible ?? false, isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('shows an error under it', (tester) async {
      await pumpK(tester, const SizedBox(width: 240, child: KTextField(errorText: 'Choose a folder.')));
      expect(find.text('Choose a folder.'), findsOneWidget);
    });
  });

  group('KMenuAnchor', () {
    Widget menu({required void Function(String) did}) => KMenuAnchor(
      alignEnd: true,
      items: [
        KMenuItem(label: 'Notes list', onPressed: () => did('list')),
        const KMenuDivider(),
        KMenuItem(label: 'Delete note', danger: true, onPressed: () => did('delete')),
      ],
      builder: (context, controller, _) => KIconButton(
        icon: KIcons.ellipsis,
        tooltip: 'Menu',
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );

    testWidgets('an item closes the menu and does its thing', (tester) async {
      final done = <String>[];
      await pumpK(tester, menu(did: done.add));
      await tester.tap(find.byType(KIconButton));
      await tester.pumpAndSettle();
      expect(find.text('Notes list'), findsOneWidget);
      await tester.tap(find.text('Delete note'));
      await tester.pumpAndSettle();
      expect(done, ['delete']);
      expect(find.text('Notes list'), findsNothing);
    });

    testWidgets('opened by the keyboard, it takes focus, and Escape gives it back', (tester) async {
      final done = <String>[];
      await pumpK(tester, menu(did: done.add));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(done, ['delete'], reason: 'the first item had focus; down went to the next');

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Notes list'), findsNothing);
      expect(ringShown(tester, find.byType(KIconButton)), isTrue, reason: 'focus went back to the button');
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('a context menu opens where it is asked to', (tester) async {
      final controller = KMenuController();
      await pumpK(
        tester,
        KMenuAnchor(
          controller: controller,
          items: [KMenuItem(label: 'Open', onPressed: () {})],
          child: const SizedBox(width: 300, height: 300),
        ),
      );
      controller.openAt(const Offset(100, 120));
      await tester.pumpAndSettle();
      final panel = tester.getRect(find.ancestor(of: find.text('Open'), matching: find.byType(IntrinsicWidth)).first);
      expect(panel.topLeft, const Offset(100, 120));
    });

    testWidgets('back closes a menu open, and only then leaves the page', (tester) async {
      final controller = KMenuController();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(KApp(navigatorKey: navigator, home: const Text('first')));
      navigator.currentState!.push(
        KPageRoute<void>(
          builder: (_) => KMenuAnchor(
            controller: controller,
            items: [KMenuItem(label: 'Open', onPressed: () {})],
            child: const Text('second'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.openAt(const Offset(100, 120));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsNothing);
      expect(find.text('second'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('first'), findsOneWidget);
    });
  });

  group('dialogs', () {
    testWidgets('a confirmation answers yes, no, or no on Escape', (tester) async {
      final answers = <bool>[];
      await pumpK(
        tester,
        Builder(
          builder: (context) => KButton(
            label: 'Delete',
            onPressed: () async => answers.add(
              await showKConfirm(
                context,
                title: 'Delete this note?',
                confirmLabel: 'Delete',
                cancelLabel: 'Keep',
                danger: true,
              ),
            ),
          ),
        ),
      );
      Future<void> ask() async {
        await tester.tap(find.text('Delete').first);
        await tester.pumpAndSettle();
        expect(find.text('Delete this note?'), findsOneWidget);
      }

      await ask();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      await ask();
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      await ask();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(answers, [true, false, false]);
    });
  });

  group('KSurface', () {
    testWidgets('disabled, it fades; only read, it draws its selection and takes no presses', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpK(
        tester,
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KSurface(onPressed: null, child: Text('Off')),
            KSurface(onPressed: null, pressable: false, selected: true, child: Text('Read')),
          ],
        ),
      );
      double opacityOf(String text) =>
          tester.widget<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first).opacity;
      expect(opacityOf('Off'), 0.4);
      expect(find.ancestor(of: find.text('Read'), matching: find.byType(KPressable)), findsNothing);
      expect(tester.getSemantics(find.text('Read')), isSemantics(label: 'Read', isSelected: true));
      semantics.dispose();
    });
  });

  group('tiles', () {
    testWidgets("a bare tile is a button named by what it holds, written in its ground's ink", (tester) async {
      final semantics = tester.ensureSemantics();
      var pressed = 0;
      await pumpK(
        tester,
        SizedBox.square(
          dimension: 64,
          child: KTile(
            swatch: KSwatchName.graphite,
            onPressed: () => pressed++,
            child: const Center(child: Text('7')),
          ),
        ),
      );
      await tester.tap(find.text('7'));
      expect(pressed, 1);
      expect(
        tester.getSemantics(find.byType(KTile)),
        isSemantics(
          label: '7',
          isButton: true,
          hasTapAction: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(
        DefaultTextStyle.of(tester.element(find.text('7'))).style.color,
        KSwatches.light[KSwatchName.graphite].ink,
      );
      semantics.dispose();
    });

    testWidgets('a tile held does what it does when held, not what a tap does', (tester) async {
      final done = <String>[];
      await pumpK(
        tester,
        SizedBox.square(
          dimension: 64,
          child: KTile(
            onPressed: () => done.add('tap'),
            onLongPress: () => done.add('held'),
            child: const Center(child: Text('⌫')),
          ),
        ),
      );
      await tester.longPress(find.text('⌫'));
      await tester.tap(find.text('⌫'));
      expect(done, ['held', 'tap']);
    });

    testWidgets('a tap and Enter open it; a right click asks for a menu where it was', (tester) async {
      var opened = 0;
      Offset? menuAt;
      await pumpK(
        tester,
        SizedBox.square(
          dimension: 160,
          child: KAppTile(
            label: 'Messages',
            icon: KIcons.messageSquare,
            swatch: KSwatchName.sky,
            onPressed: () => opened++,
            onContextMenu: (at) => menuAt = at,
          ),
        ),
      );
      await tester.tap(find.byType(KTile));
      expect(opened, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ringShown(tester, find.byType(KTile)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(opened, 2);

      final at = tester.getCenter(find.byType(KTile)) + const Offset(10, 20);
      await tester.tapAt(at, buttons: kSecondaryButton);
      expect(menuAt, at);
    });

    testWidgets('every tile shows its name at its foot; a small one its icon at its top corner', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpK(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 160,
              child: KAppTile(label: 'Calendar', icon: KIcons.calendar, swatch: KSwatchName.sage, onPressed: () {}),
            ),
            SizedBox.square(
              dimension: 76,
              child: KAppTile(
                label: 'Messages',
                icon: KIcons.messageSquare,
                count: 2,
                size: KTileSize.small,
                swatch: KSwatchName.sky,
                onPressed: () {},
              ),
            ),
          ],
        ),
      );
      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);
      final tile = tester.getRect(find.widgetWithText(KTile, 'Messages'));
      final icon = tester.getRect(find.byIcon(KIcons.messageSquare));
      expect(icon.topLeft - tile.topLeft, const Offset(KSpace.s8, KSpace.s8));
      expect(tester.getRect(find.text('Messages')).bottom, tile.bottom - KSpace.s8);
      expect(find.bySemanticsLabel('Messages, 2 new'), findsOneWidget);
      expect(find.bySemanticsLabel('Calendar'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('KKeys', () {
    // Two rows on 4 columns: a b c d, then a half-key gap, e, f, and a
    // wide backspace that repeats.
    Future<List<String>> pumpKeys(WidgetTester tester, {VoidCallback? onHeld}) async {
      final typed = <String>[];
      KKey letter(String l) => KKey(
        label: l,
        semanticIdentifier: 'key.$l',
        span: 2,
        onPressed: () => typed.add(l),
        onHeld: l == 'a' ? onHeld : null,
        child: Text(l),
      );
      await pumpK(
        tester,
        SizedBox(
          width: 8 * 40 + 7 * 4,
          child: KKeys(
            columns: 8,
            rowHeight: 40,
            rows: [
              [letter('a'), letter('b'), letter('c'), letter('d')],
              [
                const KKey.gap(),
                letter('e'),
                letter('f'),
                KKey(
                  label: 'Backspace',
                  span: 3,
                  kind: KKeyKind.function,
                  repeats: true,
                  onPressed: () => typed.add('⌫'),
                  child: const Text('⌫'),
                ),
              ],
            ],
          ),
        ),
      );
      return typed;
    }

    testWidgets('a key is pressed as the finger lifts; between keys, the nearest is', (tester) async {
      final typed = await pumpKeys(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('b')));
      expect(typed, isEmpty);
      await gesture.up();
      // The gap between b and c, nearer c; the half key before e.
      await tester.tapAt(tester.getTopRight(find.byType(KSurface).at(1)) + const Offset(3, 0));
      await tester.tapAt(tester.getTopLeft(find.byType(KSurface).at(4)) + const Offset(-10, 20));
      expect(typed, ['b', 'c', 'e']);
    });

    testWidgets('a finger that slides to the next key presses that one', (tester) async {
      final typed = await pumpKeys(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('b')));
      await gesture.moveTo(tester.getCenter(find.text('c')));
      await tester.pump();
      final c = tester.widget<KSurface>(find.ancestor(of: find.text('c'), matching: find.byType(KSurface)));
      expect(c.states, contains(WidgetState.pressed));
      await gesture.up();
      expect(typed, ['c']);
    });

    testWidgets('a pressed key is filled with the accent', (tester) async {
      await pumpKeys(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('a')));
      await tester.pumpAndSettle();
      expect(DefaultTextStyle.of(tester.element(find.text('a'))).style.color, KColors.light.onAccent);
      await gesture.up();
    });

    testWidgets('under a mouse, the key pointed at is washed, and a click presses it', (tester) async {
      final typed = await pumpKeys(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('c')));
      await tester.pump();
      KSurface surfaceOf(String text) =>
          tester.widget<KSurface>(find.ancestor(of: find.text(text), matching: find.byType(KSurface)));
      expect(surfaceOf('c').states, {WidgetState.hovered});
      expect(surfaceOf('b').states, isEmpty);
      await mouse.down(tester.getCenter(find.text('c')));
      await mouse.up();
      expect(typed, ['c']);
    });

    testWidgets('backspace held repeats; a key held does what it does held, not pressed', (tester) async {
      var held = 0;
      final typed = await pumpKeys(tester, onHeld: () => held++);
      final backspace = await tester.startGesture(tester.getCenter(find.text('⌫')));
      expect(typed, ['⌫']);
      await tester.pump(KKeys.hold + KKeys.every * 3);
      await backspace.up();
      expect(typed, ['⌫', '⌫', '⌫', '⌫']);

      final a = await tester.startGesture(tester.getCenter(find.text('a')));
      await tester.pump(KKeys.hold);
      await a.up();
      expect(held, 1);
      expect(typed, hasLength(4));
    });

    testWidgets('each key is a button to a screen reader, and never takes the focus', (tester) async {
      final semantics = tester.ensureSemantics();
      final typed = await pumpKeys(tester);
      expect(tester.getSemantics(find.text('⌫')), isSemantics(label: 'Backspace', isButton: true, hasTapAction: true));
      tester.semantics.tap(find.semantics.byPredicate((node) => node.identifier == 'key.e'));
      expect(typed, ['e']);
      expect(find.descendant(of: find.byType(KKeys), matching: find.byType(Focus)), findsNothing);
      semantics.dispose();
    });
  });

  group('KGrid', () {
    test('the layout grid steps up its columns with the window; its margin is two gutters', () {
      expect(KLayoutGrid.forWidth(360), const KLayoutGrid(columns: 4, gutter: 8, margin: 16));
      expect(KLayoutGrid.forWidth(800), const KLayoutGrid(columns: 8, gutter: 16, margin: 32));
      expect(KLayoutGrid.forWidth(1440), const KLayoutGrid(columns: 12, gutter: 16, margin: 32));
      const grid = KLayoutGrid(columns: 4, gutter: 8, margin: 16);
      expect(grid.columnWidth(328), 76);
      expect(grid.span(2, 328), 160);
    });

    test('it packs each item in the first place it fits', () {
      (int, int) span(KTileSize size) => (size.columns, size.rows);
      expect(
        KGrid.place([
          for (final s in [
            KTileSize.medium,
            KTileSize.small,
            KTileSize.small,
            KTileSize.small,
            KTileSize.small,
            KTileSize.wide,
            KTileSize.small,
          ])
            span(s),
        ], columns: 4),
        [(0, 0), (2, 0), (3, 0), (2, 1), (3, 1), (0, 2), (0, 4)],
      );
      // A medium tile with no room beside the one before goes under it, and
      // a small tile after it fills the gap it left.
      expect(
        KGrid.place([
          for (final s in [KTileSize.small, KTileSize.medium, KTileSize.medium, KTileSize.small]) span(s),
        ], columns: 4),
        [(0, 0), (1, 0), (0, 2), (3, 0)],
      );
    });

    testWidgets('on a phone, square cells on the layout grid, as tall as the tiles need', (tester) async {
      await pumpK(
        tester,
        density: KDensity.comfortable,
        SizedBox(
          width: 348,
          child: KGrid(
            children: [
              KAppTile(label: 'Calendar', swatch: KSwatchName.sage),
              KAppTile(label: 'Phone', size: KTileSize.small, swatch: KSwatchName.stone),
              KAppTile(label: 'Music', size: KTileSize.wide, swatch: KSwatchName.lilac),
            ],
          ),
        ),
      );
      // Four columns, the layout grid's 8px gutter: cells of (348 - 3 × 8) / 4 = 81.
      expect(tester.getSize(find.byType(KGrid)), const Size(348, 81 * 4 + 8 * 3));
      expect(tester.getSize(find.widgetWithText(KTile, 'Calendar')), const Size(170, 170));
      expect(
        tester.getTopLeft(find.widgetWithText(KTile, 'Music')) - tester.getTopLeft(find.byType(KGrid)),
        const Offset(0, 178),
      );
    });

    testWidgets('rows that fill share the height; rows of an extent are that tall; a cell spans what it says', (
      tester,
    ) async {
      await pumpK(
        tester,
        SizedBox(
          width: 204,
          height: 152,
          child: KGrid(
            columns: 4,
            gap: KLayoutGrid.tight,
            rows: KGridRows.fill,
            children: [
              for (final key in ['7', '8', '9', '÷', '4', '5', '6', '×'])
                KTile(size: KTileSize.small, child: Text(key)),
            ],
          ),
        ),
      );
      // Four columns of (204 - 3 × 4) / 4 = 48, two rows of (152 - 4) / 2 = 74.
      expect(tester.getSize(find.widgetWithText(KTile, '7')), const Size(48, 74));
      expect(
        tester.getTopLeft(find.widgetWithText(KTile, '×')) - tester.getTopLeft(find.byType(KGrid)),
        const Offset(156, 78),
      );

      await pumpK(
        tester,
        const SizedBox(
          width: 204,
          child: KGrid(
            columns: 4,
            gap: KLayoutGrid.tight,
            rows: KGridRows.extent(40),
            children: [
              KGridCell(columns: 3, child: Text('wide')),
              Text('one'),
              KGridCell(columns: 4, rows: 2, child: Text('block')),
            ],
          ),
        ),
      );
      expect(tester.getSize(find.byType(KGrid)), const Size(204, 40 * 3 + 4 * 2));
      expect(tester.getSize(find.text('wide')), const Size(48 * 3 + 4 * 2, 40));
      expect(tester.getTopLeft(find.text('one')) - tester.getTopLeft(find.byType(KGrid)), const Offset(156, 0));
      expect(tester.getSize(find.text('block')), const Size(204, 84));
    });

    testWidgets('rows that size to their content are as tall as their tallest item', (tester) async {
      await pumpK(
        tester,
        SizedBox(
          width: 204,
          child: KGrid(
            columns: 4,
            gap: KLayoutGrid.tight,
            rows: KGridRows.content,
            children: [
              const KGridCell(columns: 2, child: SizedBox(height: 30, child: Text('short'))),
              const KGridCell(columns: 2, child: SizedBox(height: 60, child: Text('tall'))),
              KGridCell(columns: 3, child: Container(key: const Key('next'))),
            ],
          ),
        ),
      );
      expect(tester.getSize(find.byType(KGrid)).height, 60 + 4 + 0);
      expect(
        tester.getSize(find.ancestor(of: find.text('short'), matching: find.byType(KGridCell))),
        const Size(100, 60),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('next'))) - tester.getTopLeft(find.byType(KGrid)),
        const Offset(0, 64),
      );
    });

    testWidgets('items with a least width span the columns it takes', (tester) async {
      await pumpK(
        tester,
        density: KDensity.comfortable,
        SizedBox(
          width: 348,
          child: KGrid(
            rows: KGridRows.content,
            itemWidth: 120,
            children: [
              for (final n in ['a', 'b', 'c']) SizedBox(height: 20, child: Text(n)),
            ],
          ),
        ),
      );
      // Columns of 81: 120 takes two, so two to a row.
      expect(tester.getSize(find.text('a')).width, 170);
      expect(tester.getTopLeft(find.text('c')) - tester.getTopLeft(find.byType(KGrid)), const Offset(0, 28));
    });

    testWidgets('a span is as wide as its columns; the narrowest keeps a screen from squeezing', (tester) async {
      await pumpK(
        tester,
        density: KDensity.comfortable,
        const SizedBox(
          width: 568,
          child: KSpan(columns: 4, child: SizedBox(height: 10, child: Text('four'))),
        ),
      );
      // 568 inside 16px margins is 600 wide: eight columns of (568 - 7 × 16) / 8 = 57.
      expect(tester.getSize(find.text('four')).width, 57 * 4 + 16 * 3);

      await pumpK(
        tester,
        const SizedBox(
          width: 120,
          height: 40,
          child: KNarrowest(child: SizedBox.expand(child: Text('wide'))),
        ),
      );
      expect(tester.getSize(find.text('wide')).width, KLayoutGrid.narrowest);
    });
  });

  group('KList', () {
    testWidgets('tiles a gutter apart inside a margin all round; plain rows ruled from the header down', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const butter = KSwatchName.butter;
      await tester.pumpWidget(
        KApp(
          themeMode: KThemeMode.light,
          density: KDensity.comfortable,
          home: KList.of([
            KListRow(swatch: butter, title: const Text('one')),
            KListRow(swatch: butter, title: const Text('two')),
          ]),
        ),
      );
      // A phone: a gutter of 8, a margin of 16.
      final one = tester.getRect(find.widgetWithText(KSurface, 'one'));
      final two = tester.getRect(find.widgetWithText(KSurface, 'two'));
      expect(one.left, 16);
      expect(one.right, 360 - 16);
      expect(one.top, 16);
      expect(two.top - one.bottom, 8);

      await tester.pumpWidget(
        KApp(
          themeMode: KThemeMode.light,
          home: KList.of([KListRow(title: const Text('plain'))]),
        ),
      );
      expect(find.byType(KDivider), findsOneWidget);
    });
  });

  testWidgets('a pager builds the next page before a swipe, and keeps each page built', (tester) async {
    final built = <String>[];
    final pager = KPagerController();
    final scroll = ScrollController();
    Widget page(String name) => Builder(
      builder: (context) {
        built.add(name);
        return ListView(
          controller: name == 'one' ? scroll : null,
          children: [for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('$name $i'))],
        );
      },
    );
    await tester.pumpWidget(
      KApp(
        home: KPager(controller: pager, children: [page('one'), page('two'), page('three')]),
      ),
    );
    expect(built, ['one', 'two'], reason: 'the page beside the shown one is ready');

    scroll.jumpTo(300);
    built.clear();
    pager.show(2);
    await tester.pumpAndSettle();
    pager.show(0);
    await tester.pumpAndSettle();
    expect(built, ['three'], reason: 'only the page never yet near is built');
    expect(scroll.offset, 300, reason: 'a page out of view keeps where it was');
  });

  testWidgets('a pager is scrolled a page by an agent, by its name', (tester) async {
    final semantics = tester.ensureSemantics();
    final shown = <int>[];
    await tester.pumpWidget(
      KApp(
        home: KPager(semanticIdentifier: 'pages', onChanged: shown.add, children: const [Text('one'), Text('two')]),
      ),
    );
    final pages = tester.getSemantics(find.bySemanticsIdentifier('pages'));
    pages.owner!.performAction(pages.id, SemanticsAction.scrollLeft);
    await tester.pumpAndSettle();
    pages.owner!.performAction(pages.id, SemanticsAction.scrollLeft);
    await tester.pumpAndSettle();
    expect(shown, [1], reason: 'on to the next, and no further than the last');
    pages.owner!.performAction(pages.id, SemanticsAction.scrollRight);
    await tester.pumpAndSettle();
    expect(shown, [1, 0]);
    semantics.dispose();
  });

  testWidgets('a frosted surface blurs a picture behind it, and is solid where transparency is off', (tester) async {
    final picture = MemoryImage(Uint8List(1));
    Future<bool> frosted({ImageProvider? image, bool transparency = true, KContrast? contrast}) async {
      await tester.pumpWidget(
        KApp(
          transparency: transparency,
          contrast: contrast,
          home: KWallpaper(
            image: image,
            child: const KFrosted(child: Text('every app')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return find.byType(BackdropFilter).evaluate().isNotEmpty;
    }

    expect(await frosted(image: picture), isTrue);
    expect(await frosted(), isFalse, reason: 'no picture to frost');
    expect(await frosted(image: picture, transparency: false), isFalse, reason: 'the person turned it off');
    expect(
      await frosted(image: picture, contrast: KContrast.high),
      isFalse,
      reason: 'high contrast is solid',
    );
    await tester.pumpWidget(const KApp(home: KFrosted(child: Text('every app'))));
    expect(find.byType(BackdropFilter), findsNothing, reason: 'no wallpaper at all');
  });

  testWidgets('in a see-through window a frosted surface lets the desktop through, and the window is not filled', (
    tester,
  ) async {
    Future<List<Color>> fills({bool seeThrough = true, bool transparency = true}) async {
      await tester.pumpWidget(
        KApp(
          seeThrough: seeThrough,
          transparency: transparency,
          home: const KFrosted(child: Text('places')),
        ),
      );
      await tester.pumpAndSettle();
      return [
        for (final box in tester.widgetList<ColoredBox>(
          find.ancestor(of: find.text('places'), matching: find.byType(ColoredBox)),
        ))
          box.color,
      ];
    }

    expect((await fills()).map((c) => c.a), [
      closeTo(KFrosted.windowTint, 0.01),
    ], reason: 'the tint alone, nothing under it');
    expect(find.byType(BackdropFilter), findsNothing, reason: 'the compositor blurs, if it does');
    expect((await fills(transparency: false)).map((c) => c.a), [1.0], reason: 'solid where transparency is off');
    expect((await fills(seeThrough: false)).map((c) => c.a), [1.0, 1.0], reason: 'a window filled, and solid on it');
  });

  testWidgets('a sidebar page in a see-through window is clear behind the sidebar alone', (tester) async {
    await tester.pumpWidget(
      KApp(
        seeThrough: true,
        home: KSidebarPage(
          sidebar: KSidebar(
            label: 'Places',
            sections: [
              KSidebarSection(
                items: [KSidebarItem(label: 'Desktop', icon: KIcons.layoutGrid, onPressed: () {})],
              ),
            ],
          ),
          child: const Text('folder'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double alphaUnder(String text) =>
        tester.widget<ColoredBox>(find.ancestor(of: find.text(text), matching: find.byType(ColoredBox)).first).color.a;
    expect(alphaUnder('Desktop'), closeTo(KFrosted.windowTint, 0.01), reason: 'the sidebar frosted');
    expect(alphaUnder('folder'), 1.0, reason: 'what is beside it solid');
  });

  testWidgets('a sidebar shuts by its toggle, and shut it is out of the way', (tester) async {
    var open = true;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => KApp(
          home: KSidebarPage(
            open: open,
            sidebar: KSidebar(
              label: 'Places',
              header: KSidebarToggle(open: true, onPressed: () => setState(() => open = false)),
              sections: [
                KSidebarSection(
                  items: [KSidebarItem(label: 'Desktop', icon: KIcons.layoutGrid, onPressed: () {})],
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!open) KSidebarToggle(open: false, onPressed: () => setState(() => open = true)),
                const Text('folder'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Desktop'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Hide the sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Desktop'), findsNothing, reason: 'gone once it has slid away');
    expect(tester.getTopLeft(find.text('folder')).dx, 0, reason: 'the page has the window');
    await tester.tap(find.bySemanticsLabel('Show the sidebar'));
    await tester.pumpAndSettle();
    expect(find.text('Desktop'), findsOneWidget);
    expect(tester.getTopLeft(find.text('folder')).dx, KSidebarPage.defaultWidth);
  });

  testWidgets("a table's lead scrolls away and its header stays", (tester) async {
    await pumpK(
      tester,
      SizedBox(
        width: 600,
        height: 400,
        child: KTable<int>(
          lead: const KPageTitle(title: 'Trips', underBar: true),
          columns: [KColumn(label: 'Name', cell: (_, i) => Text('File $i'))],
          rows: [for (var i = 0; i < 60; i++) i],
        ),
      ),
    );
    final headerAt = tester.getTopLeft(find.text('Name')).dy;
    expect(tester.getTopLeft(find.text('Trips')).dy, lessThan(headerAt), reason: 'the title heads the table');
    await tester.drag(find.text('File 3'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Trips'), findsNothing, reason: 'scrolled away with the rows');
    expect(
      tester.getTopLeft(find.text('Name')).dy - tester.getTopLeft(find.byType(KTable<int>)).dy,
      lessThan(KSpace.s16),
      reason: 'the header pinned at the top',
    );
  });

  testWidgets('a measure centres content on a wide window and leaves a narrow one be', (tester) async {
    late KLayoutGrid wide;
    late KLayoutGrid narrow;
    await pumpK(
      tester,
      Column(
        children: [
          SizedBox(
            width: 760,
            child: KMeasure(
              maxWidth: 400,
              child: Builder(builder: (context) => Text('${wide = KLayoutGrid.of(context)}')),
            ),
          ),
          SizedBox(
            width: 300,
            child: KMeasure(
              maxWidth: 400,
              child: Builder(builder: (context) => Text('${narrow = KLayoutGrid.of(context)}')),
            ),
          ),
        ],
      ),
    );
    expect(wide.margin, 180, reason: 'the room beside the measure is margin');
    expect(
      narrow.margin,
      KLayoutGrid.forWidth(300).margin,
      reason: 'narrower than the measure, the margin is the grid\'s',
    );
  });

  testWidgets('a tile over a picture is stained glass, and its swatch, solid, where transparency is off', (
    tester,
  ) async {
    final picture = MemoryImage(Uint8List(1));
    Future<bool> glass({ImageProvider? image, bool transparency = true}) async {
      await tester.pumpWidget(
        KApp(
          transparency: transparency,
          home: KWallpaper(
            image: image,
            child: Center(
              child: SizedBox.square(
                dimension: 120,
                child: KAppTile(label: 'Camera', swatch: KSwatchName.sky, icon: KIcons.camera, onPressed: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return find.descendant(of: find.byType(KAppTile), matching: find.byType(BackdropFilter)).evaluate().isNotEmpty;
    }

    expect(await glass(image: picture), isTrue);
    expect(await glass(), isFalse, reason: 'nothing behind it to see');
    expect(await glass(image: picture, transparency: false), isFalse);
  });

  group('KPivot', () {
    Future<void> pumpPivot(WidgetTester tester, {ValueChanged<int>? onChanged}) => tester.pumpWidget(
      KApp(
        themeMode: KThemeMode.light,
        home: KPivot(
          onChanged: onChanged,
          items: [
            KPivotItem(
              label: 'start',
              builder: (_) => const Center(child: Text('start view')),
            ),
            KPivotItem(
              label: 'apps',
              builder: (_) => const Center(child: Text('apps view')),
            ),
            KPivotItem(
              label: 'people',
              builder: (_) => const Center(child: Text('people view')),
            ),
          ],
        ),
      ),
    );

    testWidgets('a header pressed shows its view; a swipe moves on, and a screen reader hears tabs', (tester) async {
      final semantics = tester.ensureSemantics();
      final shown = <int>[];
      await pumpPivot(tester, onChanged: shown.add);
      expect(find.text('start view'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('start')),
        isSemantics(
          label: 'start',
          isSelected: true,
          isButton: true,
          hasTapAction: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(tester.getSemantics(find.bySemanticsLabel('apps')).flagsCollection.isSelected, Tristate.isFalse);

      await tester.tap(find.text('people'));
      await tester.pumpAndSettle();
      expect(find.text('people view'), findsOneWidget);

      await tester.fling(find.text('people view'), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('apps view'), findsOneWidget);
      expect(shown, [2, 1]);
      semantics.dispose();
    });
  });

  testWidgets('an app tile shows a picture icon in its ink, or as it ships', (tester) async {
    // A one-pixel PNG.
    final pixel = MemoryImage(
      Uint8List.fromList(const [
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
        0,
        0,
        0,
        13,
        73,
        72,
        68,
        82,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        1,
        8,
        6,
        0,
        0,
        0,
        31,
        21,
        196,
        137,
        0,
        0,
        0,
        13,
        73,
        68,
        65,
        84,
        120,
        156,
        99,
        248,
        15,
        4,
        0,
        9,
        251,
        3,
        253,
        227,
        85,
        242,
        156,
        0,
        0,
        0,
        0,
        73,
        69,
        78,
        68,
        174,
        66,
        96,
        130,
      ]),
    );
    const sky = KSwatchName.sky;
    await pumpK(
      tester,
      SizedBox.square(
        dimension: 160,
        child: KAppTile(label: 'Maps', swatch: sky, image: pixel, onPressed: () {}),
      ),
    );
    expect(
      tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter,
      ColorFilter.mode(KSwatches.light[sky].ink, BlendMode.srcIn),
    );
    await pumpK(
      tester,
      SizedBox.square(
        dimension: 160,
        child: KAppTile(label: 'Bank', swatch: sky, image: pixel, tintImage: false, onPressed: () {}),
      ),
    );
    expect(find.byType(ColorFiltered), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('a reach scroll sets few children at its foot, and scrolls many', (tester) async {
    await pumpK(
      tester,
      const SizedBox(
        width: 200,
        height: 300,
        child: KReachScroll(children: [SizedBox(height: 50, child: Text('low'))]),
      ),
    );
    expect(tester.getBottomLeft(find.text('low')).dy, tester.getBottomLeft(find.byType(KReachScroll)).dy);

    await pumpK(
      tester,
      SizedBox(
        width: 200,
        height: 300,
        child: KReachScroll(children: [for (var i = 0; i < 10; i++) SizedBox(height: 50, child: Text('$i'))]),
      ),
    );
    expect(tester.getTopLeft(find.text('0')).dy, tester.getTopLeft(find.byType(KReachScroll)).dy);
    expect(find.byType(Scrollable), findsOneWidget);
  });
}
