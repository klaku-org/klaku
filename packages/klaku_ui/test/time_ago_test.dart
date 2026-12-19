import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  final now = DateTime(2026, 12, 8, 9, 30);

  String ago(DateTime then) => timeAgo(then, now);

  test('under a minute, and ahead of now, is just now', () {
    expect(ago(now.subtract(const Duration(seconds: 59))), 'Just now');
    expect(ago(now.add(const Duration(minutes: 2))), 'Just now');
  });

  test('under a day counts minutes, then hours', () {
    expect(ago(now.subtract(const Duration(minutes: 1))), '1 minute ago');
    expect(ago(now.subtract(const Duration(minutes: 59))), '59 minutes ago');
    expect(ago(now.subtract(const Duration(hours: 1))), '1 hour ago');
    // Last night, under a day ago, is still hours.
    expect(ago(DateTime(2026, 12, 7, 22)), '11 hours ago');
  });

  test('past a day counts calendar days', () {
    expect(ago(DateTime(2026, 12, 7, 8)), 'Yesterday');
    expect(ago(DateTime(2026, 12, 6, 23)), '2 days ago');
    expect(ago(DateTime(2026, 12, 2)), '6 days ago');
  });

  test('then weeks, months and years', () {
    expect(ago(DateTime(2026, 12, 1)), '1 week ago');
    expect(ago(DateTime(2026, 11, 9)), '4 weeks ago');
    expect(ago(DateTime(2026, 11, 8)), '1 month ago');
    expect(ago(DateTime(2026, 1, 9)), '10 months ago');
    expect(ago(DateTime(2025, 12, 8)), '1 year ago');
    expect(ago(DateTime(2023, 6, 1)), '3 years ago');
  });

  testWidgets('KTimeAgo moves on by itself, and drawn by a builder joins a line', (tester) async {
    final then = clock.now();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            KTimeAgo(then),
            KTimeAgo(then, builder: (context, ago) => Text('$ago · milk')),
          ],
        ),
      ),
    );
    expect(find.text('Just now'), findsOneWidget);
    expect(find.text('Just now · milk'), findsOneWidget);

    // The test's clock, which pumping moves on.
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('1 minute ago'), findsOneWidget);
    expect(find.text('1 minute ago · milk'), findsOneWidget);
  });
}
