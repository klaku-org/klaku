import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  testWidgets('a screen\'s title names it, so a screen reader says it as the screen opens', (tester) async {
    final semantics = tester.ensureSemantics();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(
      KApp(
        home: Builder(
          builder: (context) => Column(
            children: [
              const KPageTitle(title: 'desktop'),
              KButton(
                label: 'open',
                onPressed: () => Navigator.of(context).push(
                  KPageRoute<void>(
                    builder: (_) => KPage(
                      child: Column(
                        children: [
                          KPageTitle(
                            title: 'Trips',
                            trail: [KCrumb(label: 'desktop', onPressed: () {})],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.text('Trips')), isSemantics(label: 'Trips', isHeader: true, namesRoute: true));
    debugDefaultTargetPlatformOverride = null;
    semantics.dispose();
  });

  testWidgets('on a Mac, as Material leaves it there, it is a heading alone', (tester) async {
    final semantics = tester.ensureSemantics();
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await tester.pumpWidget(
      const KApp(
        home: Column(children: [KPageTitle(title: 'Trips')]),
      ),
    );
    expect(tester.getSemantics(find.text('Trips')), isSemantics(label: 'Trips', isHeader: true));
    debugDefaultTargetPlatformOverride = null;
    semantics.dispose();
  });
}
