import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';

/// How long ago [then] was, in the units people use: just now, minutes, hours,
/// yesterday, days, weeks, months, years. [KLocalizations.ago] formats it as
/// text. Every app uses this for elapsed time.
///
/// Under a day, it measures elapsed time; beyond that, calendar days in local
/// time, so a note from last night is yesterday this morning, however few hours
/// ago that was, once it's over a day old. A time after [now], from a clock out
/// of sync, counts as just now.
///
/// {@category Content}
KAgo agoOf(DateTime then, DateTime now) {
  final elapsed = now.difference(then);
  if (elapsed.inMinutes < 1) return const KJustNow();
  if (elapsed.inHours < 1) return KAgoCount(elapsed.inMinutes, KAgoUnit.minute);
  if (elapsed.inDays < 1) return KAgoCount(elapsed.inHours, KAgoUnit.hour);

  final day = then.toLocal();
  final today = now.toLocal();
  // In UTC, so a day lost or gained to daylight saving does not count.
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (days <= 1) return const KYesterday();
  if (days < 7) return KAgoCount(days, KAgoUnit.day);
  var months = (today.year - day.year) * 12 + today.month - day.month;
  if (today.day < day.day) months--;
  if (months < 1) return KAgoCount(days ~/ 7, KAgoUnit.week);
  if (months < 12) return KAgoCount(months, KAgoUnit.month);
  return KAgoCount(months ~/ 12, KAgoUnit.year);
}

/// [agoOf] formatted in English, e.g. "Just now", "5 minutes ago", "Yesterday",
/// "3 weeks ago". [KTimeAgo] formats it in the app's language.
///
/// {@category Content}
String timeAgo(DateTime then, DateTime now) => KLocalizations.forLocale(const Locale('en')).ago(agoOf(then, now));

/// Shows [time] as [timeAgo] formats it, kept up to date: "Just now" becomes "1
/// minute ago" without rebuilding anything above it.
///
/// Drawn as a [Text] in the ambient style, or with [builder] when the text is
/// part of a longer line, such as a row's subtitle:
///
/// ```dart
/// KTimeAgo(note.modified, builder: (context, ago) => Text('$ago · $preview'))
/// ```
///
/// {@category Content}
class KTimeAgo extends StatelessWidget {
  const KTimeAgo(this.time, {this.builder, super.key});

  final DateTime time;
  final Widget Function(BuildContext context, String ago)? builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _clock,
    builder: (context, now, _) {
      final ago = KLocalizations.of(context).ago(agoOf(time, now));
      return builder?.call(context, ago) ?? Text(ago);
    },
  );
}

final _clock = _MinuteClock();

/// The current time, updated every minute while anything displays it: one timer
/// shared by every [KTimeAgo] on screen, and none when there are none.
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
