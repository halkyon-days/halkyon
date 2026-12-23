import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_revision.dart';

/// A card's content, merged from its revisions by [mergeRevisions].
typedef MergedCard = Merged<CardField, CardContent>;

/// Merges a card's [revisions] (decided 2026-09-30) side by side, or null
/// without any: see [mergeRevisionsOf].
MergedCard? mergeRevisions(Iterable<CardRevision> revisions) =>
    mergeRevisionsOf(revisions, fields: CardField.values);
