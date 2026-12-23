import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

/// What a study button asks of one session, beside the person's settings:
/// the cards with its [tag] in place of the tags the settings choose, the
/// studyset with its [topics] or alone, whether cards ask their back first,
/// and whether to cram them, outside their schedules (the Watch screen's
/// Cram, 2026-10-13). Nothing of it is saved.
final class const StudyFocus({
  /// The tag whose cards alone are studied; null for the settings' choice.
  final TagRef? tag,

  /// Whether the studyset's topics are studied too.
  final bool topics = true,

  /// Whether front/back and vocabulary cards ask their back; null for as
  /// the settings have it.
  final bool? backFirst,

  /// Whether every card is gone through once, ratings moving none; else as
  /// the settings have it.
  final bool cram = false,

  /// Whether only what the exam the person prepares for covers is studied,
  /// its new cards at the pace that gets them through by the exam.
  final bool exam = false,
}) with Equatable {
  /// The focus [toQuery] wrote; null for a query without one, a session as
  /// the settings have it.
  static StudyFocus? fromQuery(Map<String, String> query) {
    if (query[_focusKey] != '1') {
      return null;
    }
    final tagId = query[_tagKey];
    final tagName = query[_tagNameKey];
    return StudyFocus(
      tag: tagId == null || tagName == null ? null : (id: tagId, name: tagName),
      topics: query[_topicsKey] != '0',
      backFirst: switch (query[_backFirstKey]) {
        '1' => true,
        '0' => false,
        _ => null,
      },
      cram: query[_cramKey] == '1',
      exam: query[_examKey] == '1',
    );
  }

  /// This focus as the query of the study route.
  Map<String, String> toQuery() => {
    _focusKey: '1',
    if (tag case final tag?) ...{_tagKey: tag.id, _tagNameKey: tag.name},
    _topicsKey: topics ? '1' : '0',
    if (backFirst case final backFirst?) _backFirstKey: backFirst ? '1' : '0',
    if (cram) _cramKey: '1',
    if (exam) _examKey: '1',
  };

  /// This focus asking the other side first.
  StudyFocus turned() => StudyFocus(
    tag: tag,
    topics: topics,
    backFirst: !(backFirst ?? false),
    cram: cram,
    exam: exam,
  );

  @override
  List<Object?> get props => [tag, topics, backFirst, cram, exam];
}

const _focusKey = 'focus';
const _tagKey = 'tag';
const _tagNameKey = 'tagName';
const _topicsKey = 'topics';
const _backFirstKey = 'back';
const _cramKey = 'cram';
const _examKey = 'exam';
