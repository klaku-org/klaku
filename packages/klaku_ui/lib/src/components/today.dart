import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../theme/theme.dart';

/// The current time, in the largest type size, with the date below it, kept up
/// to date: the top of a home screen or desktop, readable at a glance. Read
/// from `package:clock`, so tests can set it.
///
/// {@category Content}
class KToday extends StatefulWidget {
  const KToday({super.key});

  /// How often it checks the time: often enough that the minute changes within
  /// a few seconds of the real clock.
  // klaku: how often the clock looks at the time, not a motion.
  static const tick = Duration(seconds: 15);

  @override
  State<KToday> createState() => _KTodayState();
}

class _KTodayState extends State<KToday> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(KToday.tick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final now = clock.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${two(now.hour)}:${two(now.minute)}', style: theme.typography.hero.copyWith(color: theme.colors.ink)),
        Text(KLocalizations.of(context).day(now), style: theme.typography.title.copyWith(color: theme.colors.ink)),
      ],
    );
  }
}
