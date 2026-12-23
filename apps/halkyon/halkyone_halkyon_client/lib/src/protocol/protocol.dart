/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:halkyone_base_client/halkyone_base_client.dart' as _i4gzqx1y;
import 'package:halkyone_halkyon_client/src/protocol/auth/device.dart'
    as _ioon5cqa;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/device_dictionary_file.dart'
    as _i4odgtp4;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/dictionary_hit.dart'
    as _ibllxbdu;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/dictionary_key_hit.dart'
    as _ipxemzxg;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/dictionary_source.dart'
    as _i0fom4tk;
import 'package:halkyone_halkyon_client/src/protocol/discussion/discussion_summary.dart'
    as _ia4utzz1;
import 'package:halkyone_halkyon_client/src/protocol/explore/copy_report.dart'
    as _icfsdxz3;
import 'package:halkyone_halkyon_client/src/protocol/explore/explore_entry.dart'
    as _ixtbgulh;
import 'package:halkyone_halkyon_client/src/protocol/explore/published_file_match.dart'
    as _iykn60do;
import 'package:halkyone_halkyon_client/src/protocol/feedback/feedback_view.dart'
    as _iu9rhxob;
import 'package:halkyone_halkyon_client/src/protocol/publish/release_info.dart'
    as _iw7ebm5j;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'asset/asset.dart' as _ipb7vkxr;
import 'asset/file_limit_exceeded_exception.dart' as _it5d94hq;
import 'asset/file_usage.dart' as _iurwo9k8;
import 'assistant/assistant_conversation.dart' as _ikd6xdrt;
import 'assistant/assistant_turn.dart' as _i5vmmfj2;
import 'auth/device.dart' as _i6c5ny7n;
import 'card/card.dart' as _ipiw1cmx;
import 'card/card_burial.dart' as _ia1q7gg2;
import 'card/card_revision.dart' as _ipbyuef1;
import 'common/not_found_exception.dart' as _i8oee73b;
import 'course/course.dart' as _id5akob6;
import 'course/course_archived.dart' as _ia2to6gp;
import 'course/course_favourite.dart' as _iub2otoc;
import 'course/course_step.dart' as _i5bioxh9;
import 'course/course_step_done.dart' as _ipw4yqdo;
import 'dictionary/device_dictionary_file.dart' as _iexe4ymt;
import 'dictionary/dictionary_credit.dart' as _ii4hopsr;
import 'dictionary/dictionary_entry.dart' as _i4ipxv77;
import 'dictionary/dictionary_hit.dart' as _ivbh47kc;
import 'dictionary/dictionary_key.dart' as _i9gd3xbn;
import 'dictionary/dictionary_key_hit.dart' as _i6b9unou;
import 'dictionary/dictionary_search_key.dart' as _ip3xfr1w;
import 'dictionary/dictionary_source.dart' as _ie12eb65;
import 'discussion/discussion_post_view.dart' as _ifltqotq;
import 'discussion/discussion_refusal.dart' as _iysrt1r7;
import 'discussion/discussion_refused_exception.dart' as _i1nsp6ib;
import 'discussion/discussion_summary.dart' as _i5mmlb7v;
import 'discussion/discussion_target.dart' as _ijf8cxgd;
import 'discussion/discussion_view.dart' as _ixby8mme;
import 'explore/copy_report.dart' as _i1e7dzqy;
import 'explore/explore_entry.dart' as _iaxdli27;
import 'explore/explore_query.dart' as _ibl9h9o9;
import 'explore/published_file_match.dart' as _iknl1rxs;
import 'explore/release_content.dart' as _ievpeb4f;
import 'explore/release_item.dart' as _iaswq7ap;
import 'explore/release_part.dart' as _i0tkr6he;
import 'feedback/feedback_decision.dart' as _idsmz0xa;
import 'feedback/feedback_message.dart' as _iqqrr7at;
import 'feedback/feedback_message_view.dart' as _inlv2ksv;
import 'feedback/feedback_person.dart' as _i8yyqgue;
import 'feedback/feedback_thread.dart' as _ihfcaz5v;
import 'feedback/feedback_view.dart' as _in90wtl8;
import 'grammar/grammar_check.dart' as _i9fqesmy;
import 'grammar/grammar_match.dart' as _ic4rezvx;
import 'grammar/grammar_refusal.dart' as _i0nzmh1m;
import 'grammar/grammar_refused_exception.dart' as _ixpk31s8;
import 'instance/instance_info.dart' as _iskrg2g3;
import 'learning_path/learning_path.dart' as _ivt5m868;
import 'learning_path/learning_path_answer.dart' as _iy9sv3bs;
import 'learning_path/learning_path_step.dart' as _irnpk9dc;
import 'learning_path/learning_path_step_revision.dart' as _i59qfu1l;
import 'note/note.dart' as _i9njjhyv;
import 'note/note_revision.dart' as _i6j5dng4;
import 'pdf_source/pdf_reading.dart' as _i4l20c7i;
import 'pdf_source/pdf_source.dart' as _iz838ro9;
import 'practice/practice_item.dart' as _iyx9y9hq;
import 'practice/practice_item_revision.dart' as _iogi2ccl;
import 'privacy/content_key.dart' as _imed3x5d;
import 'publish/publication.dart' as _i9o1kyhh;
import 'publish/publish_refusal.dart' as _iofgvwaa;
import 'publish/publish_refused_exception.dart' as _itdn8966;
import 'publish/release_info.dart' as _i7kd0wkp;
import 'review/review_log.dart' as _irzjbdqz;
import 'settings/person_settings.dart' as _irnhx5e5;
import 'studyset/studyset.dart' as _ikbclmae;
import 'tag/card_tag.dart' as _i6jz6nyq;
import 'tag/learning_path_tag.dart' as _i31v2f8r;
import 'tag/note_tag.dart' as _itkfn57x;
import 'tag/tag.dart' as _ie8t3ar4;
export 'asset/asset.dart';
export 'asset/file_limit_exceeded_exception.dart';
export 'asset/file_usage.dart';
export 'assistant/assistant_conversation.dart';
export 'assistant/assistant_turn.dart';
export 'auth/device.dart';
export 'card/card.dart';
export 'card/card_burial.dart';
export 'card/card_revision.dart';
export 'common/not_found_exception.dart';
export 'course/course.dart';
export 'course/course_archived.dart';
export 'course/course_favourite.dart';
export 'course/course_step.dart';
export 'course/course_step_done.dart';
export 'dictionary/device_dictionary_file.dart';
export 'dictionary/dictionary_credit.dart';
export 'dictionary/dictionary_entry.dart';
export 'dictionary/dictionary_hit.dart';
export 'dictionary/dictionary_key.dart';
export 'dictionary/dictionary_key_hit.dart';
export 'dictionary/dictionary_search_key.dart';
export 'dictionary/dictionary_source.dart';
export 'discussion/discussion_post_view.dart';
export 'discussion/discussion_refusal.dart';
export 'discussion/discussion_refused_exception.dart';
export 'discussion/discussion_summary.dart';
export 'discussion/discussion_target.dart';
export 'discussion/discussion_view.dart';
export 'explore/copy_report.dart';
export 'explore/explore_entry.dart';
export 'explore/explore_query.dart';
export 'explore/published_file_match.dart';
export 'explore/release_content.dart';
export 'explore/release_item.dart';
export 'explore/release_part.dart';
export 'feedback/feedback_decision.dart';
export 'feedback/feedback_message.dart';
export 'feedback/feedback_message_view.dart';
export 'feedback/feedback_person.dart';
export 'feedback/feedback_thread.dart';
export 'feedback/feedback_view.dart';
export 'grammar/grammar_check.dart';
export 'grammar/grammar_match.dart';
export 'grammar/grammar_refusal.dart';
export 'grammar/grammar_refused_exception.dart';
export 'instance/instance_info.dart';
export 'learning_path/learning_path.dart';
export 'learning_path/learning_path_answer.dart';
export 'learning_path/learning_path_step.dart';
export 'learning_path/learning_path_step_revision.dart';
export 'note/note.dart';
export 'note/note_revision.dart';
export 'pdf_source/pdf_reading.dart';
export 'pdf_source/pdf_source.dart';
export 'practice/practice_item.dart';
export 'practice/practice_item_revision.dart';
export 'privacy/content_key.dart';
export 'publish/publication.dart';
export 'publish/publish_refusal.dart';
export 'publish/publish_refused_exception.dart';
export 'publish/release_info.dart';
export 'review/review_log.dart';
export 'settings/person_settings.dart';
export 'studyset/studyset.dart';
export 'tag/card_tag.dart';
export 'tag/learning_path_tag.dart';
export 'tag/note_tag.dart';
export 'tag/tag.dart';
export 'client.dart';
export 'sync_tables.dart';

class Protocol extends _isd.DatabaseSerializationManager
    implements _isd.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_ipb7vkxr.Asset>,
          _isc.getType<_it5d94hq.FileLimitExceededException>,
          _isc.getType<_iurwo9k8.FileUsage>,
          _isc.getType<_ikd6xdrt.AssistantConversation>,
          _isc.getType<_i5vmmfj2.AssistantTurn>,
          _isc.getType<_i6c5ny7n.Device>,
          _isc.getType<_ipiw1cmx.Card>,
          _isc.getType<_ia1q7gg2.CardBurial>,
          _isc.getType<_ipbyuef1.CardRevision>,
          _isc.getType<_i8oee73b.NotFoundException>,
          _isc.getType<_id5akob6.Course>,
          _isc.getType<_ia2to6gp.CourseArchived>,
          _isc.getType<_iub2otoc.CourseFavourite>,
          _isc.getType<_i5bioxh9.CourseStep>,
          _isc.getType<_ipw4yqdo.CourseStepDone>,
          _isc.getType<_iexe4ymt.DeviceDictionaryFile>,
          _isc.getType<_ii4hopsr.DictionaryCredit>,
          _isc.getType<_i4ipxv77.DictionaryEntry>,
          _isc.getType<_ivbh47kc.DictionaryHit>,
          _isc.getType<_i9gd3xbn.DictionaryKey>,
          _isc.getType<_i6b9unou.DictionaryKeyHit>,
          _isc.getType<_ip3xfr1w.DictionarySearchKey>,
          _isc.getType<_ie12eb65.DictionarySource>,
          _isc.getType<_ifltqotq.DiscussionPostView>,
          _isc.getType<_iysrt1r7.DiscussionRefusal>,
          _isc.getType<_i1nsp6ib.DiscussionRefusedException>,
          _isc.getType<_i5mmlb7v.DiscussionSummary>,
          _isc.getType<_ijf8cxgd.DiscussionTarget>,
          _isc.getType<_ixby8mme.DiscussionView>,
          _isc.getType<_i1e7dzqy.CopyReport>,
          _isc.getType<_iaxdli27.ExploreEntry>,
          _isc.getType<_ibl9h9o9.ExploreQuery>,
          _isc.getType<_iknl1rxs.PublishedFileMatch>,
          _isc.getType<_ievpeb4f.ReleaseContent>,
          _isc.getType<_iaswq7ap.ReleaseItem>,
          _isc.getType<_i0tkr6he.ReleasePart>,
          _isc.getType<_idsmz0xa.FeedbackDecision>,
          _isc.getType<_iqqrr7at.FeedbackMessage>,
          _isc.getType<_inlv2ksv.FeedbackMessageView>,
          _isc.getType<_i8yyqgue.FeedbackPerson>,
          _isc.getType<_ihfcaz5v.FeedbackThread>,
          _isc.getType<_in90wtl8.FeedbackView>,
          _isc.getType<_i9fqesmy.GrammarCheck>,
          _isc.getType<_ic4rezvx.GrammarMatch>,
          _isc.getType<_i0nzmh1m.GrammarRefusal>,
          _isc.getType<_ixpk31s8.GrammarRefusedException>,
          _isc.getType<_iskrg2g3.InstanceInfo>,
          _isc.getType<_ivt5m868.LearningPath>,
          _isc.getType<_iy9sv3bs.LearningPathAnswer>,
          _isc.getType<_irnpk9dc.LearningPathStep>,
          _isc.getType<_i59qfu1l.LearningPathStepRevision>,
          _isc.getType<_i9njjhyv.Note>,
          _isc.getType<_i6j5dng4.NoteRevision>,
          _isc.getType<_i4l20c7i.PdfReading>,
          _isc.getType<_iz838ro9.PdfSource>,
          _isc.getType<_iyx9y9hq.PracticeItem>,
          _isc.getType<_iogi2ccl.PracticeItemRevision>,
          _isc.getType<_imed3x5d.ContentKey>,
          _isc.getType<_i9o1kyhh.Publication>,
          _isc.getType<_iofgvwaa.PublishRefusal>,
          _isc.getType<_itdn8966.PublishRefusedException>,
          _isc.getType<_i7kd0wkp.ReleaseInfo>,
          _isc.getType<_irzjbdqz.ReviewLog>,
          _isc.getType<_irnhx5e5.PersonSettings>,
          _isc.getType<_ikbclmae.Studyset>,
          _isc.getType<_i6jz6nyq.CardTag>,
          _isc.getType<_i31v2f8r.LearningPathTag>,
          _isc.getType<_itkfn57x.NoteTag>,
          _isc.getType<_ie8t3ar4.Tag>,
          _isc.getType<_ipb7vkxr.Asset?>,
          _isc.getType<_it5d94hq.FileLimitExceededException?>,
          _isc.getType<_iurwo9k8.FileUsage?>,
          _isc.getType<_ikd6xdrt.AssistantConversation?>,
          _isc.getType<_i5vmmfj2.AssistantTurn?>,
          _isc.getType<_i6c5ny7n.Device?>,
          _isc.getType<_ipiw1cmx.Card?>,
          _isc.getType<_ia1q7gg2.CardBurial?>,
          _isc.getType<_ipbyuef1.CardRevision?>,
          _isc.getType<_i8oee73b.NotFoundException?>,
          _isc.getType<_id5akob6.Course?>,
          _isc.getType<_ia2to6gp.CourseArchived?>,
          _isc.getType<_iub2otoc.CourseFavourite?>,
          _isc.getType<_i5bioxh9.CourseStep?>,
          _isc.getType<_ipw4yqdo.CourseStepDone?>,
          _isc.getType<_iexe4ymt.DeviceDictionaryFile?>,
          _isc.getType<_ii4hopsr.DictionaryCredit?>,
          _isc.getType<_i4ipxv77.DictionaryEntry?>,
          _isc.getType<_ivbh47kc.DictionaryHit?>,
          _isc.getType<_i9gd3xbn.DictionaryKey?>,
          _isc.getType<_i6b9unou.DictionaryKeyHit?>,
          _isc.getType<_ip3xfr1w.DictionarySearchKey?>,
          _isc.getType<_ie12eb65.DictionarySource?>,
          _isc.getType<_ifltqotq.DiscussionPostView?>,
          _isc.getType<_iysrt1r7.DiscussionRefusal?>,
          _isc.getType<_i1nsp6ib.DiscussionRefusedException?>,
          _isc.getType<_i5mmlb7v.DiscussionSummary?>,
          _isc.getType<_ijf8cxgd.DiscussionTarget?>,
          _isc.getType<_ixby8mme.DiscussionView?>,
          _isc.getType<_i1e7dzqy.CopyReport?>,
          _isc.getType<_iaxdli27.ExploreEntry?>,
          _isc.getType<_ibl9h9o9.ExploreQuery?>,
          _isc.getType<_iknl1rxs.PublishedFileMatch?>,
          _isc.getType<_ievpeb4f.ReleaseContent?>,
          _isc.getType<_iaswq7ap.ReleaseItem?>,
          _isc.getType<_i0tkr6he.ReleasePart?>,
          _isc.getType<_idsmz0xa.FeedbackDecision?>,
          _isc.getType<_iqqrr7at.FeedbackMessage?>,
          _isc.getType<_inlv2ksv.FeedbackMessageView?>,
          _isc.getType<_i8yyqgue.FeedbackPerson?>,
          _isc.getType<_ihfcaz5v.FeedbackThread?>,
          _isc.getType<_in90wtl8.FeedbackView?>,
          _isc.getType<_i9fqesmy.GrammarCheck?>,
          _isc.getType<_ic4rezvx.GrammarMatch?>,
          _isc.getType<_i0nzmh1m.GrammarRefusal?>,
          _isc.getType<_ixpk31s8.GrammarRefusedException?>,
          _isc.getType<_iskrg2g3.InstanceInfo?>,
          _isc.getType<_ivt5m868.LearningPath?>,
          _isc.getType<_iy9sv3bs.LearningPathAnswer?>,
          _isc.getType<_irnpk9dc.LearningPathStep?>,
          _isc.getType<_i59qfu1l.LearningPathStepRevision?>,
          _isc.getType<_i9njjhyv.Note?>,
          _isc.getType<_i6j5dng4.NoteRevision?>,
          _isc.getType<_i4l20c7i.PdfReading?>,
          _isc.getType<_iz838ro9.PdfSource?>,
          _isc.getType<_iyx9y9hq.PracticeItem?>,
          _isc.getType<_iogi2ccl.PracticeItemRevision?>,
          _isc.getType<_imed3x5d.ContentKey?>,
          _isc.getType<_i9o1kyhh.Publication?>,
          _isc.getType<_iofgvwaa.PublishRefusal?>,
          _isc.getType<_itdn8966.PublishRefusedException?>,
          _isc.getType<_i7kd0wkp.ReleaseInfo?>,
          _isc.getType<_irzjbdqz.ReviewLog?>,
          _isc.getType<_irnhx5e5.PersonSettings?>,
          _isc.getType<_ikbclmae.Studyset?>,
          _isc.getType<_i6jz6nyq.CardTag?>,
          _isc.getType<_i31v2f8r.LearningPathTag?>,
          _isc.getType<_itkfn57x.NoteTag?>,
          _isc.getType<_ie8t3ar4.Tag?>,
          _isc.getType<List<_isc.UuidValue>>,
          _isc.getType<List<String>>,
          _isc.getType<List<_ii4hopsr.DictionaryCredit>>,
          _isc.getType<List<_ifltqotq.DiscussionPostView>>,
          _isc.getType<List<_iaswq7ap.ReleaseItem>>,
          _isc.getType<List<_inlv2ksv.FeedbackMessageView>>,
          _isc.getType<List<_ic4rezvx.GrammarMatch>>,
          _isc.getType<List<String>?>,
          _isc.getType<List<_i7kd0wkp.ReleaseInfo>>,
          _isc.getType<List<_isc.UuidValue>?>,
          _isc.getType<List<_ioon5cqa.Device>>,
          _isc.getType<List<_i4odgtp4.DeviceDictionaryFile>>,
          _isc.getType<List<_i0fom4tk.DictionarySource>>,
          _isc.getType<List<_ibllxbdu.DictionaryHit>>,
          _isc.getType<List<_ipxemzxg.DictionaryKeyHit>>,
          _isc.getType<List<String>>,
          _isc.getType<Map<String, String>>,
          _isc.getType<List<_ia4utzz1.DiscussionSummary>>,
          _isc.getType<List<_ixtbgulh.ExploreEntry>>,
          _isc.getType<List<_iykn60do.PublishedFileMatch>>,
          _isc.getType<List<_isc.UuidValue>>,
          _isc.getType<List<_iw7ebm5j.ReleaseInfo>>,
          _isc.getType<List<_icfsdxz3.CopyReport>>,
          _isc.getType<List<_iu9rhxob.FeedbackView>>,
          _isc.getType<Map<String, String>?>,
          _isc.getType<List<_isc.UuidValue>?>,
          _isc.getType<List<String>?>,
        ],
        modules: const [
          _i4gzqx1y.Protocol.new,
          _iaic.Protocol.new,
          _ipulbpi2.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'Asset',
          'FileLimitExceededException',
          'FileUsage',
          'AssistantConversation',
          'AssistantTurn',
          'Device',
          'Card',
          'CardBurial',
          'CardRevision',
          'NotFoundException',
          'Course',
          'CourseArchived',
          'CourseFavourite',
          'CourseStep',
          'CourseStepDone',
          'DeviceDictionaryFile',
          'DictionaryCredit',
          'DictionaryEntry',
          'DictionaryHit',
          'DictionaryKey',
          'DictionaryKeyHit',
          'DictionarySearchKey',
          'DictionarySource',
          'DiscussionPostView',
          'DiscussionRefusal',
          'DiscussionRefusedException',
          'DiscussionSummary',
          'DiscussionTarget',
          'DiscussionView',
          'CopyReport',
          'ExploreEntry',
          'ExploreQuery',
          'PublishedFileMatch',
          'ReleaseContent',
          'ReleaseItem',
          'ReleasePart',
          'FeedbackDecision',
          'FeedbackMessage',
          'FeedbackMessageView',
          'FeedbackPerson',
          'FeedbackThread',
          'FeedbackView',
          'GrammarCheck',
          'GrammarMatch',
          'GrammarRefusal',
          'GrammarRefusedException',
          'InstanceInfo',
          'LearningPath',
          'LearningPathAnswer',
          'LearningPathStep',
          'LearningPathStepRevision',
          'Note',
          'NoteRevision',
          'PdfReading',
          'PdfSource',
          'PracticeItem',
          'PracticeItemRevision',
          'ContentKey',
          'Publication',
          'PublishRefusal',
          'PublishRefusedException',
          'ReleaseInfo',
          'ReviewLog',
          'PersonSettings',
          'Studyset',
          'CardTag',
          'LearningPathTag',
          'NoteTag',
          'Tag',
        ],
      );

  static List<_isd.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._i4gzqx1y.Protocol() is _isd.DatabaseSerializationManager
        ? (_i4gzqx1y.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
    ..._iaic.Protocol() is _isd.DatabaseSerializationManager
        ? (_iaic.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
    ..._ipulbpi2.Protocol() is _isd.DatabaseSerializationManager
        ? (_ipulbpi2.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
    ..._iacc.Protocol() is _isd.DatabaseSerializationManager
        ? (_iacc.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
  ];

  static List<_isd.TableDefinition> get _ownTableDefinitions => [
    _isd.TableDefinition(
      name: 'asset',
      dartName: 'Asset',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'sha256',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'mimeType',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'byteSize',
          columnType: _isd.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'asset_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'asset_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'asset_hash_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'sha256',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'assistant_conversation',
      dartName: 'AssistantConversation',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'assistant_conversation_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'assistant_conversation_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'assistant_turn',
      dartName: 'AssistantTurn',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'conversationId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'assistant_turn_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'assistant_turn_fk_1',
          columns: ['conversationId'],
          referenceTable: 'assistant_conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'assistant_turn_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'assistant_turn_conversation_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'conversationId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'card',
      dartName: 'Card',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'studysetId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'card_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'card_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'card_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'card_studyset_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'card_burial',
      dartName: 'CardBurial',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'cardId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'buriedAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'card_burial_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'card_burial_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'card_burial_card_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'cardId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'card_revision',
      dartName: 'CardRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'cardId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'parents',
          columnType: _isd.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isd.ColumnDefinition(
          name: 'authorId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'reportId',
          columnType: _isd.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'card_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'card_revision_fk_1',
          columns: ['cardId'],
          referenceTable: 'card',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'card_revision_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'card_revision_card_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'cardId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'card_tag',
      dartName: 'CardTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'cardId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'tagId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'card_tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'card_tag_fk_1',
          columns: ['tagId'],
          referenceTable: 'tag',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'card_tag_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'card_tag_card_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'cardId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'card_tag_tag_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'tagId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'content_key',
      dartName: 'ContentKey',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'dataKeyId',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'kind',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'studysetId',
          columnType: _isd.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isd.ColumnDefinition(
          name: 'sealedKey',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'createdAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'content_key_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'content_key_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'course',
      dartName: 'Course',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'course_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'course_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'course_archived',
      dartName: 'CourseArchived',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'courseId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'archivedAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'course_archived_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'course_archived_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'course_archived_course_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'courseId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'course_favourite',
      dartName: 'CourseFavourite',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'courseId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'starredAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'course_favourite_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'course_favourite_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'course_favourite_course_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'courseId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'course_step',
      dartName: 'CourseStep',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'courseId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'course_step_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'course_step_fk_1',
          columns: ['courseId'],
          referenceTable: 'course',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'course_step_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'course_step_course_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'courseId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'course_step_done',
      dartName: 'CourseStepDone',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'stepId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'day',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'course_step_done_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'course_step_done_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'course_step_done_step_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'stepId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'feedback_decision',
      dartName: 'FeedbackDecision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'threadId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'decision',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'feedback_decision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'feedback_decision_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'feedback_decision_thread_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'threadId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'feedback_message',
      dartName: 'FeedbackMessage',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'threadId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'feedback_message_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'feedback_message_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'feedback_message_thread_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'threadId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'feedback_thread',
      dartName: 'FeedbackThread',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'publicationId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'kind',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'feedback_thread_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'feedback_thread_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'feedback_thread_publication_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'publicationId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'learning_path',
      dartName: 'LearningPath',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'studysetId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'learning_path_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'learning_path_studyset_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'learning_path_answer',
      dartName: 'LearningPathAnswer',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'stepId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'answeredAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isd.ColumnDefinition(
          name: 'outcome',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'answer',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_answer_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'learning_path_answer_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'learning_path_answer_step_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'stepId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'answeredAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'learning_path_step',
      dartName: 'LearningPathStep',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'pathId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'kind',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_step_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_step_fk_1',
          columns: ['pathId'],
          referenceTable: 'learning_path',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'learning_path_step_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'learning_path_step_path_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'pathId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'learning_path_step_revision',
      dartName: 'LearningPathStepRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'stepId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'parents',
          columnType: _isd.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isd.ColumnDefinition(
          name: 'authorId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'reportId',
          columnType: _isd.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_step_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_step_revision_fk_1',
          columns: ['stepId'],
          referenceTable: 'learning_path_step',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'learning_path_step_revision_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'learning_path_step_revision_step_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'stepId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'learning_path_tag',
      dartName: 'LearningPathTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'pathId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'tagId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'learning_path_tag_fk_1',
          columns: ['tagId'],
          referenceTable: 'tag',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'learning_path_tag_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'learning_path_tag_path_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'pathId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'learning_path_tag_tag_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'tagId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'note',
      dartName: 'Note',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'studysetId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'note_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'note_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'note_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'note_studyset_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'note_revision',
      dartName: 'NoteRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'noteId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'parents',
          columnType: _isd.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isd.ColumnDefinition(
          name: 'authorId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'reportId',
          columnType: _isd.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'note_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'note_revision_fk_1',
          columns: ['noteId'],
          referenceTable: 'note',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'note_revision_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'note_revision_note_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'noteId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'note_tag',
      dartName: 'NoteTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'noteId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'tagId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'note_tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'note_tag_fk_1',
          columns: ['tagId'],
          referenceTable: 'tag',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'note_tag_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'note_tag_note_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'noteId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'note_tag_tag_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'tagId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'pdf_reading',
      dartName: 'PdfReading',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'pdfSourceId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'readAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isd.ColumnDefinition(
          name: 'kind',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'page',
          columnType: _isd.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'pdf_reading_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'pdf_reading_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'pdf_reading_source_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'pdfSourceId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'readAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'pdf_source',
      dartName: 'PdfSource',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'studysetId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'a0\'',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'pdf_source_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'pdf_source_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'pdf_source_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'pdf_source_studyset_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'person_settings',
      dartName: 'PersonSettings',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'person_settings_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'person_settings_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'practice_item',
      dartName: 'PracticeItem',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'studysetId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'kind',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'environmentId',
          columnType: _isd.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'practice_item_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'practice_item_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'practice_item_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'practice_item_studyset_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'practice_item_revision',
      dartName: 'PracticeItemRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'itemId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'parents',
          columnType: _isd.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isd.ColumnDefinition(
          name: 'authorId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'practice_item_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'practice_item_revision_fk_1',
          columns: ['itemId'],
          referenceTable: 'practice_item',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'practice_item_revision_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'practice_item_revision_item_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'itemId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'review_log',
      dartName: 'ReviewLog',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'cardId',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isd.ColumnDefinition(
          name: 'rating',
          columnType: _isd.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isd.ColumnDefinition(
          name: 'reviewedAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isd.ColumnDefinition(
          name: 'durationMs',
          columnType: _isd.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isd.ColumnDefinition(
          name: 'mode',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'review\'',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'review_log_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'review_log_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'review_log_card_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'cardId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'reviewedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'studyset',
      dartName: 'Studyset',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'parentId',
          columnType: _isd.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isd.ColumnDefinition(
          name: 'position',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'a0\'',
        ),
        _isd.ColumnDefinition(
          name: 'archivedAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isd.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isd.ColumnDefinition(
          name: 'starredAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isd.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isd.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'studyset_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'studyset_fk_1',
          columns: ['parentId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isd.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'studyset_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'studyset_parent_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'parentId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'position',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'tag',
      dartName: 'Tag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'tag_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ipb7vkxr.Asset) {
      return _ipb7vkxr.Asset.fromJson(data) as T;
    }
    if (t == _it5d94hq.FileLimitExceededException) {
      return _it5d94hq.FileLimitExceededException.fromJson(data) as T;
    }
    if (t == _iurwo9k8.FileUsage) {
      return _iurwo9k8.FileUsage.fromJson(data) as T;
    }
    if (t == _ikd6xdrt.AssistantConversation) {
      return _ikd6xdrt.AssistantConversation.fromJson(data) as T;
    }
    if (t == _i5vmmfj2.AssistantTurn) {
      return _i5vmmfj2.AssistantTurn.fromJson(data) as T;
    }
    if (t == _i6c5ny7n.Device) {
      return _i6c5ny7n.Device.fromJson(data) as T;
    }
    if (t == _ipiw1cmx.Card) {
      return _ipiw1cmx.Card.fromJson(data) as T;
    }
    if (t == _ia1q7gg2.CardBurial) {
      return _ia1q7gg2.CardBurial.fromJson(data) as T;
    }
    if (t == _ipbyuef1.CardRevision) {
      return _ipbyuef1.CardRevision.fromJson(data) as T;
    }
    if (t == _i8oee73b.NotFoundException) {
      return _i8oee73b.NotFoundException.fromJson(data) as T;
    }
    if (t == _id5akob6.Course) {
      return _id5akob6.Course.fromJson(data) as T;
    }
    if (t == _ia2to6gp.CourseArchived) {
      return _ia2to6gp.CourseArchived.fromJson(data) as T;
    }
    if (t == _iub2otoc.CourseFavourite) {
      return _iub2otoc.CourseFavourite.fromJson(data) as T;
    }
    if (t == _i5bioxh9.CourseStep) {
      return _i5bioxh9.CourseStep.fromJson(data) as T;
    }
    if (t == _ipw4yqdo.CourseStepDone) {
      return _ipw4yqdo.CourseStepDone.fromJson(data) as T;
    }
    if (t == _iexe4ymt.DeviceDictionaryFile) {
      return _iexe4ymt.DeviceDictionaryFile.fromJson(data) as T;
    }
    if (t == _ii4hopsr.DictionaryCredit) {
      return _ii4hopsr.DictionaryCredit.fromJson(data) as T;
    }
    if (t == _i4ipxv77.DictionaryEntry) {
      return _i4ipxv77.DictionaryEntry.fromJson(data) as T;
    }
    if (t == _ivbh47kc.DictionaryHit) {
      return _ivbh47kc.DictionaryHit.fromJson(data) as T;
    }
    if (t == _i9gd3xbn.DictionaryKey) {
      return _i9gd3xbn.DictionaryKey.fromJson(data) as T;
    }
    if (t == _i6b9unou.DictionaryKeyHit) {
      return _i6b9unou.DictionaryKeyHit.fromJson(data) as T;
    }
    if (t == _ip3xfr1w.DictionarySearchKey) {
      return _ip3xfr1w.DictionarySearchKey.fromJson(data) as T;
    }
    if (t == _ie12eb65.DictionarySource) {
      return _ie12eb65.DictionarySource.fromJson(data) as T;
    }
    if (t == _ifltqotq.DiscussionPostView) {
      return _ifltqotq.DiscussionPostView.fromJson(data) as T;
    }
    if (t == _iysrt1r7.DiscussionRefusal) {
      return _iysrt1r7.DiscussionRefusal.fromJson(data) as T;
    }
    if (t == _i1nsp6ib.DiscussionRefusedException) {
      return _i1nsp6ib.DiscussionRefusedException.fromJson(data) as T;
    }
    if (t == _i5mmlb7v.DiscussionSummary) {
      return _i5mmlb7v.DiscussionSummary.fromJson(data) as T;
    }
    if (t == _ijf8cxgd.DiscussionTarget) {
      return _ijf8cxgd.DiscussionTarget.fromJson(data) as T;
    }
    if (t == _ixby8mme.DiscussionView) {
      return _ixby8mme.DiscussionView.fromJson(data) as T;
    }
    if (t == _i1e7dzqy.CopyReport) {
      return _i1e7dzqy.CopyReport.fromJson(data) as T;
    }
    if (t == _iaxdli27.ExploreEntry) {
      return _iaxdli27.ExploreEntry.fromJson(data) as T;
    }
    if (t == _ibl9h9o9.ExploreQuery) {
      return _ibl9h9o9.ExploreQuery.fromJson(data) as T;
    }
    if (t == _iknl1rxs.PublishedFileMatch) {
      return _iknl1rxs.PublishedFileMatch.fromJson(data) as T;
    }
    if (t == _ievpeb4f.ReleaseContent) {
      return _ievpeb4f.ReleaseContent.fromJson(data) as T;
    }
    if (t == _iaswq7ap.ReleaseItem) {
      return _iaswq7ap.ReleaseItem.fromJson(data) as T;
    }
    if (t == _i0tkr6he.ReleasePart) {
      return _i0tkr6he.ReleasePart.fromJson(data) as T;
    }
    if (t == _idsmz0xa.FeedbackDecision) {
      return _idsmz0xa.FeedbackDecision.fromJson(data) as T;
    }
    if (t == _iqqrr7at.FeedbackMessage) {
      return _iqqrr7at.FeedbackMessage.fromJson(data) as T;
    }
    if (t == _inlv2ksv.FeedbackMessageView) {
      return _inlv2ksv.FeedbackMessageView.fromJson(data) as T;
    }
    if (t == _i8yyqgue.FeedbackPerson) {
      return _i8yyqgue.FeedbackPerson.fromJson(data) as T;
    }
    if (t == _ihfcaz5v.FeedbackThread) {
      return _ihfcaz5v.FeedbackThread.fromJson(data) as T;
    }
    if (t == _in90wtl8.FeedbackView) {
      return _in90wtl8.FeedbackView.fromJson(data) as T;
    }
    if (t == _i9fqesmy.GrammarCheck) {
      return _i9fqesmy.GrammarCheck.fromJson(data) as T;
    }
    if (t == _ic4rezvx.GrammarMatch) {
      return _ic4rezvx.GrammarMatch.fromJson(data) as T;
    }
    if (t == _i0nzmh1m.GrammarRefusal) {
      return _i0nzmh1m.GrammarRefusal.fromJson(data) as T;
    }
    if (t == _ixpk31s8.GrammarRefusedException) {
      return _ixpk31s8.GrammarRefusedException.fromJson(data) as T;
    }
    if (t == _iskrg2g3.InstanceInfo) {
      return _iskrg2g3.InstanceInfo.fromJson(data) as T;
    }
    if (t == _ivt5m868.LearningPath) {
      return _ivt5m868.LearningPath.fromJson(data) as T;
    }
    if (t == _iy9sv3bs.LearningPathAnswer) {
      return _iy9sv3bs.LearningPathAnswer.fromJson(data) as T;
    }
    if (t == _irnpk9dc.LearningPathStep) {
      return _irnpk9dc.LearningPathStep.fromJson(data) as T;
    }
    if (t == _i59qfu1l.LearningPathStepRevision) {
      return _i59qfu1l.LearningPathStepRevision.fromJson(data) as T;
    }
    if (t == _i9njjhyv.Note) {
      return _i9njjhyv.Note.fromJson(data) as T;
    }
    if (t == _i6j5dng4.NoteRevision) {
      return _i6j5dng4.NoteRevision.fromJson(data) as T;
    }
    if (t == _i4l20c7i.PdfReading) {
      return _i4l20c7i.PdfReading.fromJson(data) as T;
    }
    if (t == _iz838ro9.PdfSource) {
      return _iz838ro9.PdfSource.fromJson(data) as T;
    }
    if (t == _iyx9y9hq.PracticeItem) {
      return _iyx9y9hq.PracticeItem.fromJson(data) as T;
    }
    if (t == _iogi2ccl.PracticeItemRevision) {
      return _iogi2ccl.PracticeItemRevision.fromJson(data) as T;
    }
    if (t == _imed3x5d.ContentKey) {
      return _imed3x5d.ContentKey.fromJson(data) as T;
    }
    if (t == _i9o1kyhh.Publication) {
      return _i9o1kyhh.Publication.fromJson(data) as T;
    }
    if (t == _iofgvwaa.PublishRefusal) {
      return _iofgvwaa.PublishRefusal.fromJson(data) as T;
    }
    if (t == _itdn8966.PublishRefusedException) {
      return _itdn8966.PublishRefusedException.fromJson(data) as T;
    }
    if (t == _i7kd0wkp.ReleaseInfo) {
      return _i7kd0wkp.ReleaseInfo.fromJson(data) as T;
    }
    if (t == _irzjbdqz.ReviewLog) {
      return _irzjbdqz.ReviewLog.fromJson(data) as T;
    }
    if (t == _irnhx5e5.PersonSettings) {
      return _irnhx5e5.PersonSettings.fromJson(data) as T;
    }
    if (t == _ikbclmae.Studyset) {
      return _ikbclmae.Studyset.fromJson(data) as T;
    }
    if (t == _i6jz6nyq.CardTag) {
      return _i6jz6nyq.CardTag.fromJson(data) as T;
    }
    if (t == _i31v2f8r.LearningPathTag) {
      return _i31v2f8r.LearningPathTag.fromJson(data) as T;
    }
    if (t == _itkfn57x.NoteTag) {
      return _itkfn57x.NoteTag.fromJson(data) as T;
    }
    if (t == _ie8t3ar4.Tag) {
      return _ie8t3ar4.Tag.fromJson(data) as T;
    }
    if (t == _isc.getType<_ipb7vkxr.Asset?>()) {
      return (data != null ? _ipb7vkxr.Asset.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_it5d94hq.FileLimitExceededException?>()) {
      return (data != null
              ? _it5d94hq.FileLimitExceededException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iurwo9k8.FileUsage?>()) {
      return (data != null ? _iurwo9k8.FileUsage.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ikd6xdrt.AssistantConversation?>()) {
      return (data != null
              ? _ikd6xdrt.AssistantConversation.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i5vmmfj2.AssistantTurn?>()) {
      return (data != null ? _i5vmmfj2.AssistantTurn.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i6c5ny7n.Device?>()) {
      return (data != null ? _i6c5ny7n.Device.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ipiw1cmx.Card?>()) {
      return (data != null ? _ipiw1cmx.Card.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ia1q7gg2.CardBurial?>()) {
      return (data != null ? _ia1q7gg2.CardBurial.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ipbyuef1.CardRevision?>()) {
      return (data != null ? _ipbyuef1.CardRevision.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i8oee73b.NotFoundException?>()) {
      return (data != null ? _i8oee73b.NotFoundException.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_id5akob6.Course?>()) {
      return (data != null ? _id5akob6.Course.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ia2to6gp.CourseArchived?>()) {
      return (data != null ? _ia2to6gp.CourseArchived.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iub2otoc.CourseFavourite?>()) {
      return (data != null ? _iub2otoc.CourseFavourite.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i5bioxh9.CourseStep?>()) {
      return (data != null ? _i5bioxh9.CourseStep.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ipw4yqdo.CourseStepDone?>()) {
      return (data != null ? _ipw4yqdo.CourseStepDone.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iexe4ymt.DeviceDictionaryFile?>()) {
      return (data != null
              ? _iexe4ymt.DeviceDictionaryFile.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ii4hopsr.DictionaryCredit?>()) {
      return (data != null ? _ii4hopsr.DictionaryCredit.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4ipxv77.DictionaryEntry?>()) {
      return (data != null ? _i4ipxv77.DictionaryEntry.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ivbh47kc.DictionaryHit?>()) {
      return (data != null ? _ivbh47kc.DictionaryHit.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i9gd3xbn.DictionaryKey?>()) {
      return (data != null ? _i9gd3xbn.DictionaryKey.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i6b9unou.DictionaryKeyHit?>()) {
      return (data != null ? _i6b9unou.DictionaryKeyHit.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ip3xfr1w.DictionarySearchKey?>()) {
      return (data != null
              ? _ip3xfr1w.DictionarySearchKey.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ie12eb65.DictionarySource?>()) {
      return (data != null ? _ie12eb65.DictionarySource.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ifltqotq.DiscussionPostView?>()) {
      return (data != null ? _ifltqotq.DiscussionPostView.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iysrt1r7.DiscussionRefusal?>()) {
      return (data != null ? _iysrt1r7.DiscussionRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1nsp6ib.DiscussionRefusedException?>()) {
      return (data != null
              ? _i1nsp6ib.DiscussionRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i5mmlb7v.DiscussionSummary?>()) {
      return (data != null ? _i5mmlb7v.DiscussionSummary.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ijf8cxgd.DiscussionTarget?>()) {
      return (data != null ? _ijf8cxgd.DiscussionTarget.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixby8mme.DiscussionView?>()) {
      return (data != null ? _ixby8mme.DiscussionView.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1e7dzqy.CopyReport?>()) {
      return (data != null ? _i1e7dzqy.CopyReport.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iaxdli27.ExploreEntry?>()) {
      return (data != null ? _iaxdli27.ExploreEntry.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ibl9h9o9.ExploreQuery?>()) {
      return (data != null ? _ibl9h9o9.ExploreQuery.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iknl1rxs.PublishedFileMatch?>()) {
      return (data != null ? _iknl1rxs.PublishedFileMatch.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ievpeb4f.ReleaseContent?>()) {
      return (data != null ? _ievpeb4f.ReleaseContent.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iaswq7ap.ReleaseItem?>()) {
      return (data != null ? _iaswq7ap.ReleaseItem.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i0tkr6he.ReleasePart?>()) {
      return (data != null ? _i0tkr6he.ReleasePart.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_idsmz0xa.FeedbackDecision?>()) {
      return (data != null ? _idsmz0xa.FeedbackDecision.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iqqrr7at.FeedbackMessage?>()) {
      return (data != null ? _iqqrr7at.FeedbackMessage.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_inlv2ksv.FeedbackMessageView?>()) {
      return (data != null
              ? _inlv2ksv.FeedbackMessageView.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i8yyqgue.FeedbackPerson?>()) {
      return (data != null ? _i8yyqgue.FeedbackPerson.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ihfcaz5v.FeedbackThread?>()) {
      return (data != null ? _ihfcaz5v.FeedbackThread.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_in90wtl8.FeedbackView?>()) {
      return (data != null ? _in90wtl8.FeedbackView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9fqesmy.GrammarCheck?>()) {
      return (data != null ? _i9fqesmy.GrammarCheck.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ic4rezvx.GrammarMatch?>()) {
      return (data != null ? _ic4rezvx.GrammarMatch.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i0nzmh1m.GrammarRefusal?>()) {
      return (data != null ? _i0nzmh1m.GrammarRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ixpk31s8.GrammarRefusedException?>()) {
      return (data != null
              ? _ixpk31s8.GrammarRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iskrg2g3.InstanceInfo?>()) {
      return (data != null ? _iskrg2g3.InstanceInfo.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ivt5m868.LearningPath?>()) {
      return (data != null ? _ivt5m868.LearningPath.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iy9sv3bs.LearningPathAnswer?>()) {
      return (data != null ? _iy9sv3bs.LearningPathAnswer.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_irnpk9dc.LearningPathStep?>()) {
      return (data != null ? _irnpk9dc.LearningPathStep.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i59qfu1l.LearningPathStepRevision?>()) {
      return (data != null
              ? _i59qfu1l.LearningPathStepRevision.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i9njjhyv.Note?>()) {
      return (data != null ? _i9njjhyv.Note.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i6j5dng4.NoteRevision?>()) {
      return (data != null ? _i6j5dng4.NoteRevision.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i4l20c7i.PdfReading?>()) {
      return (data != null ? _i4l20c7i.PdfReading.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iz838ro9.PdfSource?>()) {
      return (data != null ? _iz838ro9.PdfSource.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iyx9y9hq.PracticeItem?>()) {
      return (data != null ? _iyx9y9hq.PracticeItem.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iogi2ccl.PracticeItemRevision?>()) {
      return (data != null
              ? _iogi2ccl.PracticeItemRevision.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_imed3x5d.ContentKey?>()) {
      return (data != null ? _imed3x5d.ContentKey.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9o1kyhh.Publication?>()) {
      return (data != null ? _i9o1kyhh.Publication.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iofgvwaa.PublishRefusal?>()) {
      return (data != null ? _iofgvwaa.PublishRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_itdn8966.PublishRefusedException?>()) {
      return (data != null
              ? _itdn8966.PublishRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i7kd0wkp.ReleaseInfo?>()) {
      return (data != null ? _i7kd0wkp.ReleaseInfo.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_irzjbdqz.ReviewLog?>()) {
      return (data != null ? _irzjbdqz.ReviewLog.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_irnhx5e5.PersonSettings?>()) {
      return (data != null ? _irnhx5e5.PersonSettings.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ikbclmae.Studyset?>()) {
      return (data != null ? _ikbclmae.Studyset.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i6jz6nyq.CardTag?>()) {
      return (data != null ? _i6jz6nyq.CardTag.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i31v2f8r.LearningPathTag?>()) {
      return (data != null ? _i31v2f8r.LearningPathTag.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_itkfn57x.NoteTag?>()) {
      return (data != null ? _itkfn57x.NoteTag.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ie8t3ar4.Tag?>()) {
      return (data != null ? _ie8t3ar4.Tag.fromJson(data) : null) as T;
    }
    if (t == List<_isc.UuidValue>) {
      return (data as List).map((e) => deserialize<_isc.UuidValue>(e)).toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_ii4hopsr.DictionaryCredit>) {
      return (data as List)
              .map((e) => deserialize<_ii4hopsr.DictionaryCredit>(e))
              .toList()
          as T;
    }
    if (t == List<_ifltqotq.DiscussionPostView>) {
      return (data as List)
              .map((e) => deserialize<_ifltqotq.DiscussionPostView>(e))
              .toList()
          as T;
    }
    if (t == List<_iaswq7ap.ReleaseItem>) {
      return (data as List)
              .map((e) => deserialize<_iaswq7ap.ReleaseItem>(e))
              .toList()
          as T;
    }
    if (t == List<_inlv2ksv.FeedbackMessageView>) {
      return (data as List)
              .map((e) => deserialize<_inlv2ksv.FeedbackMessageView>(e))
              .toList()
          as T;
    }
    if (t == List<_ic4rezvx.GrammarMatch>) {
      return (data as List)
              .map((e) => deserialize<_ic4rezvx.GrammarMatch>(e))
              .toList()
          as T;
    }
    if (t == _isc.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_i7kd0wkp.ReleaseInfo>) {
      return (data as List)
              .map((e) => deserialize<_i7kd0wkp.ReleaseInfo>(e))
              .toList()
          as T;
    }
    if (t == _isc.getType<List<_isc.UuidValue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_isc.UuidValue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ioon5cqa.Device>) {
      return (data as List)
              .map((e) => deserialize<_ioon5cqa.Device>(e))
              .toList()
          as T;
    }
    if (t == List<_i4odgtp4.DeviceDictionaryFile>) {
      return (data as List)
              .map((e) => deserialize<_i4odgtp4.DeviceDictionaryFile>(e))
              .toList()
          as T;
    }
    if (t == List<_i0fom4tk.DictionarySource>) {
      return (data as List)
              .map((e) => deserialize<_i0fom4tk.DictionarySource>(e))
              .toList()
          as T;
    }
    if (t == List<_ibllxbdu.DictionaryHit>) {
      return (data as List)
              .map((e) => deserialize<_ibllxbdu.DictionaryHit>(e))
              .toList()
          as T;
    }
    if (t == List<_ipxemzxg.DictionaryKeyHit>) {
      return (data as List)
              .map((e) => deserialize<_ipxemzxg.DictionaryKeyHit>(e))
              .toList()
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == Map<String, String>) {
      return (data as Map).map(
        (k, v) => MapEntry(deserialize<String>(k), deserialize<String>(v)),
      ) as T;
    }
    if (t == List<_ia4utzz1.DiscussionSummary>) {
      return (data as List)
              .map((e) => deserialize<_ia4utzz1.DiscussionSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_ixtbgulh.ExploreEntry>) {
      return (data as List)
              .map((e) => deserialize<_ixtbgulh.ExploreEntry>(e))
              .toList()
          as T;
    }
    if (t == List<_iykn60do.PublishedFileMatch>) {
      return (data as List)
              .map((e) => deserialize<_iykn60do.PublishedFileMatch>(e))
              .toList()
          as T;
    }
    if (t == List<_isc.UuidValue>) {
      return (data as List).map((e) => deserialize<_isc.UuidValue>(e)).toList()
          as T;
    }
    if (t == List<_iw7ebm5j.ReleaseInfo>) {
      return (data as List)
              .map((e) => deserialize<_iw7ebm5j.ReleaseInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_icfsdxz3.CopyReport>) {
      return (data as List)
              .map((e) => deserialize<_icfsdxz3.CopyReport>(e))
              .toList()
          as T;
    }
    if (t == List<_iu9rhxob.FeedbackView>) {
      return (data as List)
              .map((e) => deserialize<_iu9rhxob.FeedbackView>(e))
              .toList()
          as T;
    }
    if (t == _isc.getType<Map<String, String>?>()) {
      return (data != null
              ? (data as Map).map(
                  (k, v) =>
                      MapEntry(deserialize<String>(k), deserialize<String>(v)),
                )
              : null)
          as T;
    }
    if (t == _isc.getType<List<_isc.UuidValue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_isc.UuidValue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == _isc.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ipb7vkxr.Asset => 'Asset',
      _it5d94hq.FileLimitExceededException => 'FileLimitExceededException',
      _iurwo9k8.FileUsage => 'FileUsage',
      _ikd6xdrt.AssistantConversation => 'AssistantConversation',
      _i5vmmfj2.AssistantTurn => 'AssistantTurn',
      _i6c5ny7n.Device => 'Device',
      _ipiw1cmx.Card => 'Card',
      _ia1q7gg2.CardBurial => 'CardBurial',
      _ipbyuef1.CardRevision => 'CardRevision',
      _i8oee73b.NotFoundException => 'NotFoundException',
      _id5akob6.Course => 'Course',
      _ia2to6gp.CourseArchived => 'CourseArchived',
      _iub2otoc.CourseFavourite => 'CourseFavourite',
      _i5bioxh9.CourseStep => 'CourseStep',
      _ipw4yqdo.CourseStepDone => 'CourseStepDone',
      _iexe4ymt.DeviceDictionaryFile => 'DeviceDictionaryFile',
      _ii4hopsr.DictionaryCredit => 'DictionaryCredit',
      _i4ipxv77.DictionaryEntry => 'DictionaryEntry',
      _ivbh47kc.DictionaryHit => 'DictionaryHit',
      _i9gd3xbn.DictionaryKey => 'DictionaryKey',
      _i6b9unou.DictionaryKeyHit => 'DictionaryKeyHit',
      _ip3xfr1w.DictionarySearchKey => 'DictionarySearchKey',
      _ie12eb65.DictionarySource => 'DictionarySource',
      _ifltqotq.DiscussionPostView => 'DiscussionPostView',
      _iysrt1r7.DiscussionRefusal => 'DiscussionRefusal',
      _i1nsp6ib.DiscussionRefusedException => 'DiscussionRefusedException',
      _i5mmlb7v.DiscussionSummary => 'DiscussionSummary',
      _ijf8cxgd.DiscussionTarget => 'DiscussionTarget',
      _ixby8mme.DiscussionView => 'DiscussionView',
      _i1e7dzqy.CopyReport => 'CopyReport',
      _iaxdli27.ExploreEntry => 'ExploreEntry',
      _ibl9h9o9.ExploreQuery => 'ExploreQuery',
      _iknl1rxs.PublishedFileMatch => 'PublishedFileMatch',
      _ievpeb4f.ReleaseContent => 'ReleaseContent',
      _iaswq7ap.ReleaseItem => 'ReleaseItem',
      _i0tkr6he.ReleasePart => 'ReleasePart',
      _idsmz0xa.FeedbackDecision => 'FeedbackDecision',
      _iqqrr7at.FeedbackMessage => 'FeedbackMessage',
      _inlv2ksv.FeedbackMessageView => 'FeedbackMessageView',
      _i8yyqgue.FeedbackPerson => 'FeedbackPerson',
      _ihfcaz5v.FeedbackThread => 'FeedbackThread',
      _in90wtl8.FeedbackView => 'FeedbackView',
      _i9fqesmy.GrammarCheck => 'GrammarCheck',
      _ic4rezvx.GrammarMatch => 'GrammarMatch',
      _i0nzmh1m.GrammarRefusal => 'GrammarRefusal',
      _ixpk31s8.GrammarRefusedException => 'GrammarRefusedException',
      _iskrg2g3.InstanceInfo => 'InstanceInfo',
      _ivt5m868.LearningPath => 'LearningPath',
      _iy9sv3bs.LearningPathAnswer => 'LearningPathAnswer',
      _irnpk9dc.LearningPathStep => 'LearningPathStep',
      _i59qfu1l.LearningPathStepRevision => 'LearningPathStepRevision',
      _i9njjhyv.Note => 'Note',
      _i6j5dng4.NoteRevision => 'NoteRevision',
      _i4l20c7i.PdfReading => 'PdfReading',
      _iz838ro9.PdfSource => 'PdfSource',
      _iyx9y9hq.PracticeItem => 'PracticeItem',
      _iogi2ccl.PracticeItemRevision => 'PracticeItemRevision',
      _imed3x5d.ContentKey => 'ContentKey',
      _i9o1kyhh.Publication => 'Publication',
      _iofgvwaa.PublishRefusal => 'PublishRefusal',
      _itdn8966.PublishRefusedException => 'PublishRefusedException',
      _i7kd0wkp.ReleaseInfo => 'ReleaseInfo',
      _irzjbdqz.ReviewLog => 'ReviewLog',
      _irnhx5e5.PersonSettings => 'PersonSettings',
      _ikbclmae.Studyset => 'Studyset',
      _i6jz6nyq.CardTag => 'CardTag',
      _i31v2f8r.LearningPathTag => 'LearningPathTag',
      _itkfn57x.NoteTag => 'NoteTag',
      _ie8t3ar4.Tag => 'Tag',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_halkyon.',
        '',
      );
    }

    switch (data) {
      case _ipb7vkxr.Asset():
        return 'Asset';
      case _it5d94hq.FileLimitExceededException():
        return 'FileLimitExceededException';
      case _iurwo9k8.FileUsage():
        return 'FileUsage';
      case _ikd6xdrt.AssistantConversation():
        return 'AssistantConversation';
      case _i5vmmfj2.AssistantTurn():
        return 'AssistantTurn';
      case _i6c5ny7n.Device():
        return 'Device';
      case _ipiw1cmx.Card():
        return 'Card';
      case _ia1q7gg2.CardBurial():
        return 'CardBurial';
      case _ipbyuef1.CardRevision():
        return 'CardRevision';
      case _i8oee73b.NotFoundException():
        return 'NotFoundException';
      case _id5akob6.Course():
        return 'Course';
      case _ia2to6gp.CourseArchived():
        return 'CourseArchived';
      case _iub2otoc.CourseFavourite():
        return 'CourseFavourite';
      case _i5bioxh9.CourseStep():
        return 'CourseStep';
      case _ipw4yqdo.CourseStepDone():
        return 'CourseStepDone';
      case _iexe4ymt.DeviceDictionaryFile():
        return 'DeviceDictionaryFile';
      case _ii4hopsr.DictionaryCredit():
        return 'DictionaryCredit';
      case _i4ipxv77.DictionaryEntry():
        return 'DictionaryEntry';
      case _ivbh47kc.DictionaryHit():
        return 'DictionaryHit';
      case _i9gd3xbn.DictionaryKey():
        return 'DictionaryKey';
      case _i6b9unou.DictionaryKeyHit():
        return 'DictionaryKeyHit';
      case _ip3xfr1w.DictionarySearchKey():
        return 'DictionarySearchKey';
      case _ie12eb65.DictionarySource():
        return 'DictionarySource';
      case _ifltqotq.DiscussionPostView():
        return 'DiscussionPostView';
      case _iysrt1r7.DiscussionRefusal():
        return 'DiscussionRefusal';
      case _i1nsp6ib.DiscussionRefusedException():
        return 'DiscussionRefusedException';
      case _i5mmlb7v.DiscussionSummary():
        return 'DiscussionSummary';
      case _ijf8cxgd.DiscussionTarget():
        return 'DiscussionTarget';
      case _ixby8mme.DiscussionView():
        return 'DiscussionView';
      case _i1e7dzqy.CopyReport():
        return 'CopyReport';
      case _iaxdli27.ExploreEntry():
        return 'ExploreEntry';
      case _ibl9h9o9.ExploreQuery():
        return 'ExploreQuery';
      case _iknl1rxs.PublishedFileMatch():
        return 'PublishedFileMatch';
      case _ievpeb4f.ReleaseContent():
        return 'ReleaseContent';
      case _iaswq7ap.ReleaseItem():
        return 'ReleaseItem';
      case _i0tkr6he.ReleasePart():
        return 'ReleasePart';
      case _idsmz0xa.FeedbackDecision():
        return 'FeedbackDecision';
      case _iqqrr7at.FeedbackMessage():
        return 'FeedbackMessage';
      case _inlv2ksv.FeedbackMessageView():
        return 'FeedbackMessageView';
      case _i8yyqgue.FeedbackPerson():
        return 'FeedbackPerson';
      case _ihfcaz5v.FeedbackThread():
        return 'FeedbackThread';
      case _in90wtl8.FeedbackView():
        return 'FeedbackView';
      case _i9fqesmy.GrammarCheck():
        return 'GrammarCheck';
      case _ic4rezvx.GrammarMatch():
        return 'GrammarMatch';
      case _i0nzmh1m.GrammarRefusal():
        return 'GrammarRefusal';
      case _ixpk31s8.GrammarRefusedException():
        return 'GrammarRefusedException';
      case _iskrg2g3.InstanceInfo():
        return 'InstanceInfo';
      case _ivt5m868.LearningPath():
        return 'LearningPath';
      case _iy9sv3bs.LearningPathAnswer():
        return 'LearningPathAnswer';
      case _irnpk9dc.LearningPathStep():
        return 'LearningPathStep';
      case _i59qfu1l.LearningPathStepRevision():
        return 'LearningPathStepRevision';
      case _i9njjhyv.Note():
        return 'Note';
      case _i6j5dng4.NoteRevision():
        return 'NoteRevision';
      case _i4l20c7i.PdfReading():
        return 'PdfReading';
      case _iz838ro9.PdfSource():
        return 'PdfSource';
      case _iyx9y9hq.PracticeItem():
        return 'PracticeItem';
      case _iogi2ccl.PracticeItemRevision():
        return 'PracticeItemRevision';
      case _imed3x5d.ContentKey():
        return 'ContentKey';
      case _i9o1kyhh.Publication():
        return 'Publication';
      case _iofgvwaa.PublishRefusal():
        return 'PublishRefusal';
      case _itdn8966.PublishRefusedException():
        return 'PublishRefusedException';
      case _i7kd0wkp.ReleaseInfo():
        return 'ReleaseInfo';
      case _irzjbdqz.ReviewLog():
        return 'ReviewLog';
      case _irnhx5e5.PersonSettings():
        return 'PersonSettings';
      case _ikbclmae.Studyset():
        return 'Studyset';
      case _i6jz6nyq.CardTag():
        return 'CardTag';
      case _i31v2f8r.LearningPathTag():
        return 'LearningPathTag';
      case _itkfn57x.NoteTag():
        return 'NoteTag';
      case _ie8t3ar4.Tag():
        return 'Tag';
    }
    className = _i4gzqx1y.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'halkyone_base.$className';
    }
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _ipulbpi2.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_offline_sync.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'Asset') {
      return deserialize<_ipb7vkxr.Asset>(data['data']);
    }
    if (dataClassName == 'FileLimitExceededException') {
      return deserialize<_it5d94hq.FileLimitExceededException>(data['data']);
    }
    if (dataClassName == 'FileUsage') {
      return deserialize<_iurwo9k8.FileUsage>(data['data']);
    }
    if (dataClassName == 'AssistantConversation') {
      return deserialize<_ikd6xdrt.AssistantConversation>(data['data']);
    }
    if (dataClassName == 'AssistantTurn') {
      return deserialize<_i5vmmfj2.AssistantTurn>(data['data']);
    }
    if (dataClassName == 'Device') {
      return deserialize<_i6c5ny7n.Device>(data['data']);
    }
    if (dataClassName == 'Card') {
      return deserialize<_ipiw1cmx.Card>(data['data']);
    }
    if (dataClassName == 'CardBurial') {
      return deserialize<_ia1q7gg2.CardBurial>(data['data']);
    }
    if (dataClassName == 'CardRevision') {
      return deserialize<_ipbyuef1.CardRevision>(data['data']);
    }
    if (dataClassName == 'NotFoundException') {
      return deserialize<_i8oee73b.NotFoundException>(data['data']);
    }
    if (dataClassName == 'Course') {
      return deserialize<_id5akob6.Course>(data['data']);
    }
    if (dataClassName == 'CourseArchived') {
      return deserialize<_ia2to6gp.CourseArchived>(data['data']);
    }
    if (dataClassName == 'CourseFavourite') {
      return deserialize<_iub2otoc.CourseFavourite>(data['data']);
    }
    if (dataClassName == 'CourseStep') {
      return deserialize<_i5bioxh9.CourseStep>(data['data']);
    }
    if (dataClassName == 'CourseStepDone') {
      return deserialize<_ipw4yqdo.CourseStepDone>(data['data']);
    }
    if (dataClassName == 'DeviceDictionaryFile') {
      return deserialize<_iexe4ymt.DeviceDictionaryFile>(data['data']);
    }
    if (dataClassName == 'DictionaryCredit') {
      return deserialize<_ii4hopsr.DictionaryCredit>(data['data']);
    }
    if (dataClassName == 'DictionaryEntry') {
      return deserialize<_i4ipxv77.DictionaryEntry>(data['data']);
    }
    if (dataClassName == 'DictionaryHit') {
      return deserialize<_ivbh47kc.DictionaryHit>(data['data']);
    }
    if (dataClassName == 'DictionaryKey') {
      return deserialize<_i9gd3xbn.DictionaryKey>(data['data']);
    }
    if (dataClassName == 'DictionaryKeyHit') {
      return deserialize<_i6b9unou.DictionaryKeyHit>(data['data']);
    }
    if (dataClassName == 'DictionarySearchKey') {
      return deserialize<_ip3xfr1w.DictionarySearchKey>(data['data']);
    }
    if (dataClassName == 'DictionarySource') {
      return deserialize<_ie12eb65.DictionarySource>(data['data']);
    }
    if (dataClassName == 'DiscussionPostView') {
      return deserialize<_ifltqotq.DiscussionPostView>(data['data']);
    }
    if (dataClassName == 'DiscussionRefusal') {
      return deserialize<_iysrt1r7.DiscussionRefusal>(data['data']);
    }
    if (dataClassName == 'DiscussionRefusedException') {
      return deserialize<_i1nsp6ib.DiscussionRefusedException>(data['data']);
    }
    if (dataClassName == 'DiscussionSummary') {
      return deserialize<_i5mmlb7v.DiscussionSummary>(data['data']);
    }
    if (dataClassName == 'DiscussionTarget') {
      return deserialize<_ijf8cxgd.DiscussionTarget>(data['data']);
    }
    if (dataClassName == 'DiscussionView') {
      return deserialize<_ixby8mme.DiscussionView>(data['data']);
    }
    if (dataClassName == 'CopyReport') {
      return deserialize<_i1e7dzqy.CopyReport>(data['data']);
    }
    if (dataClassName == 'ExploreEntry') {
      return deserialize<_iaxdli27.ExploreEntry>(data['data']);
    }
    if (dataClassName == 'ExploreQuery') {
      return deserialize<_ibl9h9o9.ExploreQuery>(data['data']);
    }
    if (dataClassName == 'PublishedFileMatch') {
      return deserialize<_iknl1rxs.PublishedFileMatch>(data['data']);
    }
    if (dataClassName == 'ReleaseContent') {
      return deserialize<_ievpeb4f.ReleaseContent>(data['data']);
    }
    if (dataClassName == 'ReleaseItem') {
      return deserialize<_iaswq7ap.ReleaseItem>(data['data']);
    }
    if (dataClassName == 'ReleasePart') {
      return deserialize<_i0tkr6he.ReleasePart>(data['data']);
    }
    if (dataClassName == 'FeedbackDecision') {
      return deserialize<_idsmz0xa.FeedbackDecision>(data['data']);
    }
    if (dataClassName == 'FeedbackMessage') {
      return deserialize<_iqqrr7at.FeedbackMessage>(data['data']);
    }
    if (dataClassName == 'FeedbackMessageView') {
      return deserialize<_inlv2ksv.FeedbackMessageView>(data['data']);
    }
    if (dataClassName == 'FeedbackPerson') {
      return deserialize<_i8yyqgue.FeedbackPerson>(data['data']);
    }
    if (dataClassName == 'FeedbackThread') {
      return deserialize<_ihfcaz5v.FeedbackThread>(data['data']);
    }
    if (dataClassName == 'FeedbackView') {
      return deserialize<_in90wtl8.FeedbackView>(data['data']);
    }
    if (dataClassName == 'GrammarCheck') {
      return deserialize<_i9fqesmy.GrammarCheck>(data['data']);
    }
    if (dataClassName == 'GrammarMatch') {
      return deserialize<_ic4rezvx.GrammarMatch>(data['data']);
    }
    if (dataClassName == 'GrammarRefusal') {
      return deserialize<_i0nzmh1m.GrammarRefusal>(data['data']);
    }
    if (dataClassName == 'GrammarRefusedException') {
      return deserialize<_ixpk31s8.GrammarRefusedException>(data['data']);
    }
    if (dataClassName == 'InstanceInfo') {
      return deserialize<_iskrg2g3.InstanceInfo>(data['data']);
    }
    if (dataClassName == 'LearningPath') {
      return deserialize<_ivt5m868.LearningPath>(data['data']);
    }
    if (dataClassName == 'LearningPathAnswer') {
      return deserialize<_iy9sv3bs.LearningPathAnswer>(data['data']);
    }
    if (dataClassName == 'LearningPathStep') {
      return deserialize<_irnpk9dc.LearningPathStep>(data['data']);
    }
    if (dataClassName == 'LearningPathStepRevision') {
      return deserialize<_i59qfu1l.LearningPathStepRevision>(data['data']);
    }
    if (dataClassName == 'Note') {
      return deserialize<_i9njjhyv.Note>(data['data']);
    }
    if (dataClassName == 'NoteRevision') {
      return deserialize<_i6j5dng4.NoteRevision>(data['data']);
    }
    if (dataClassName == 'PdfReading') {
      return deserialize<_i4l20c7i.PdfReading>(data['data']);
    }
    if (dataClassName == 'PdfSource') {
      return deserialize<_iz838ro9.PdfSource>(data['data']);
    }
    if (dataClassName == 'PracticeItem') {
      return deserialize<_iyx9y9hq.PracticeItem>(data['data']);
    }
    if (dataClassName == 'PracticeItemRevision') {
      return deserialize<_iogi2ccl.PracticeItemRevision>(data['data']);
    }
    if (dataClassName == 'ContentKey') {
      return deserialize<_imed3x5d.ContentKey>(data['data']);
    }
    if (dataClassName == 'Publication') {
      return deserialize<_i9o1kyhh.Publication>(data['data']);
    }
    if (dataClassName == 'PublishRefusal') {
      return deserialize<_iofgvwaa.PublishRefusal>(data['data']);
    }
    if (dataClassName == 'PublishRefusedException') {
      return deserialize<_itdn8966.PublishRefusedException>(data['data']);
    }
    if (dataClassName == 'ReleaseInfo') {
      return deserialize<_i7kd0wkp.ReleaseInfo>(data['data']);
    }
    if (dataClassName == 'ReviewLog') {
      return deserialize<_irzjbdqz.ReviewLog>(data['data']);
    }
    if (dataClassName == 'PersonSettings') {
      return deserialize<_irnhx5e5.PersonSettings>(data['data']);
    }
    if (dataClassName == 'Studyset') {
      return deserialize<_ikbclmae.Studyset>(data['data']);
    }
    if (dataClassName == 'CardTag') {
      return deserialize<_i6jz6nyq.CardTag>(data['data']);
    }
    if (dataClassName == 'LearningPathTag') {
      return deserialize<_i31v2f8r.LearningPathTag>(data['data']);
    }
    if (dataClassName == 'NoteTag') {
      return deserialize<_itkfn57x.NoteTag>(data['data']);
    }
    if (dataClassName == 'Tag') {
      return deserialize<_ie8t3ar4.Tag>(data['data']);
    }
    if (dataClassName.startsWith('halkyone_base.')) {
      return _i4gzqx1y.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(14),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_offline_sync.')) {
      return _ipulbpi2.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(23),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _i4gzqx1y.Protocol().registerHostProtocol('halkyone_halkyon', this);
    _iaic.Protocol().registerHostProtocol('halkyone_halkyon', this);
    _ipulbpi2.Protocol().registerHostProtocol('halkyone_halkyon', this);
    _iacc.Protocol().registerHostProtocol('halkyone_halkyon', this);
  }

  @override
  _isd.Table? getTableForType(Type t) {
    {
      var protocol = _i4gzqx1y.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    {
      var protocol = _iaic.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    {
      var protocol = _ipulbpi2.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    {
      var protocol = _iacc.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _ipb7vkxr.Asset:
        return _ipb7vkxr.Asset.t;
      case _ikd6xdrt.AssistantConversation:
        return _ikd6xdrt.AssistantConversation.t;
      case _i5vmmfj2.AssistantTurn:
        return _i5vmmfj2.AssistantTurn.t;
      case _ipiw1cmx.Card:
        return _ipiw1cmx.Card.t;
      case _ia1q7gg2.CardBurial:
        return _ia1q7gg2.CardBurial.t;
      case _ipbyuef1.CardRevision:
        return _ipbyuef1.CardRevision.t;
      case _id5akob6.Course:
        return _id5akob6.Course.t;
      case _ia2to6gp.CourseArchived:
        return _ia2to6gp.CourseArchived.t;
      case _iub2otoc.CourseFavourite:
        return _iub2otoc.CourseFavourite.t;
      case _i5bioxh9.CourseStep:
        return _i5bioxh9.CourseStep.t;
      case _ipw4yqdo.CourseStepDone:
        return _ipw4yqdo.CourseStepDone.t;
      case _idsmz0xa.FeedbackDecision:
        return _idsmz0xa.FeedbackDecision.t;
      case _iqqrr7at.FeedbackMessage:
        return _iqqrr7at.FeedbackMessage.t;
      case _ihfcaz5v.FeedbackThread:
        return _ihfcaz5v.FeedbackThread.t;
      case _ivt5m868.LearningPath:
        return _ivt5m868.LearningPath.t;
      case _iy9sv3bs.LearningPathAnswer:
        return _iy9sv3bs.LearningPathAnswer.t;
      case _irnpk9dc.LearningPathStep:
        return _irnpk9dc.LearningPathStep.t;
      case _i59qfu1l.LearningPathStepRevision:
        return _i59qfu1l.LearningPathStepRevision.t;
      case _i9njjhyv.Note:
        return _i9njjhyv.Note.t;
      case _i6j5dng4.NoteRevision:
        return _i6j5dng4.NoteRevision.t;
      case _i4l20c7i.PdfReading:
        return _i4l20c7i.PdfReading.t;
      case _iz838ro9.PdfSource:
        return _iz838ro9.PdfSource.t;
      case _iyx9y9hq.PracticeItem:
        return _iyx9y9hq.PracticeItem.t;
      case _iogi2ccl.PracticeItemRevision:
        return _iogi2ccl.PracticeItemRevision.t;
      case _imed3x5d.ContentKey:
        return _imed3x5d.ContentKey.t;
      case _irzjbdqz.ReviewLog:
        return _irzjbdqz.ReviewLog.t;
      case _irnhx5e5.PersonSettings:
        return _irnhx5e5.PersonSettings.t;
      case _ikbclmae.Studyset:
        return _ikbclmae.Studyset.t;
      case _i6jz6nyq.CardTag:
        return _i6jz6nyq.CardTag.t;
      case _i31v2f8r.LearningPathTag:
        return _i31v2f8r.LearningPathTag.t;
      case _itkfn57x.NoteTag:
        return _itkfn57x.NoteTag.t;
      case _ie8t3ar4.Tag:
        return _ie8t3ar4.Tag.t;
    }
    return null;
  }

  @override
  List<_isd.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isd.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_halkyon';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _i4gzqx1y.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _ipulbpi2.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
