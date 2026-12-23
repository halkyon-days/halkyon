import 'dart:async';
import 'dart:math';

import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:material_ui/material_ui.dart';

/// A library's cover: one of the posters it holds, filling it (the
/// developer's feedback of 18 Dec 2026, in place of the fanned stack of 17
/// Dec). Under the mouse, or held down with a finger, it goes through the
/// others in no order, a step every 1.5 s, each poster fading into the next
/// over 400 ms; with reduced motion, or a single poster, it stays.
/// [fallback] stands where the library holds none with a picture, or
/// while they are read.
class const LibraryCover({
  required final JellyfinItem library,
  required final Widget fallback,
  super.key,
}) extends StatefulWidget {
  /// What each poster's key starts with, its item's id following.
  static const posterKeyPrefix = 'library-poster:';

  /// How many posters are read for it to go through.
  static const _held = 12;

  @override
  State<LibraryCover> createState() => _LibraryCoverState();
}

class _LibraryCoverState() extends State<LibraryCover> {
  late final _jellyfin = Dependencies.of(context).jellyfin;
  final _random = Random();
  List<JellyfinItem> _posters = const [];
  var _shown = 0;
  Timer? _turning;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final within = await _jellyfin.children(widget.library.id);
      if (mounted) {
        setState(
          () => _posters = within
              .where((item) => item.hasImage)
              .take(LibraryCover._held)
              .toList(),
        );
      }
    } on JellyfinException {
      // The fallback stays: the library opens all the same.
    }
  }

  /// Another poster than the one shown, any of them.
  void _turn() {
    final next = _random.nextInt(_posters.length - 1);
    setState(() => _shown = next >= _shown ? next + 1 : next);
  }

  void _startTurning() {
    if (_posters.length <= 1 || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _turning?.cancel();
    _turning = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _turn(),
    );
  }

  void _stopTurning() {
    _turning?.cancel();
    _turning = null;
  }

  @override
  void dispose() {
    _stopTurning();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posters = _posters;
    if (posters.isEmpty) {
      return widget.fallback;
    }
    final poster = posters[_shown % posters.length];
    return MouseRegion(
      onEnter: (_) => _startTurning(),
      onExit: (_) => _stopTurning(),
      // A finger holds it down to go through them; a tap still opens it.
      child: GestureDetector(
        onLongPressStart: (_) {
          _turn();
          _startTurning();
        },
        onLongPressEnd: (_) => _stopTurning(),
        onLongPressCancel: _stopTurning,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, ?current],
          ),
          child: _Poster(
            key: ValueKey('${LibraryCover.posterKeyPrefix}${poster.id}'),
            item: poster,
          ),
        ),
      ),
    );
  }
}

/// One poster, filling the cover.
class const _Poster({required final JellyfinItem item, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = Dependencies.of(context).jellyfin.imageOf(item);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHigh,
      child: image == null
          ? const SizedBox.expand()
          : Image.network(
              '${image.url}',
              headers: image.headers,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (imageContext, _, _) => const SizedBox.expand(),
            ),
    );
  }
}
