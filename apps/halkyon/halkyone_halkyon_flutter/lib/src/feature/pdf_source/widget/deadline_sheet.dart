import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What the person chose in the deadline sheet.
sealed class const DeadlineChoice();

/// A deadline to set.
final class const DeadlineSet(final ReadingDeadline deadline)
    extends DeadlineChoice;

/// The deadline to go.
final class const DeadlineRemoved() extends DeadlineChoice;

/// Asks for a reading deadline of [source]: a page to reach (its last by
/// default, when its page count is known), the day to reach it by (two weeks
/// from today by default, at most five years on) and the day to start on
/// (today by default). Completes with what was chosen, or null when the
/// sheet was closed. With [chapters], a chapter may be picked instead of a
/// page: its last page becomes the target.
Future<DeadlineChoice?> chooseReadingDeadline(
  BuildContext context,
  PdfSource source, {
  Future<List<PdfChapter>>? chapters,
}) => showAdaptiveSheet<DeadlineChoice>(
  context,
  builder: (context) => _DeadlineSheet(source: source, chapters: chapters),
);

class const _DeadlineSheet({
  required final PdfSource source,
  required final Future<List<PdfChapter>>? chapters,
}) extends StatefulWidget {
  @override
  State<_DeadlineSheet> createState() => _DeadlineSheetState();
}

class _DeadlineSheetState() extends State<_DeadlineSheet> {
  late final _today = clock.now();
  late final ReadingDeadline? _current = widget.source.content.deadline;
  late int _page = _current?.targetPage ?? widget.source.content.pageCount ?? 1;

  /// Whether the target is a share of a Markdown file rather than a page:
  /// shown and typed in percent, kept as the part it reaches.
  late final _shares = widget.source.content.kind == FileKind.markdown;

  /// [page] as shown: its share of a Markdown file, else itself.
  int _shown(int page) => _shares ? markdownShareOf(page) : page;

  late final _pageField = TextEditingController(text: '${_shown(_page)}');
  late DateTime _due = switch (_current?.due) {
    final due? => DateTime(due.year, due.month, due.day),
    null => DateTime(_today.year, _today.month, _today.day + 14),
  };
  late DateTime? _start = switch (_current?.start) {
    final start? => DateTime(start.year, start.month, start.day),
    null => null,
  };

  @override
  void dispose() {
    _pageField.dispose();
    super.dispose();
  }

  int get _maxPage => widget.source.content.pageCount ?? 100000;

  void _setPage(int page) {
    setState(() => _page = page.clamp(1, _maxPage));
    final text = '${_shown(_page)}';
    _pageField.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// The page or part [typed] stands for.
  int _typed(String typed) {
    final value = int.tryParse(typed) ?? 1;
    return (_shares ? markdownPartOf(value.clamp(1, 100)) : value).clamp(
      1,
      _maxPage,
    );
  }

  /// The page or part a step before or after.
  int _step(int by) =>
      _shares ? markdownPartOf(markdownShareOf(_page) + by) : _page + by;

  /// The last page of the chapter at [index] of [chapters]: the page before
  /// the next one starts, the PDF's last for the last chapter.
  int _lastPageOf(List<PdfChapter> chapters, int index) =>
      index + 1 < chapters.length
      ? (chapters[index + 1].page - 1).clamp(chapters[index].page, _maxPage)
      : _maxPage;

  Future<DateTime?> _pick(DateTime initial, {DateTime? first}) =>
      showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: first ?? DateTime(_today.year, _today.month, _today.day),
        lastDate: DateTime(_today.year + 5, _today.month, _today.day),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final pageCount = widget.source.content.pageCount;
    return SheetScaffold(
      title: _current == null ? l10n.deadlineSheetSet : l10n.deadlineSheetEdit,
      footer: Row(
        children: [
          if (_current != null)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              onPressed: () =>
                  Navigator.of(context).pop(const DeadlineRemoved()),
              child: Text(l10n.deadlineRemove),
            ),
          const Spacer(),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(
              DeadlineSet(
                ReadingDeadline(
                  targetPage: _page,
                  due: calendarDayOf(_due),
                  start: _start == null ? null : calendarDayOf(_start!),
                ),
              ),
            ),
            child: Text(l10n.deadlineSave),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _shares ? l10n.markdownDeadlineHelp : l10n.deadlineSheetHelp,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton.outlined(
                icon: const Icon(LucideIcons.minus),
                tooltip: l10n.deadlineDecrease,
                onPressed: _page > 1 ? () => _setPage(_step(-1)) : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _pageField,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: _shares
                        ? l10n.markdownDeadlineReach
                        : pageCount == null
                        ? l10n.deadlineReachPage
                        : l10n.deadlineReachPageOf(pageCount),
                  ),
                  onChanged: (text) => setState(() => _page = _typed(text)),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                icon: const Icon(LucideIcons.plus),
                tooltip: l10n.deadlineIncrease,
                onPressed: _page < _maxPage ? () => _setPage(_step(1)) : null,
              ),
            ],
          ),
          if (widget.chapters case final chapters?)
            FutureBuilder(
              future: chapters,
              builder: (context, snapshot) {
                final found = snapshot.data;
                if (snapshot.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      l10n.deadlineChapterLoading,
                      style: theme.textTheme.bodySmall,
                    ),
                  );
                }
                if (found == null || found.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.deadlineChapter,
                    ),
                    items: [
                      for (final (index, chapter) in found.indexed)
                        if (_lastPageOf(found, index) case final last)
                          DropdownMenuItem(
                            value: last,
                            child: CutText(
                              _shares
                                  ? l10n.markdownDeadlineChapterEntry(
                                      chapter.title,
                                      markdownShareOf(last),
                                    )
                                  : l10n.deadlineChapterEntry(
                                      chapter.title,
                                      last,
                                    ),
                            ),
                          ),
                    ],
                    onChanged: (page) {
                      if (page != null) {
                        _setPage(page);
                      }
                    },
                  ),
                );
              },
            ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendarCheck),
            title: Text(l10n.deadlineBy),
            subtitle: Text(localizations.formatMediumDate(_due)),
            onTap: () async {
              if (await _pick(_due) case final picked?) {
                setState(() => _due = picked);
              }
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendarArrowUp),
            title: Text(l10n.deadlineStart),
            subtitle: Text(switch (_start) {
              final start? => localizations.formatMediumDate(start),
              null => l10n.deadlineStartToday,
            }),
            trailing: _start == null
                ? null
                : IconButton(
                    icon: const Icon(LucideIcons.x),
                    tooltip: l10n.deadlineStartReset,
                    onPressed: () => setState(() => _start = null),
                  ),
            onTap: () async {
              final latest = math.min(
                _due.millisecondsSinceEpoch,
                DateTime(
                  _today.year + 5,
                  _today.month,
                  _today.day,
                ).millisecondsSinceEpoch,
              );
              final initial =
                  _start ?? DateTime(_today.year, _today.month, _today.day);
              if (await _pick(
                    initial.millisecondsSinceEpoch > latest
                        ? DateTime.fromMillisecondsSinceEpoch(latest)
                        : initial,
                  )
                  case final picked?) {
                setState(() => _start = picked);
              }
            },
          ),
          Text(
            l10n.deadlineStartHelp,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
