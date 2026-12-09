import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// How long ago [then] was, as people say it: "Just now", "5 minutes ago",
/// "Yesterday", "3 weeks ago". Every app words a time gone by this way.
///
/// Under a day it counts the time gone by; past that, calendar days in local
/// time, so a note from last night is "Yesterday" this morning however few
/// hours ago that was, once it is more than a day. A time ahead of [now], from
/// a clock out of step, is "Just now".
String timeAgo(DateTime then, DateTime now) {
  final elapsed = now.difference(then);
  if (elapsed.inMinutes < 1) return 'Just now';
  if (elapsed.inHours < 1) return _ago(elapsed.inMinutes, 'minute');
  if (elapsed.inDays < 1) return _ago(elapsed.inHours, 'hour');

  final day = then.toLocal();
  final today = now.toLocal();
  // In UTC, so a day lost or gained to daylight saving does not count.
  final days = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(day.year, day.month, day.day))
      .inDays;
  if (days <= 1) return 'Yesterday';
  if (days < 7) return _ago(days, 'day');
  var months = (today.year - day.year) * 12 + today.month - day.month;
  if (today.day < day.day) months--;
  if (months < 1) return _ago(days ~/ 7, 'week');
  if (months < 12) return _ago(months, 'month');
  return _ago(months ~/ 12, 'year');
}

String _ago(int n, String unit) => n == 1 ? '1 $unit ago' : '$n ${unit}s ago';

/// [time] as [timeAgo] words it, kept current: "Just now" becomes "1 minute
/// ago" without anything above it rebuilding.
///
/// Drawn as a [Text] in the ambient style, or by [builder], for when the
/// words go into a longer line, such as a row's subtitle:
///
/// ```dart
/// KTimeAgo(note.modified, builder: (context, ago) => Text('$ago · $preview'))
/// ```
class KTimeAgo extends StatelessWidget {
  const KTimeAgo(this.time, {this.builder, super.key});

  final DateTime time;
  final Widget Function(BuildContext context, String ago)? builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _clock,
        builder: (context, now, _) {
          final ago = timeAgo(time, now);
          return builder?.call(context, ago) ?? Text(ago);
        },
      );
}

final _clock = _MinuteClock();

/// The time, moved on each minute while anything shows it: one timer for
/// every [KTimeAgo] on screen, and none when there are none.
class _MinuteClock extends ChangeNotifier implements ValueListenable<DateTime> {
  Timer? _timer;

  @override
  DateTime get value => clock.now();

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) => notifyListeners());
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _timer?.cancel();
      _timer = null;
    }
  }
}
