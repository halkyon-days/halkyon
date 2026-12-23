import 'package:material_ui/material_ui.dart';

/// How far a book or file is read: a thin bar along the reader's top, filling
/// as the pages go by (the developer's list of 17 Dec 2026, as a newspaper's
/// article shows it), never in the way of a tap. The page counter says the
/// same in words, so it says nothing to a screen reader.
class const ReadingProgressBar({
  /// The share read, from 0 to 1.
  required final double value,
  super.key,
}) extends StatelessWidget {
  static const height = 3.0;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        builder: (context, share, _) => Align(
          alignment: AlignmentDirectional.topStart,
          child: FractionallySizedBox(
            widthFactor: share,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: const BorderRadiusDirectional.horizontal(
                  end: Radius.circular(height),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
