import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  testWidgets('an ask is heard as a heading, and its one button says yes', (tester) async {
    final semantics = tester.ensureSemantics();
    var allowed = 0;
    await tester.pumpWidget(
      KApp(
        home: KAsk(
          title: 'Your files are yours',
          reason: 'Files needs your leave.',
          action: 'Allow access',
          onAction: () => allowed++,
        ),
      ),
    );
    expect(tester.getSemantics(find.text('Your files are yours')).flagsCollection.isHeader, isTrue);
    await tester.tap(find.bySemanticsIdentifier('ask.allow'));
    expect(allowed, 1);
    semantics.dispose();
  });

  testWidgets('a step is heard as one line, done or not', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      KApp(
        home: ListView(
          children: [
            KStep(
              number: 1,
              title: 'turn it on',
              done: true,
              action: KButton(label: 'turn on', onPressed: () {}),
            ),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp(r'1.*turn it on.*Done', dotAll: true)), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a question in place answers either way', (tester) async {
    final answers = <bool>[];
    await tester.pumpWidget(
      KApp(
        home: Center(
          child: KConfirmInline(
            question: 'Forget “klaku”?',
            confirmLabel: 'forget',
            danger: true,
            onAnswer: answers.add,
          ),
        ),
      ),
    );
    await tester.tap(find.text('keep'));
    await tester.tap(find.text('forget'));
    expect(answers, [false, true]);
  });

  testWidgets('a field says what is wrong in place of its help, and is heard saying it', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const KApp(
        home: Column(
          children: [
            KField(
              label: 'Folder',
              help: 'Where the notes are kept.',
              error: 'There is no folder there.',
              child: KTextField(),
            ),
          ],
        ),
      ),
    );
    expect(find.text('Where the notes are kept.'), findsNothing);
    final error = tester.widget<Text>(find.text('There is no folder there.'));
    expect(error.style!.color, KColors.light.dangerInk);
    expect(
      tester.getSemantics(find.text('There is no folder there.')),
      isSemantics(label: 'There is no folder there.', isLiveRegion: true),
    );
    semantics.dispose();
  });

  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('patterns, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: KDensity.compact,
          home: ListView(
            children: [
              const KSectionLabel('Appearance'),
              KSetting(
                title: 'Text size',
                description: 'For every note.',
                child: Row(
                  children: [
                    KSegmented<int>(
                      segments: const [
                        KSegment(value: 1, label: 'small'),
                        KSegment(value: 2, label: 'large'),
                      ],
                      selected: 1,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(KSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KStep(
                      number: 1,
                      title: 'turn it on',
                      body: 'In the system\'s list of keyboards.',
                      done: true,
                      action: Row(
                        children: [KButton(label: 'turn on', onPressed: () {})],
                      ),
                    ),
                    KStep(
                      number: 2,
                      title: 'choose it',
                      done: false,
                      action: Row(
                        children: [KButton(label: 'choose', variant: KButtonVariant.primary, onPressed: () {})],
                      ),
                    ),
                    KConfirmInline(question: 'Forget “klaku”?', confirmLabel: 'forget', danger: true, onAnswer: (_) {}),
                    const SizedBox(height: KSpace.s16),
                    const KField(
                      label: 'Folder',
                      error: 'There is no folder there.',
                      child: KTextField(placeholder: '~/Notes'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/patterns_$name.png'));
    });
  }
}
