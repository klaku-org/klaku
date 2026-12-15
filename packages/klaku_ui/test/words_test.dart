import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  test('every word is there in every language', () {
    for (final words in const [KLocalizationsEn(), KLocalizationsDe()]) {
      final all = [
        words.working, words.more, words.close, words.dismiss, words.cancel, words.keep, words.clear, words.search, words.done, words.divider,
        words.minimize, words.maximize, words.cut, words.copy, words.paste, words.selectAll, words.delete, words.lookUp,
        words.searchWeb, words.share, words.scanText, words.moveUp, words.moveDown, words.moveLeft, words.moveRight,
        words.doneArranging, words.unpin, words.withNew('Messages', 2),
        words.path, words.contentsOf('Trips'), words.placesBetween, words.addHere, words.selectedCount(3), words.clearSelection, words.selectionCleared, words.loading,
        words.sortBy('Name'), words.ascending, words.descending, words.widthOf('Name'),
        words.keyControl, words.keyShift, words.keyAlt, words.keySuper, words.keyEscape, words.keyDelete, words.keyBackspace,
        words.keySpace, words.keyTab, words.keyHome, words.keyEnd, words.keyPageUp, words.keyPageDown, words.keyInsert,
        for (final ago in [const KJustNow(), const KYesterday(), for (final unit in KAgoUnit.values) ...[KAgoCount(1, unit), KAgoCount(3, unit)]]) words.ago(ago),
      ];
      expect(all.where((w) => w.trim().isEmpty), isEmpty, reason: '$words');
    }
  });

  test('a shortcut is shown in the language and the way of the platform', () {
    const newWindow = SingleActivator(LogicalKeyboardKey.keyN, control: true, shift: true);
    expect(const KLocalizationsEn().shortcut(newWindow, platform: TargetPlatform.linux), 'Ctrl+Shift+N');
    expect(const KLocalizationsDe().shortcut(newWindow, platform: TargetPlatform.linux), 'Strg+Umschalt+N');
    expect(const KLocalizationsEn().shortcut(newWindow, platform: TargetPlatform.macOS), '⌃ ⇧ N');
    expect(const KLocalizationsDe().shortcut(const SingleActivator(LogicalKeyboardKey.delete), platform: TargetPlatform.linux), 'Entf');
    expect(const KLocalizationsEn().shortcut(const SingleActivator(LogicalKeyboardKey.comma, control: true), platform: TargetPlatform.linux), 'Ctrl+,');
    expect(const KLocalizationsEn().shortcut(const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true), platform: TargetPlatform.linux), 'Alt+↑');
  });

  test('a time gone by, in German, counts as German does', () {
    const de = KLocalizationsDe();
    expect(de.ago(const KAgoCount(5, KAgoUnit.minute)), 'vor 5 Minuten');
    expect(de.ago(const KAgoCount(1, KAgoUnit.day)), 'vor 1 Tag');
    expect(de.ago(const KAgoCount(3, KAgoUnit.day)), 'vor 3 Tagen');
    expect(de.ago(const KYesterday()), 'Gestern');
  });

  testWidgets('an app in German has the design system\'s words in German', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(KApp(
      locale: const Locale('de'),
      home: Builder(builder: (c) {
        context = c;
        return const Column(children: [KSearchField()]);
      }),
    ));
    expect(find.text('Suche'), findsOneWidget, reason: 'a noun, capitalised, where English sets chrome lower case');
    showKConfirm(context, title: 'Löschen?', confirmLabel: 'Löschen');
    await tester.pumpAndSettle();
    expect(find.text('Abbrechen'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    showKDialog<void>(context: context, builder: (context) => KDialog(title: 'Ordner', onClose: () => Navigator.pop(context)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Schließen'), findsOneWidget);
  });

  testWidgets('an app with no language given is in English', (tester) async {
    await tester.pumpWidget(KApp(home: Column(children: [KTimeAgo(clock.now().subtract(const Duration(minutes: 5))), const KSearchField()])));
    expect(find.text('5 minutes ago'), findsOneWidget);
    expect(find.text('search'), findsOneWidget);
  });
}
