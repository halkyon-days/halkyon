import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';

/// [reach] in a word or two, as the scope's chip and a conversation's
/// header name it.
String reachText(AppLocalizations l10n, AssistantReach reach) =>
    switch (reach) {
      AssistantReach.ticked => l10n.assistantScopeTicked,
      AssistantReach.studyset => l10n.assistantScopeStudyset,
      AssistantReach.tree => l10n.assistantScopeTree,
      AssistantReach.library => l10n.assistantScopeLibrary,
    };

/// [reach] in full, as the scope's menu offers it.
String reachLongText(AppLocalizations l10n, AssistantReach reach) =>
    switch (reach) {
      AssistantReach.ticked => l10n.assistantScopeTickedLong,
      AssistantReach.studyset => l10n.assistantScopeStudysetLong,
      AssistantReach.tree => l10n.assistantScopeTreeLong,
      AssistantReach.library => l10n.assistantScopeLibraryLong,
    };

/// [scope] as a conversation's header names it: how far it reaches, and
/// whether private studysets are in it.
String scopeText(AppLocalizations l10n, AssistantScope scope) {
  final reach = reachText(l10n, scope.reach);
  return scope.includePrivate && scope.reach != AssistantReach.ticked
      ? l10n.assistantScopeWithPrivate(reach)
      : reach;
}

/// [lookup] as its line in the conversation says it.
String lookupText(AppLocalizations l10n, AssistantLookup lookup) =>
    switch (lookup.kind) {
      LookupKind.studysets => l10n.assistantLookedUpStudysets(lookup.found),
      LookupKind.cards => l10n.assistantLookedUpCards(
        lookup.query ?? '',
        lookup.found,
      ),
      LookupKind.notes => l10n.assistantLookedUpNotes(
        lookup.query ?? '',
        lookup.found,
      ),
      LookupKind.note =>
        lookup.found > 0
            ? l10n.assistantLookedUpNote
            : l10n.assistantLookedUpNoNote,
      LookupKind.pdfs => switch (lookup.query) {
        final query? when query.trim().isNotEmpty => l10n.assistantLookedUpPdfs(
          query,
          lookup.found,
        ),
        _ => l10n.assistantListedPdfs(lookup.found),
      },
      LookupKind.pdfPage =>
        lookup.found > 0
            ? l10n.assistantLookedUpPage
            : l10n.assistantLookedUpNoPage,
      LookupKind.cardImage =>
        lookup.found > 0
            ? l10n.assistantShownImage
            : l10n.assistantNotShownImage,
      LookupKind.pageImage =>
        lookup.found > 0 ? l10n.assistantShownPage : l10n.assistantNotShownPage,
    };

/// [part] on its chip: what it is and its text, on one line.
String partText(AppLocalizations l10n, AssistantPart part) {
  final text = part.text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return switch (part.kind) {
    AssistantPartKind.front => l10n.assistantLineFront(text),
    AssistantPartKind.back => l10n.assistantLineBack(text),
    AssistantPartKind.hint => l10n.assistantLineHint(part.number ?? 1, text),
    AssistantPartKind.explanation => l10n.assistantLineExplanation(text),
    AssistantPartKind.studyset => l10n.assistantChipStudyset(text),
    AssistantPartKind.description => l10n.assistantLineDescription(text),
    AssistantPartKind.image => l10n.assistantChipImage(part.number ?? 1),
    AssistantPartKind.file => part.name ?? '',
  };
}
