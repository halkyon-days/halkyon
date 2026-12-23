import 'dart:async';

import 'package:clock/clock.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Today's icon (the developer's review, 3 Nov 2026, as Todoist's):
/// halkyone_ui's [DayCalendarIcon] with today's day of the month in it, drawn
/// anew at midnight; Today's tab and the way back to today show it.
class const TodayIcon({super.key}) extends StatefulWidget {
  @override
  State<TodayIcon> createState() => _TodayIconState();
}

class _TodayIconState() extends State<TodayIcon> {
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  /// Draws the icon again just after the next midnight, and waits again.
  void _wait() {
    final now = clock.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {});
        _wait();
      }
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DayCalendarIcon(day: clock.now().day);
}
