import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/callout_block.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/file_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/math_block.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/spoiler_block.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/youtube_block.dart';
import 'package:material_ui/material_ui.dart';

/// The blocks every editor of Learn knows: halkyone_editor's, and the core's.
final coreBlocks = EditorBlocks(
  builders: {
    ...basicBlocks.builders,
    ...fileBlockBuilders,
    ...calloutBlockBuilders,
    ...spoilerBlockBuilders,
    ...mathBlockBuilders,
    ...youtubeBlockBuilders,
  },
  insertable: [
    ...basicBlocks.insertable,
    calloutBlock,
    spoilerBlock,
    mathBlock,
    imageBlock,
    soundBlock,
    youtubeBlock,
  ],
  shortcuts: [leaveCalloutOnEnter],
  textMarks: [withRuby, withInlineMath],
  formatActions: [rubyFormatAction, inlineMathFormatAction],
  onEditorClosed: [hideHoverReading],
  kinds: [...basicBlocks.kinds, spoilerKind],
);

/// The blocks of the editors below [context]: the core's, and the
/// features' too where the app gives them ([EditorBlocksScope]).
EditorBlocks blocksOf(BuildContext context) =>
    EditorBlocksScope.maybeOf(context) ?? coreBlocks;
