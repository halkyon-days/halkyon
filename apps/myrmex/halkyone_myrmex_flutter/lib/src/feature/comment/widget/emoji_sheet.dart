import 'dart:async';
import 'dart:math' as math;

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart'
    show Category, CategoryEmoji, Emoji, EmojiPickerState, EmojiPickerUtils;
import 'package:emoji_picker_flutter/locales/default_emoji_set_locale.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Every emoji to pick from (ADR 0033, D38, as Todoist's): the search above,
/// the recently used first, then each category under its name, all in one
/// list, with a bar to jump between them. Null where none was picked.
///
/// `emoji_picker_flutter` gives the emoji, their names in each language and
/// the recents, which stay on this device; its own picker has its search at
/// the foot and a tab bar on the SDK's Material.
Future<String?> pickEmoji(BuildContext context) => showAdaptiveSheet<String>(
  context,
  builder: (context) => const _EmojiSheet(),
);

/// What shows as recently used until as many have been: Todoist's.
const _usual = [
  '👍', '❤️', '👏', '😂', '🎉', '😮', //
  '😢', '👎', '👀', '✅', '👋', '🙏',
];

const _cellWidth = 48.0;
const _headerHeight = 36.0;

class const _EmojiSheet() extends StatefulWidget {
  @override
  State<_EmojiSheet> createState() => _EmojiSheetState();
}

class _EmojiSheetState() extends State<_EmojiSheet> {
  final _utils = EmojiPickerUtils();
  final _scroll = ScrollController();
  final _search = TextEditingController();
  List<String> _recent = _usual;
  List<CategoryEmoji> _sets = const [];
  List<Emoji>? _found;
  var _columns = 1;
  var _cell = _cellWidth;
  var _shown = Category.RECENT;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    unawaited(_loadRecent());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_loadSets());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    try {
      final recent = await _utils.getRecentEmojis();
      if (mounted) {
        setState(() {
          _recent = {
            for (final used in recent) used.emoji.emoji,
            ..._usual,
          }.take(_usual.length).toList();
        });
      }
    } on Object {
      // Without what the device kept, the usual ones show.
    }
  }

  Future<void> _loadSets() async {
    final all = getDefaultEmojiLocale(Localizations.localeOf(context));
    List<CategoryEmoji> sets;
    try {
      sets = await _utils.filterUnsupported(all);
    } on Object {
      sets = all;
    }
    if (mounted) {
      setState(() {
        _sets = [
          for (final set in sets)
            if (set.category != Category.RECENT) set,
        ];
      });
    }
  }

  double _sectionHeight(int count) =>
      _headerHeight + (count / _columns).ceil() * _cell;

  /// Where [category] starts in the list.
  double _offsetOf(Category category) {
    var offset = _sectionHeight(_recent.length);
    if (category == Category.RECENT) {
      return 0;
    }
    for (final set in _sets) {
      if (set.category == category) {
        return offset;
      }
      offset += _sectionHeight(set.emoji.length);
    }
    return offset;
  }

  void _onScroll() {
    final at = _scroll.offset + 1;
    var shown = Category.RECENT;
    for (final set in _sets) {
      if (_offsetOf(set.category) > at) {
        break;
      }
      shown = set.category;
    }
    if (shown != _shown) {
      setState(() => _shown = shown);
    }
  }

  Future<void> _onSearch(String text) async {
    final query = text.trim();
    final found = query.isEmpty
        ? null
        : await _utils.searchEmoji(
            query,
            _sets,
            checkPlatformCompatibility: false,
          );
    if (mounted && _search.text.trim() == query) {
      setState(() => _found = found);
    }
  }

  void _pick(Emoji emoji) {
    unawaited(_remember(emoji));
    Navigator.of(context).pop(emoji.emoji);
  }

  Future<void> _remember(Emoji emoji) async {
    try {
      await _utils.addEmojiToRecentlyUsed(
        key: GlobalKey<EmojiPickerState>(),
        emoji: emoji,
      );
    } on Object {
      // The reaction counts; only the recents miss it.
    }
  }

  String _nameOf(AppLocalizations l10n, Category category) =>
      switch (category) {
        Category.RECENT => l10n.emojiRecent,
        Category.SMILEYS => l10n.emojiSmileys,
        Category.ANIMALS => l10n.emojiAnimals,
        Category.FOODS => l10n.emojiFoods,
        Category.ACTIVITIES => l10n.emojiActivities,
        Category.TRAVEL => l10n.emojiTravel,
        Category.OBJECTS => l10n.emojiObjects,
        Category.SYMBOLS => l10n.emojiSymbols,
        Category.FLAGS => l10n.emojiFlags,
      };

  IconData _iconOf(Category category) => switch (category) {
    Category.RECENT => LucideIcons.clock,
    Category.SMILEYS => LucideIcons.smile,
    Category.ANIMALS => LucideIcons.pawPrint,
    Category.FOODS => LucideIcons.apple,
    Category.ACTIVITIES => LucideIcons.trophy,
    Category.TRAVEL => LucideIcons.car,
    Category.OBJECTS => LucideIcons.lightbulb,
    Category.SYMBOLS => LucideIcons.hash,
    Category.FLAGS => LucideIcons.flag,
  };

  Widget _grid(List<Emoji> emoji) => SliverGrid.builder(
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: _columns,
    ),
    itemCount: emoji.length,
    itemBuilder: (context, index) => InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _pick(emoji[index]),
      child: Center(
        child: Text(emoji[index].emoji, style: const TextStyle(fontSize: 26)),
      ),
    ),
  );

  Widget _header(ThemeData theme, String name) => SliverToBoxAdapter(
    child: SizedBox(
      height: _headerHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          name.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final found = _found;
    return SheetScaffold(
      title: l10n.commentReact,
      closeButton: sheetShowsAsDialog(context),
      heading: TextField(
        controller: _search,
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: const Icon(LucideIcons.search),
          hintText: l10n.emojiSearch,
        ),
        onChanged: (text) => unawaited(_onSearch(text)),
      ),
      body: SizedBox(
        height: math.min(420, MediaQuery.sizeOf(context).height * 0.5),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _columns = math.max(
                    1,
                    (constraints.maxWidth / _cellWidth).floor(),
                  );
                  _cell = constraints.maxWidth / _columns;
                  return CustomScrollView(
                    controller: _scroll,
                    slivers: found != null
                        ? [
                            _grid(found),
                            if (found.isEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Text(
                                    l10n.emojiNone,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ]
                        : [
                            _header(theme, l10n.emojiRecent),
                            _grid([
                              for (final emoji in _recent) Emoji(emoji, ''),
                            ]),
                            for (final set in _sets) ...[
                              _header(theme, _nameOf(l10n, set.category)),
                              _grid(set.emoji),
                            ],
                          ],
                  );
                },
              ),
            ),
            if (found == null)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final category in [
                    Category.RECENT,
                    for (final set in _sets) set.category,
                  ])
                    Flexible(
                      child: IconButton(
                        tooltip: _nameOf(l10n, category),
                        isSelected: category == _shown,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(_iconOf(category), size: 20),
                        onPressed: () => _scroll.animateTo(
                          math.min(
                            _offsetOf(category),
                            _scroll.position.maxScrollExtent,
                          ),
                          duration: Durations.medium2,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
