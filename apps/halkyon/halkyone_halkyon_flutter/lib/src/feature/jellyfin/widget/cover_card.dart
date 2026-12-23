import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How wide a cover is at most.
const _maxWidth = 210.0;

const _gap = 16.0;

/// The height of what is written below a cover: its title in two lines and
/// a line below it.
double coverCaptionHeight(BuildContext context) =>
    8 + MediaQuery.textScalerOf(context).scale(60);

/// How many covers stand beside each other in [width], and how wide each
/// is: at least two.
({int across, double width}) coverColumns(double width) {
  final across = max(2, (width / _maxWidth).ceil());
  return (across: across, width: (width - _gap * (across - 1)) / across);
}

/// Covers in a grid as wide as the window (Halkyon's ADR 0048, the
/// amendment of 24 Nov 2026), built as they scroll into view, the first
/// coming in as a wave ([CoverWave]).
class const SliverCoverGrid({
  required final int count,
  required final IndexedWidgetBuilder itemBuilder,

  /// A cover's width by its height: a book's and a film's 2:3, an album's
  /// 1:1.
  final double aspectRatio = 2 / 3,
  super.key,
}) extends StatefulWidget {
  @override
  State<SliverCoverGrid> createState() => _SliverCoverGridState();
}

class _SliverCoverGridState() extends State<SliverCoverGrid> {
  final _wave = CoverWave();

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final columns = coverColumns(constraints.crossAxisExtent);
      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns.across,
          crossAxisSpacing: _gap,
          mainAxisSpacing: 12,
          mainAxisExtent:
              columns.width / widget.aspectRatio + coverCaptionHeight(context),
        ),
        itemCount: widget.count,
        itemBuilder: (context, index) =>
            _wave(index, widget.itemBuilder(context, index)),
      );
    },
  );
}

/// Covers coming in one after another as they first show (the developer's
/// feedback of 18 Dec 2026), the first [most], those built while the wave
/// runs; those scrolled to afterwards, or built again, as they are.
class CoverWave() {
  /// How many come in one after another.
  static const most = 12;

  DateTime? _start;

  /// [child], cover [index], coming in with the wave while it runs.
  Widget call(int index, Widget child) {
    final now = clock.now();
    final start = _start ??= now;
    if (index >= most || now.difference(start) > Stagger.total(most)) {
      return child;
    }
    return StaggeredEntrance(index: index, child: child);
  }
}

/// Covers in one row scrolling sideways, as wide as the grid's, the first
/// coming in as a wave ([CoverWave]).
class const CoverRow({
  required final int count,
  required final IndexedWidgetBuilder itemBuilder,
  final EdgeInsets padding = EdgeInsets.zero,
  super.key,
}) extends StatefulWidget {
  @override
  State<CoverRow> createState() => _CoverRowState();
}

class _CoverRowState() extends State<CoverRow> {
  final _wave = CoverWave();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = coverColumns(
        constraints.maxWidth - widget.padding.horizontal,
      ).width;
      return SizedBox(
        height: width * 1.5 + coverCaptionHeight(context),
        // A mouse drags it too: it has no other way to move a row.
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {...PointerDeviceKind.values},
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: widget.padding,
            itemCount: widget.count,
            separatorBuilder: (rowContext, _) => const SizedBox(width: _gap),
            itemBuilder: (context, index) => _wave(
              index,
              SizedBox(width: width, child: widget.itemBuilder(context, index)),
            ),
          ),
        ),
      );
    },
  );
}

/// A book, film, show or album: its cover, its [title] and what else is
/// said below it. With a mouse over it, its [panel] lies on the darkened
/// cover, where one is given.
class const CoverCard({
  required final String title,
  required final Widget cover,
  required final VoidCallback onTap,

  /// The line below the title.
  final String? subtitle,

  /// Where it is in use, at the cover's foot.
  final String? mark,

  /// Whether it can't be used as it is: its cover pales.
  final bool dimmed = false,

  /// What lies in the cover's upper corner at all times.
  final Widget? corner,

  /// What a mouse over it shows on the cover.
  final WidgetBuilder? panel,
  super.key,
}) extends StatefulWidget {
  @override
  State<CoverCard> createState() => _CoverCardState();
}

class _CoverCardState() extends State<CoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final panel = widget.panel;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        // The cover itself answers a mouse.
        hoverColor: Colors.transparent,
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              // A cover with nothing to show under the mouse (a library,
              // a folder) glows instead, so that it answers it as the rest
              // do (the developer's, 27 Nov 2026).
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    if (_hovered && panel == null)
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.45,
                        ),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: widget.dimmed ? 0.5 : 1,
                        child: widget.cover,
                      ),
                      if (widget.mark case final mark?)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: ColoredBox(
                            color: Colors.black.withValues(alpha: 0.7),
                            child: SizedBox(
                              width: double.infinity,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: CutText(
                                  mark,
                                  maxLines: 1,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Built only under the mouse: a grid holds many.
                      if (panel != null)
                        AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 160),
                          child: _hovered
                              ? ColoredBox(
                                  color: Colors.black.withValues(alpha: 0.93),
                                  child: Builder(builder: panel),
                                )
                              : const SizedBox.expand(),
                        ),
                      if (widget.corner case final corner?)
                        PositionedDirectional(top: 4, end: 4, child: corner),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              height: coverCaptionHeight(context),
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CutText(
                      widget.title,
                      maxLines: 2,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (widget.subtitle case final subtitle?)
                      CutText(
                        subtitle,
                        maxLines: 1,
                        style: muted,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The cover of [item]: its picture on the server, and while that comes or
/// where there is none, one drawn of its [title] and [byline] on a colour
/// of its own, so that every item is told apart.
class const ItemCover({
  required final JellyfinItem item,
  required final String title,
  final String? byline,

  /// Drawn in place of the title, for what is no work of its own: a
  /// library, a folder.
  final IconData? icon,

  /// Whether the card has something in its corner, which a drawn title
  /// keeps clear of.
  final bool besideCorner = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = item.hasImage
        ? Dependencies.of(context).jellyfin.imageOf(item, height: 480)
        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (icon case final icon?)
          ColoredBox(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Icon(
              icon,
              size: 44,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          // The title stands below the cover already.
          ExcludeSemantics(
            child: _DrawnCover(
              title: title,
              byline: byline,
              isBook: item.kind == JellyfinItemKind.book,
              besideCorner: besideCorner,
            ),
          ),
        if (image != null)
          Image.network(
            '${image.url}',
            headers: image.headers,
            fit: BoxFit.cover,
            errorBuilder: (imageContext, _, _) => const SizedBox(),
          ),
      ],
    );
  }
}

class const _DrawnCover({
  required final String title,
  required final String? byline,

  /// Whether it has a spine.
  required final bool isBook,
  required final bool besideCorner,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A muted hue of its own, the same on every device and at every start,
    // which `hashCode` isn't; dark enough for white text in either theme.
    final hash = title.codeUnits.fold(
      17,
      (hash, unit) => (hash * 31 + unit) & 0x3fffffff,
    );
    final color = HSLColor.fromAHSL(
      1,
      (hash % 360).toDouble(),
      0.22 + hash ~/ 360 % 3 * 0.06,
      0.28 + hash ~/ 1080 % 3 * 0.05,
    );
    final dark = color.withLightness(color.lightness - 0.1).toColor();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.toColor(), dark],
        ),
        border: isBook
            ? BorderDirectional(
                start: BorderSide(color: dark, width: 8),
              )
            : null,
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          isBook ? 18 : 12,
          besideCorner ? 52 : 14,
          10,
          10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CutText(
                title,
                maxLines: 6,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
            if (byline case final byline?)
              CutText(
                byline,
                maxLines: 2,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What a cover's panel says under the mouse: the [title], the [facts] a
/// line each, as much of the [overview] as fits, and the [actions].
class const CoverPanel({
  required final String title,
  required final List<String> facts,
  final String? overview,
  final List<Widget> actions = const [],

  /// Whether the card has something in its corner, which the title keeps
  /// clear of.
  final bool besideCorner = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.bodySmall?.copyWith(color: Colors.white);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            // Long facts are cut at the panel's foot rather than overflow it.
            child: ClipRect(
              child: OverflowBox(
                alignment: AlignmentDirectional.topStart,
                maxHeight: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: besideCorner ? 40 : 0,
                      ),
                      child: CutText(
                        title,
                        maxLines: 3,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final fact in facts)
                      CutText(
                        fact,
                        maxLines: 2,
                        style: text?.copyWith(
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    if (overview case final overview?) ...[
                      const SizedBox(height: 8),
                      CutText(
                        overview,
                        maxLines: 8,
                        style: text,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (actions.isNotEmpty)
            IconButtonTheme(
              data: IconButtonThemeData(
                style: IconButton.styleFrom(foregroundColor: Colors.white),
              ),
              child: Row(children: actions),
            ),
        ],
      ),
    );
  }
}

/// [item]'s cover over the whole window, on black, grown out of the cover
/// it was tapped on (a [Hero] tagged [coverTag]), as a profile's picture
/// shows (the developer's feedback of 18 Dec 2026): pinched or wheeled
/// larger, closed by back or a tap. [label] names it for a screen reader.
Future<void> showCoverPicture(
  BuildContext context, {
  required JellyfinItem item,
  required String label,
}) {
  final image = Dependencies.of(context).jellyfin.imageOf(item, height: 1600);
  if (image == null) {
    return Future.value();
  }
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (context, _, _) => Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          leading: const BackButton(),
        ),
        body: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: Hero(
                tag: coverTag(item),
                child: Image.network(
                  '${image.url}',
                  headers: image.headers,
                  fit: BoxFit.contain,
                  semanticLabel: label,
                  errorBuilder: (context, _, _) => const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// The [Hero] tag of [item]'s cover as [showCoverPicture] grows it.
Object coverTag(JellyfinItem item) => ('cover', item.id);
