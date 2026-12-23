import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:material_ui/material_ui.dart';

/// An app bar's [title] with, small beneath it, the part of the screen
/// scrolled to ([section]), as Strava's: a Profile's tab once its row has
/// scrolled away, the Library's section once its header has gone under
/// the app bar (the developer's list of 17 Dec 2026; Taygete's, then every
/// Profile's, from 31 Oct to 27 Nov 2026). As [section] comes, the title
/// glides up and the name fades in beneath it, and back as it goes, so
/// nothing steps; a new [section] takes the old one's place. While it
/// shows, tapping it calls [onTap] (scrolling back to the top).
class const FoldingTitle({
  /// The screen's name.
  required final String title,

  /// The part of the screen scrolled to; none at the top.
  final String? section,

  /// What a tap does while [section] shows.
  final VoidCallback? onTap,
  super.key,
}) extends StatefulWidget {
  /// How long the name takes to come or go.
  static const duration = Duration(milliseconds: 200);

  @override
  State<FoldingTitle> createState() => _FoldingTitleState();
}

class _FoldingTitleState()
    extends State<FoldingTitle>
    with SingleTickerProviderStateMixin {
  late final _shown = AnimationController(
    vsync: this,
    duration: FoldingTitle.duration,
    value: widget.section == null ? 0 : 1,
  )..addStatusListener((_) => setState(() {}));

  /// The section shown last, still named while it goes.
  late String? _last = widget.section;

  @override
  void didUpdateWidget(FoldingTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    final section = widget.section;
    if (section != null) {
      _last = section;
    }
    if ((section == null) == (oldWidget.section == null)) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _shown.value = section == null ? 0 : 1;
    } else if (section == null) {
      _shown.reverse().ignore();
    } else {
      _shown.forward().ignore();
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _last;
    final curved = CurvedAnimation(parent: _shown, curve: Curves.easeOutCubic);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title),
        if (last != null && !_shown.isDismissed)
          SizeTransition(
            sizeFactor: curved,
            alignment: Alignment.topLeft,
            child: FadeTransition(
              opacity: curved,
              child: CutText(
                last,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
    if (widget.section == null || widget.onTap == null) {
      return column;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: Semantics(button: true, child: column),
    );
  }
}
