import 'package:halkyone_ui/src/theme/app_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Lucide's blank calendar with a day of the month in it, as its
/// `calendar-1` holds a 1 (Todoist's Today, and its way back to today): the
/// day's digits centred in the calendar's body, below its top bar, two of
/// them fitting side by side at any size. Sized and coloured by the
/// [IconTheme], as an [Icon].
class const DayCalendarIcon({
  /// The day of the month, 1 to 31.
  required final int day,
  super.key,
}) extends StatelessWidget {
  /// The digits' size, in the calendar's 24 units.
  static const fontSize = 9.6;

  /// Noto Sans' digits' height, of the font's size.
  static const _digitHeight = 0.714;

  /// Where the body's inside is centred, in 24 units: Lucide's font draws
  /// the calendar a unit above its SVG, its top bar's stroke from 8 to 10 and
  /// its foot's from 20 to 22 (measured, 7 Nov 2026), so the inside runs
  /// from 10 to 20. Centred at 16, as the SVG's inside is, the day sat a
  /// unit and a half low (the developer's review, 7 Nov 2026).
  static const bodyCentre = 15.0;

  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    final size = icon.size ?? 24;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(LucideIcons.calendar),
          // Placed by its baseline, a line box's place in it being the font's
          // to choose.
          Positioned.fill(
            child: Align(
              alignment: Alignment.topCenter,
              child: Baseline(
                baseline:
                    size * (bodyCentre + _digitHeight * fontSize / 2) / 24,
                baselineType: TextBaseline.alphabetic,
                child: Text(
                  '$day',
                  textScaler: TextScaler.noScaling,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    color: icon.color,
                    fontFamily: appFontFamily,
                    fontSize: size * fontSize / 24,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
