import 'dart:math' as math;

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/widget/discussion_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What was written to post: a question's title, and its text.
typedef DiscussionDraft = ({String title, RichContent content});

/// Opens the whole window to write a post headed [heading]: a question
/// ([withTitle]), an answer, or one of them anew from [initialTitle] and
/// [initial]. Returns what was written once posted; null when left. The
/// editor inserts no images, sounds or videos, and content holding them
/// (pasted) can't be posted: the person's files are theirs alone.
Future<DiscussionDraft?> composeDiscussionPost(
  BuildContext context, {
  required String heading,
  bool withTitle = false,
  String initialTitle = '',
  RichContent? initial,
}) => Navigator.of(context).push<DiscussionDraft>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) => _Composer(
      heading: heading,
      withTitle: withTitle,
      initialTitle: initialTitle,
      initial: initial ?? RichContent.empty(),
    ),
  ),
);

class const _Composer({
  required final String heading,
  required final bool withTitle,
  required final String initialTitle,
  required final RichContent initial,
}) extends StatefulWidget {
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState() extends State<_Composer> {
  late final _title = TextEditingController(text: widget.initialTitle);
  late var _content = widget.initial;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _withFiles => _content.hasImages || _content.hasSounds;

  bool get _ready =>
      (!widget.withTitle || _title.text.trim().isNotEmpty) &&
      !_content.isBlank &&
      !_withFiles;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = blocksOf(context);
    // The core's blocks but files and videos, and none of the features':
    // a post is read by others, who have neither the person's files nor
    // their studysets.
    final blocks = all.offering([
      for (final block in coreBlocks.insertable)
        if (block.group != InsertGroup.media) block,
    ]);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.heading),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton(
              onPressed: _ready
                  ? () => Navigator.of(
                      context,
                    ).pop((title: _title.text.trim(), content: _content))
                  : null,
              child: Text(l10n.discussionPost),
            ),
          ),
        ],
      ),
      // The editor gets a height of its own in a scrolling body: stretched
      // to fill an unbounded column, it never finishes laying out.
      body: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.withTitle) ...[
                  TextField(
                    controller: _title,
                    autofocus: widget.initialTitle.isEmpty,
                    maxLength: TextLimits.title,
                    buildCounter: nearLimitCounter,
                    textInputAction: TextInputAction.next,
                    decoration: requiredDecoration(
                      context,
                      InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: l10n.discussionTitleField,
                        hintText: l10n.discussionTitleHint,
                      ),
                      missing: _title.text.trim().isEmpty,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_withFiles) ...[
                  Text(
                    discussionRefusalText(l10n, DiscussionRefusal.withFiles),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  height: math.max(320, constraints.maxHeight - 160),
                  child: EditorBlocksScope(
                    blocks: blocks,
                    child: HalkyonContentEditor(
                      initialContent: widget.initial,
                      autofocus: !widget.withTitle,
                      onChanged: (content) =>
                          setState(() => _content = content),
                      formatBar: true,
                      grammar: GrammarLanguage.recognised,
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
