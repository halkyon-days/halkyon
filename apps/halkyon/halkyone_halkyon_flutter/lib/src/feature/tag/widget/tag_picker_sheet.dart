import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/jellyfin_tags_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/bloc/tags_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/manage_tags_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the person choose tags, those with the ids in [selected] chosen at
/// first. [onChanged] gets the choice after every tap, so however the sheet
/// closes, nothing is lost.
///
/// Typing narrows the tags to those whose name starts with it; a name no tag
/// has offers to create one, which is then chosen. Managing the tags
/// (renaming, recolouring, deleting) is a tap away in the header.
///
/// For a card of the studyset [within], it offers the tags of that
/// studyset's whole tree, those of no card and those chosen (the
/// developer's, 18 Dec 2026, as Manage tags shows a studyset's own);
/// every tag without.
Future<void> showTagPicker(
  BuildContext context, {
  required Set<String> selected,
  required ValueChanged<Set<String>> onChanged,
  String? within,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) => tagsBlocWithin(context, within, wholeTree: true),
      ),
      BlocProvider(
        create: (context) =>
            JellyfinTagsBloc(PersonDependencies.of(context).settings)
              ..add(const JellyfinTagsEventStarted()),
      ),
    ],
    child: _TagPicker(
      selected: selected,
      onChanged: onChanged,
      within: within,
    ),
  ),
);

class const _TagPicker({
  required final Set<String> selected,
  required final ValueChanged<Set<String>> onChanged,
  required final String? within,
}) extends StatefulWidget {
  @override
  State<_TagPicker> createState() => _TagPickerState();
}

class _TagPickerState() extends State<_TagPicker> {
  late var _selected = {...widget.selected};
  final _query = TextEditingController();

  /// The tags listed first: those chosen as the sheet opened and those
  /// created here, so a tap never moves a chip (the developer's, 1 Dec
  /// 2026).
  late final _first = {...widget.selected};

  /// Names of tags created here that aren't listed yet; each is chosen as
  /// it appears.
  final _created = <String>{};

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggle(String id, {required bool selected}) {
    setState(
      () => _selected = selected
          ? {..._selected, id}
          : ({..._selected}..remove(id)),
    );
    widget.onChanged(_selected);
  }

  /// Creates a tag named [name], with a colour the person picks, and
  /// chooses it.
  Future<void> _create(Tagging tagging, String name) async {
    final bloc = context.read<TagsBloc>();
    final content = await showTagSheet(
      context,
      tagging: tagging,
      initialName: tidyTagName(name),
    );
    if (content == null || !mounted) {
      return;
    }
    _created.add(canonicalTagName(content.name));
    bloc.add(TagsEventCreateRequested(content));
    _query.clear();
  }

  /// Chooses every tag created here that is now listed.
  void _chooseCreated(Tagging tagging) {
    final appeared = [for (final name in _created) ?tagging.named(name)];
    if (appeared.isEmpty) {
      return;
    }
    for (final tag in appeared) {
      _created.remove(canonicalTagName(tag.name));
      _first.add(tag.id);
    }
    setState(
      () => _selected = {..._selected, for (final tag in appeared) tag.id},
    );
    widget.onChanged(_selected);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<TagsBloc, TagsState>(
      listener: (context, state) {
        if (state case TagsStateLoaded(:final tagging)) {
          _chooseCreated(tagging);
        }
      },
      builder: (context, state) => SheetScaffold(
        title: l10n.tagPickerTitle,
        action: TextButton.icon(
          onPressed: () => showManageTagsSheet(
            context,
            within: widget.within,
            wholeTree: true,
          ),
          icon: const Icon(LucideIcons.settings2, size: 16),
          label: Text(l10n.tagPickerManage),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            ...switch (state) {
              TagsStateLoading() => [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: AppLoadingIndicator()),
                ),
              ],
              TagsStateFailed() => [Text(l10n.tagsReadFailed)],
              TagsStateLoaded(:final tagging, :final shown) => _choices(
                context,
                tagging,
                [
                  for (final tag in tagging.all)
                    if (_first.contains(tag.id) || shown.contains(tag)) tag,
                ],
              ),
            },
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// The tags [offered] to choose among, of all of [tagging].
  List<Widget> _choices(
    BuildContext context,
    Tagging tagging,
    List<Tag> offered,
  ) {
    final l10n = AppLocalizations.of(context);
    // Matched whatever the case; a tag made from it keeps the case typed.
    final query = canonicalTagName(_query.text);
    final typed = tidyTagName(_query.text);
    final matching = [
      for (final tag in offered)
        if (canonicalTagName(tag.name).startsWith(query)) tag,
    ];
    final shown = [
      ...matching.where((tag) => _first.contains(tag.id)),
      ...matching.where((tag) => !_first.contains(tag.id)),
    ];
    final canCreate = query.isNotEmpty && tagging.named(query) == null;
    final hidesJellyfin =
        context.select<JellyfinTagsBloc, bool?>((bloc) => bloc.state) ?? false;
    return [
      ListSearchBar(
        maxLength: TextLimits.name,
        // No keyboard popping up as the sheet opens: the person taps the
        // field when ready.
        controller: _query,
        hintText: l10n.tagPickerSearchLabel,
        onSubmitted: (text) => canCreate ? _create(tagging, text) : null,
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final tag in shown)
            // Faint while cards being studied leave it out.
            Opacity(
              opacity: hidesJellyfin && tag.fromJellyfin ? hiddenTagOpacity : 1,
              child: SelectableTagChip(
                tag: tag,
                selected: _selected.contains(tag.id),
                onSelected: (selected) => _toggle(tag.id, selected: selected),
              ),
            ),
          if (canCreate)
            ActionChip(
              avatar: const Icon(LucideIcons.plus, size: 16),
              label: Text(l10n.tagPickerCreate(typed)),
              onPressed: () => _create(tagging, typed),
            ),
        ],
      ),
    ];
  }
}
