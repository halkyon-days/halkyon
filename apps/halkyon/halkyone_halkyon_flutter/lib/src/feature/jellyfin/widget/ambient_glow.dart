import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The video's colours glowing around it, as YouTube's ambient mode does
/// (decided 2026-10-13; YouTube's design team took the colours from the
/// video and "pulled, stretched, blurred and scrimmed" them): every few
/// seconds a tiny copy of the picture ([source], the repaint boundary
/// around it) is taken and shown behind [child], stretched over it and
/// blurred, fading out towards its foot, where the subtitles are read, each
/// copy fading into the next. In the dark theme only, as YouTube's: a glow
/// on a light page would wash the text out.
///
/// Each copy's colour, its pixels' average, goes to [onColour], in either
/// theme: the words' panel beside the picture takes it (decided
/// 2026-10-13).
class const AmbientGlow({
  required final GlobalKey source,
  required final Widget child,

  /// Told the picture's colour at each copy.
  final ValueChanged<Color>? onColour,
  super.key,
}) extends StatefulWidget {
  /// How often the picture is copied.
  static const every = Duration(seconds: 3);

  @override
  State<AmbientGlow> createState() => _AmbientGlowState();
}

class _AmbientGlowState() extends State<AmbientGlow> {
  Timer? _timer;

  /// The copies taken, the newest last: it shows, the one before fades out,
  /// older ones are let go.
  final _copies = <ui.Image>[];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(AmbientGlow.every, (_) => unawaited(_copy()));
  }

  Future<void> _copy() async {
    if (!mounted) {
      return;
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final onColour = widget.onColour;
    if (!dark && onColour == null) {
      return;
    }
    final boundary = widget.source.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary ||
        !boundary.hasSize ||
        boundary.size.isEmpty) {
      return;
    }
    try {
      // 32 pixels across: the blur leaves no more of it anyway.
      final copy = await boundary.toImage(
        pixelRatio: 32 / boundary.size.width,
      );
      final colour = onColour == null ? null : await averageColourOf(copy);
      if (!mounted || !dark) {
        copy.dispose();
      }
      if (!mounted) {
        return;
      }
      if (colour != null) {
        onColour?.call(colour);
      }
      if (!dark) {
        return;
      }
      setState(() => _copies.add(copy));
      while (_copies.length > 3) {
        _copies.removeAt(0).dispose();
      }
    } on Object {
      // Not drawn yet, or the player draws where it can't be copied: the
      // next try, or no glow.
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final copy in _copies) {
      copy.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = Theme.of(context).brightness == Brightness.dark
        ? _copies.lastOrNull
        : null;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 1500),
              child: copy == null
                  ? const SizedBox.expand()
                  : KeyedSubtree(
                      key: ObjectKey(copy),
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                          stops: [0, 0.6, 0.85],
                        ).createShader(bounds),
                        child: Opacity(
                          opacity: 0.45,
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: 40,
                              sigmaY: 40,
                              tileMode: TileMode.decal,
                            ),
                            child: SizedBox.expand(
                              child: RawImage(
                                image: copy,
                                fit: BoxFit.fill,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// The average colour of [image]'s pixels, those wholly clear left out;
/// null when there are none, or they can't be read.
Future<Color?> averageColourOf(ui.Image image) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  if (data == null) {
    return null;
  }
  var red = 0;
  var green = 0;
  var blue = 0;
  var count = 0;
  for (var at = 0; at + 3 < data.lengthInBytes; at += 4) {
    if (data.getUint8(at + 3) == 0) {
      continue;
    }
    red += data.getUint8(at);
    green += data.getUint8(at + 1);
    blue += data.getUint8(at + 2);
    count++;
  }
  return count == 0
      ? null
      : Color.fromARGB(255, red ~/ count, green ~/ count, blue ~/ count);
}

/// The colour the words' panel takes from the picture's [colour] in the
/// dark theme: no lighter than 35 %, its hue and saturation kept, so the
/// theme's light text stays readable on it however bright the scene.
Color panelColourOf(Color colour) {
  final hsl = HSLColor.fromColor(colour);
  return hsl.lightness <= 0.35 ? colour : hsl.withLightness(0.35).toColor();
}
