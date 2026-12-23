import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A heading of a document, as its outline lists it: its level (1 the
/// highest), its text and its index among the document's top-level blocks,
/// where it is scrolled to.
typedef OutlineHeading = ({int level, String text, int index});

/// The headings among [document]'s top-level blocks, those without text
/// left out.
List<OutlineHeading> outlineOf(Document document) => [
  for (final (index, node) in document.root.children.indexed)
    if (node.type == HeadingBlockKeys.type)
      if (node.delta?.toPlainText().trim() case final text?
          when text.isNotEmpty)
        (
          level: switch (node.attributes[HeadingBlockKeys.level]) {
            final int level => level.clamp(1, 6),
            _ => 1,
          },
          text: text,
          index: index,
        ),
];

/// Which of [headings] is read now, its position among them, by the
/// top-level blocks in view ([first] to [last] of [count]): the last
/// beginning at or above the first block in view, else the first; scrolled
/// to the document's end, the last heading in view, as the last section
/// can't scroll up to the top.
int currentHeading(
  List<OutlineHeading> headings, {
  required int first,
  required int last,
  required int count,
}) {
  var current = 0;
  for (final (position, heading) in headings.indexed) {
    if (heading.index <= first) {
      current = position;
    } else if (first > 0 && last >= count - 1 && heading.index <= last) {
      current = position;
    }
  }
  return current;
}

/// The outline of a page's [headings] beside its text, as Notion's
/// (Halkyon's developer's, 19 Dec 2026): a dash for each, shorter the lower
/// its level, the one read now ([current]) stronger; under the pointer,
/// their names, indented by level, the current one in the primary colour.
/// A dash or a name chosen goes to its heading ([onChosen], its position
/// among [headings]).
class const EditorOutline({
  required final List<OutlineHeading> headings,
  required final int current,
  required final ValueChanged<int> onChosen,
  super.key,
}) extends StatefulWidget {
  @override
  State<EditorOutline> createState() => _EditorOutlineState();
}

class _EditorOutlineState() extends State<EditorOutline> {
  var _open = false;
  var _inside = false;

  void _enter() {
    _inside = true;
    if (!_open) {
      setState(() => _open = true);
    }
  }

  void _exit() {
    _inside = false;
    // The pointer may be crossing from the dashes into the names.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 150), () {
        if (mounted && !_inside && _open) {
          setState(() => _open = false);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: HalkyonEditorLocalizations.of(context).editorOutline,
    child: MouseRegion(
      onEnter: (_) => _enter(),
      onExit: (_) => _exit(),
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.topEnd,
          children: [...previous, ?current],
        ),
        child: _open ? _names(context) : _dashes(context),
      ),
    ),
  );

  Widget _dashes(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('dashes'),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (position, heading) in widget.headings.indexed)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onChosen(position),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Container(
                  key: const ValueKey('dash'),
                  width: switch (heading.level) {
                    1 => 16,
                    2 => 12,
                    _ => 8,
                  },
                  height: 2,
                  decoration: BoxDecoration(
                    color: position == widget.current
                        ? colors.onSurface
                        : colors.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _names(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      key: const ValueKey('names'),
      color: colors.surfaceContainerHigh,
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260, maxHeight: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(8),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (position, heading) in widget.headings.indexed)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => widget.onChosen(position),
                    child: Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        8 + 12.0 * (heading.level - 1).clamp(0, 2),
                        6,
                        8,
                        6,
                      ),
                      child: Text(
                        heading.text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: position == widget.current
                              ? colors.primary
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
