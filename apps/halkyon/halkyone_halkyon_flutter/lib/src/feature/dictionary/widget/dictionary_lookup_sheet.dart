import 'dart:async';
import 'dart:developer';

import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_word_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Looks a word or a character up in [dictionary], starting from [query]
/// (what the card says so far), to write a card with: completes with the
/// entry chosen, or with null.
///
/// Entries a card of the studyset was made from already ([inStudyset]) are
/// marked so: they can still be chosen.
Future<DictionaryItem?> lookUp(
  BuildContext context,
  Dictionary dictionary, {
  String query = '',
  Set<DictionaryRef> inStudyset = const {},
}) => showAdaptiveSheet<DictionaryItem>(
  context,
  builder: (context) =>
      _LookUp(dictionary: dictionary, query: query, inStudyset: inStudyset),
);

class const _LookUp({
  required final Dictionary dictionary,
  required final String query,
  required final Set<DictionaryRef> inStudyset,
}) extends StatefulWidget {
  @override
  State<_LookUp> createState() => _LookUpState();
}

class _LookUpState() extends State<_LookUp> {
  late final _query = TextEditingController(text: widget.query);
  Timer? _debounce;
  List<DictionaryItem>? _results;
  var _unreachable = false;

  /// The query whose results show, so a slower earlier one doesn't win.
  var _searched = '';

  @override
  void initState() {
    super.initState();
    if (widget.query.trim().isNotEmpty) {
      unawaited(_search(widget.query));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    _searched = query;
    try {
      final results = await Dependencies.of(
        context,
      ).dictionaries.search(widget.dictionary, query);
      if (mounted && _searched == query) {
        setState(() {
          _results = results;
          _unreachable = false;
        });
      }
    } on Object catch (error) {
      log('Looking up failed', name: 'Dictionary', error: error);
      if (mounted && _searched == query) {
        setState(() => _unreachable = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final results = _results;
    return SheetScaffold(
      title: l10n.dictionaryLookUp,
      heightFactor: 0.85,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          ListSearchBar(
            controller: _query,
            autofocus: widget.query.isEmpty,
            hintText: switch (widget.dictionary.kind) {
              DictionaryKind.words => wordSearchHint(l10n, widget.dictionary),
              DictionaryKind.characters => characterSearchHint(
                l10n,
                widget.dictionary,
              ),
            },
            onChanged: (query) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 250),
                () => _search(query),
              );
            },
            onSubmitted: _search,
          ),
          const SizedBox(height: 8),
          if (_unreachable)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.dictionaryUnreachable,
                textAlign: TextAlign.center,
              ),
            )
          else if (results == null && _query.text.trim().isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: AppLoadingIndicator()),
            )
          else if (results != null &&
              results.isEmpty &&
              _query.text.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.dictionaryNothingFound(_query.text.trim()),
                textAlign: TextAlign.center,
              ),
            )
          else if (results != null)
            for (final (index, item) in results.indexed) ...[
              if (index > 0) const Divider(height: 1),
              dictionaryItemTile(
                item,
                onTap: () => Navigator.of(context).pop(item),
                trailing: widget.inStudyset.contains(item.ref)
                    ? Tooltip(
                        message: l10n.dictionaryInStudyset,
                        child: Icon(
                          LucideIcons.check,
                          color: theme.colorScheme.primary,
                        ),
                      )
                    : null,
              ),
            ],
          const SizedBox(height: 8),
          DictionarySources(
            dictionary: widget.dictionary,
            padding: EdgeInsets.zero,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// What a search of [dictionary]'s words takes: in Japanese also kana and
/// romaji, in any language a meaning.
String wordSearchHint(AppLocalizations l10n, Dictionary dictionary) =>
    dictionary.language.split('-').first == 'ja'
    ? l10n.dictionarySearchHint
    : l10n.dictionarySearchHintWords;

/// What a search of [dictionary]'s characters takes, as its field hints.
String characterSearchHint(AppLocalizations l10n, Dictionary dictionary) =>
    switch (primaryLanguageOf(dictionary.language)) {
      'zh' => l10n.dictionaryCharacterSearchHintChinese,
      'ko' => l10n.dictionaryCharacterSearchHintKorean,
      'el' => l10n.dictionaryCharacterSearchHintGreek,
      _ => l10n.dictionaryCharacterSearchHint,
    };
