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
import 'package:halkyone_base_server/halkyone_base_server.dart' as _ix7z5lt9;
import 'package:halkyone_halkyon_server/src/generated/auth/device.dart'
    as _ic2echv1;
import 'package:halkyone_halkyon_server/src/generated/dictionary/device_dictionary_file.dart'
    as _ist77yvb;
import 'package:halkyone_halkyon_server/src/generated/dictionary/dictionary_hit.dart'
    as _irqbn1r5;
import 'package:halkyone_halkyon_server/src/generated/dictionary/dictionary_key_hit.dart'
    as _itex65zf;
import 'package:halkyone_halkyon_server/src/generated/dictionary/dictionary_source.dart'
    as _ihi0pb46;
import 'package:halkyone_halkyon_server/src/generated/discussion/discussion_summary.dart'
    as _ifve4etu;
import 'package:halkyone_halkyon_server/src/generated/explore/copy_report.dart'
    as _igcr7hxr;
import 'package:halkyone_halkyon_server/src/generated/explore/explore_entry.dart'
    as _i7bfuvnb;
import 'package:halkyone_halkyon_server/src/generated/explore/published_file_match.dart'
    as _iet8lw0q;
import 'package:halkyone_halkyon_server/src/generated/feedback/feedback_view.dart'
    as _ioiu4wfw;
import 'package:halkyone_halkyon_server/src/generated/publish/release_info.dart'
    as _irdjtbu6;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart'
    as _izehhkf5;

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
import 'discussion/discussion_post.dart' as _ig6tsv8f;
import 'discussion/discussion_post_view.dart' as _ifltqotq;
import 'discussion/discussion_refusal.dart' as _iysrt1r7;
import 'discussion/discussion_refused_exception.dart' as _i1nsp6ib;
import 'discussion/discussion_seen.dart' as _iui8gn57;
import 'discussion/discussion_summary.dart' as _i5mmlb7v;
import 'discussion/discussion_target.dart' as _ijf8cxgd;
import 'discussion/discussion_view.dart' as _ixby8mme;
import 'explore/copy_report.dart' as _i1e7dzqy;
import 'explore/counted_learner.dart' as _iyckmb26;
import 'explore/explore_entry.dart' as _iaxdli27;
import 'explore/explore_query.dart' as _ibl9h9o9;
import 'explore/learning_copy.dart' as _ip8uabek;
import 'explore/published_file_match.dart' as _iknl1rxs;
import 'explore/release_content.dart' as _ievpeb4f;
import 'explore/release_item.dart' as _iaswq7ap;
import 'explore/release_part.dart' as _i0tkr6he;
import 'feedback/feedback_block.dart' as _is663hjt;
import 'feedback/feedback_decision.dart' as _idsmz0xa;
import 'feedback/feedback_message.dart' as _iqqrr7at;
import 'feedback/feedback_message_view.dart' as _inlv2ksv;
import 'feedback/feedback_person.dart' as _i8yyqgue;
import 'feedback/feedback_seen.dart' as _izm0nigq;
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
import 'publish/published_file.dart' as _imlpm86k;
import 'publish/published_studyset.dart' as _irp51t0o;
import 'publish/release_info.dart' as _i7kd0wkp;
import 'publish/release_tag.dart' as _inx8y8hg;
import 'publish/studyset_release.dart' as _i6qpha3x;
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
export 'discussion/discussion_post.dart';
export 'discussion/discussion_post_view.dart';
export 'discussion/discussion_refusal.dart';
export 'discussion/discussion_refused_exception.dart';
export 'discussion/discussion_seen.dart';
export 'discussion/discussion_summary.dart';
export 'discussion/discussion_target.dart';
export 'discussion/discussion_view.dart';
export 'explore/copy_report.dart';
export 'explore/counted_learner.dart';
export 'explore/explore_entry.dart';
export 'explore/explore_query.dart';
export 'explore/learning_copy.dart';
export 'explore/published_file_match.dart';
export 'explore/release_content.dart';
export 'explore/release_item.dart';
export 'explore/release_part.dart';
export 'feedback/feedback_block.dart';
export 'feedback/feedback_decision.dart';
export 'feedback/feedback_message.dart';
export 'feedback/feedback_message_view.dart';
export 'feedback/feedback_person.dart';
export 'feedback/feedback_seen.dart';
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
export 'publish/published_file.dart';
export 'publish/published_studyset.dart';
export 'publish/release_info.dart';
export 'publish/release_tag.dart';
export 'publish/studyset_release.dart';
export 'review/review_log.dart';
export 'settings/person_settings.dart';
export 'studyset/studyset.dart';
export 'tag/card_tag.dart';
export 'tag/learning_path_tag.dart';
export 'tag/note_tag.dart';
export 'tag/tag.dart';
export 'sync_tables.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_ipb7vkxr.Asset>,
          _is.getType<_it5d94hq.FileLimitExceededException>,
          _is.getType<_iurwo9k8.FileUsage>,
          _is.getType<_ikd6xdrt.AssistantConversation>,
          _is.getType<_i5vmmfj2.AssistantTurn>,
          _is.getType<_i6c5ny7n.Device>,
          _is.getType<_ipiw1cmx.Card>,
          _is.getType<_ia1q7gg2.CardBurial>,
          _is.getType<_ipbyuef1.CardRevision>,
          _is.getType<_i8oee73b.NotFoundException>,
          _is.getType<_id5akob6.Course>,
          _is.getType<_ia2to6gp.CourseArchived>,
          _is.getType<_iub2otoc.CourseFavourite>,
          _is.getType<_i5bioxh9.CourseStep>,
          _is.getType<_ipw4yqdo.CourseStepDone>,
          _is.getType<_iexe4ymt.DeviceDictionaryFile>,
          _is.getType<_ii4hopsr.DictionaryCredit>,
          _is.getType<_i4ipxv77.DictionaryEntry>,
          _is.getType<_ivbh47kc.DictionaryHit>,
          _is.getType<_i9gd3xbn.DictionaryKey>,
          _is.getType<_i6b9unou.DictionaryKeyHit>,
          _is.getType<_ip3xfr1w.DictionarySearchKey>,
          _is.getType<_ie12eb65.DictionarySource>,
          _is.getType<_ig6tsv8f.DiscussionPost>,
          _is.getType<_ifltqotq.DiscussionPostView>,
          _is.getType<_iysrt1r7.DiscussionRefusal>,
          _is.getType<_i1nsp6ib.DiscussionRefusedException>,
          _is.getType<_iui8gn57.DiscussionSeen>,
          _is.getType<_i5mmlb7v.DiscussionSummary>,
          _is.getType<_ijf8cxgd.DiscussionTarget>,
          _is.getType<_ixby8mme.DiscussionView>,
          _is.getType<_i1e7dzqy.CopyReport>,
          _is.getType<_iyckmb26.CountedLearner>,
          _is.getType<_iaxdli27.ExploreEntry>,
          _is.getType<_ibl9h9o9.ExploreQuery>,
          _is.getType<_ip8uabek.LearningCopy>,
          _is.getType<_iknl1rxs.PublishedFileMatch>,
          _is.getType<_ievpeb4f.ReleaseContent>,
          _is.getType<_iaswq7ap.ReleaseItem>,
          _is.getType<_i0tkr6he.ReleasePart>,
          _is.getType<_is663hjt.FeedbackBlock>,
          _is.getType<_idsmz0xa.FeedbackDecision>,
          _is.getType<_iqqrr7at.FeedbackMessage>,
          _is.getType<_inlv2ksv.FeedbackMessageView>,
          _is.getType<_i8yyqgue.FeedbackPerson>,
          _is.getType<_izm0nigq.FeedbackSeen>,
          _is.getType<_ihfcaz5v.FeedbackThread>,
          _is.getType<_in90wtl8.FeedbackView>,
          _is.getType<_i9fqesmy.GrammarCheck>,
          _is.getType<_ic4rezvx.GrammarMatch>,
          _is.getType<_i0nzmh1m.GrammarRefusal>,
          _is.getType<_ixpk31s8.GrammarRefusedException>,
          _is.getType<_iskrg2g3.InstanceInfo>,
          _is.getType<_ivt5m868.LearningPath>,
          _is.getType<_iy9sv3bs.LearningPathAnswer>,
          _is.getType<_irnpk9dc.LearningPathStep>,
          _is.getType<_i59qfu1l.LearningPathStepRevision>,
          _is.getType<_i9njjhyv.Note>,
          _is.getType<_i6j5dng4.NoteRevision>,
          _is.getType<_i4l20c7i.PdfReading>,
          _is.getType<_iz838ro9.PdfSource>,
          _is.getType<_iyx9y9hq.PracticeItem>,
          _is.getType<_iogi2ccl.PracticeItemRevision>,
          _is.getType<_imed3x5d.ContentKey>,
          _is.getType<_i9o1kyhh.Publication>,
          _is.getType<_iofgvwaa.PublishRefusal>,
          _is.getType<_itdn8966.PublishRefusedException>,
          _is.getType<_imlpm86k.PublishedFile>,
          _is.getType<_irp51t0o.PublishedStudyset>,
          _is.getType<_i7kd0wkp.ReleaseInfo>,
          _is.getType<_inx8y8hg.ReleaseTag>,
          _is.getType<_i6qpha3x.StudysetRelease>,
          _is.getType<_irzjbdqz.ReviewLog>,
          _is.getType<_irnhx5e5.PersonSettings>,
          _is.getType<_ikbclmae.Studyset>,
          _is.getType<_i6jz6nyq.CardTag>,
          _is.getType<_i31v2f8r.LearningPathTag>,
          _is.getType<_itkfn57x.NoteTag>,
          _is.getType<_ie8t3ar4.Tag>,
          _is.getType<_ipb7vkxr.Asset?>,
          _is.getType<_it5d94hq.FileLimitExceededException?>,
          _is.getType<_iurwo9k8.FileUsage?>,
          _is.getType<_ikd6xdrt.AssistantConversation?>,
          _is.getType<_i5vmmfj2.AssistantTurn?>,
          _is.getType<_i6c5ny7n.Device?>,
          _is.getType<_ipiw1cmx.Card?>,
          _is.getType<_ia1q7gg2.CardBurial?>,
          _is.getType<_ipbyuef1.CardRevision?>,
          _is.getType<_i8oee73b.NotFoundException?>,
          _is.getType<_id5akob6.Course?>,
          _is.getType<_ia2to6gp.CourseArchived?>,
          _is.getType<_iub2otoc.CourseFavourite?>,
          _is.getType<_i5bioxh9.CourseStep?>,
          _is.getType<_ipw4yqdo.CourseStepDone?>,
          _is.getType<_iexe4ymt.DeviceDictionaryFile?>,
          _is.getType<_ii4hopsr.DictionaryCredit?>,
          _is.getType<_i4ipxv77.DictionaryEntry?>,
          _is.getType<_ivbh47kc.DictionaryHit?>,
          _is.getType<_i9gd3xbn.DictionaryKey?>,
          _is.getType<_i6b9unou.DictionaryKeyHit?>,
          _is.getType<_ip3xfr1w.DictionarySearchKey?>,
          _is.getType<_ie12eb65.DictionarySource?>,
          _is.getType<_ig6tsv8f.DiscussionPost?>,
          _is.getType<_ifltqotq.DiscussionPostView?>,
          _is.getType<_iysrt1r7.DiscussionRefusal?>,
          _is.getType<_i1nsp6ib.DiscussionRefusedException?>,
          _is.getType<_iui8gn57.DiscussionSeen?>,
          _is.getType<_i5mmlb7v.DiscussionSummary?>,
          _is.getType<_ijf8cxgd.DiscussionTarget?>,
          _is.getType<_ixby8mme.DiscussionView?>,
          _is.getType<_i1e7dzqy.CopyReport?>,
          _is.getType<_iyckmb26.CountedLearner?>,
          _is.getType<_iaxdli27.ExploreEntry?>,
          _is.getType<_ibl9h9o9.ExploreQuery?>,
          _is.getType<_ip8uabek.LearningCopy?>,
          _is.getType<_iknl1rxs.PublishedFileMatch?>,
          _is.getType<_ievpeb4f.ReleaseContent?>,
          _is.getType<_iaswq7ap.ReleaseItem?>,
          _is.getType<_i0tkr6he.ReleasePart?>,
          _is.getType<_is663hjt.FeedbackBlock?>,
          _is.getType<_idsmz0xa.FeedbackDecision?>,
          _is.getType<_iqqrr7at.FeedbackMessage?>,
          _is.getType<_inlv2ksv.FeedbackMessageView?>,
          _is.getType<_i8yyqgue.FeedbackPerson?>,
          _is.getType<_izm0nigq.FeedbackSeen?>,
          _is.getType<_ihfcaz5v.FeedbackThread?>,
          _is.getType<_in90wtl8.FeedbackView?>,
          _is.getType<_i9fqesmy.GrammarCheck?>,
          _is.getType<_ic4rezvx.GrammarMatch?>,
          _is.getType<_i0nzmh1m.GrammarRefusal?>,
          _is.getType<_ixpk31s8.GrammarRefusedException?>,
          _is.getType<_iskrg2g3.InstanceInfo?>,
          _is.getType<_ivt5m868.LearningPath?>,
          _is.getType<_iy9sv3bs.LearningPathAnswer?>,
          _is.getType<_irnpk9dc.LearningPathStep?>,
          _is.getType<_i59qfu1l.LearningPathStepRevision?>,
          _is.getType<_i9njjhyv.Note?>,
          _is.getType<_i6j5dng4.NoteRevision?>,
          _is.getType<_i4l20c7i.PdfReading?>,
          _is.getType<_iz838ro9.PdfSource?>,
          _is.getType<_iyx9y9hq.PracticeItem?>,
          _is.getType<_iogi2ccl.PracticeItemRevision?>,
          _is.getType<_imed3x5d.ContentKey?>,
          _is.getType<_i9o1kyhh.Publication?>,
          _is.getType<_iofgvwaa.PublishRefusal?>,
          _is.getType<_itdn8966.PublishRefusedException?>,
          _is.getType<_imlpm86k.PublishedFile?>,
          _is.getType<_irp51t0o.PublishedStudyset?>,
          _is.getType<_i7kd0wkp.ReleaseInfo?>,
          _is.getType<_inx8y8hg.ReleaseTag?>,
          _is.getType<_i6qpha3x.StudysetRelease?>,
          _is.getType<_irzjbdqz.ReviewLog?>,
          _is.getType<_irnhx5e5.PersonSettings?>,
          _is.getType<_ikbclmae.Studyset?>,
          _is.getType<_i6jz6nyq.CardTag?>,
          _is.getType<_i31v2f8r.LearningPathTag?>,
          _is.getType<_itkfn57x.NoteTag?>,
          _is.getType<_ie8t3ar4.Tag?>,
          _is.getType<List<_is.UuidValue>>,
          _is.getType<List<String>>,
          _is.getType<List<_ii4hopsr.DictionaryCredit>>,
          _is.getType<List<_ifltqotq.DiscussionPostView>>,
          _is.getType<List<_iaswq7ap.ReleaseItem>>,
          _is.getType<List<_inlv2ksv.FeedbackMessageView>>,
          _is.getType<List<_ic4rezvx.GrammarMatch>>,
          _is.getType<List<String>?>,
          _is.getType<List<_i7kd0wkp.ReleaseInfo>>,
          _is.getType<List<_is.UuidValue>?>,
          _is.getType<List<_ic2echv1.Device>>,
          _is.getType<List<_ist77yvb.DeviceDictionaryFile>>,
          _is.getType<List<_ihi0pb46.DictionarySource>>,
          _is.getType<List<_irqbn1r5.DictionaryHit>>,
          _is.getType<List<_itex65zf.DictionaryKeyHit>>,
          _is.getType<List<String>>,
          _is.getType<Map<String, String>>,
          _is.getType<List<_ifve4etu.DiscussionSummary>>,
          _is.getType<List<_i7bfuvnb.ExploreEntry>>,
          _is.getType<List<_iet8lw0q.PublishedFileMatch>>,
          _is.getType<List<_is.UuidValue>>,
          _is.getType<List<_irdjtbu6.ReleaseInfo>>,
          _is.getType<List<_igcr7hxr.CopyReport>>,
          _is.getType<List<_ioiu4wfw.FeedbackView>>,
          _is.getType<Map<String, String>?>,
          _is.getType<List<_is.UuidValue>?>,
          _is.getType<List<String>?>,
        ],
        modules: const [
          _ix7z5lt9.Protocol.new,
          _iais.Protocol.new,
          _izehhkf5.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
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
          'DiscussionPost',
          'DiscussionPostView',
          'DiscussionRefusal',
          'DiscussionRefusedException',
          'DiscussionSeen',
          'DiscussionSummary',
          'DiscussionTarget',
          'DiscussionView',
          'CopyReport',
          'CountedLearner',
          'ExploreEntry',
          'ExploreQuery',
          'LearningCopy',
          'PublishedFileMatch',
          'ReleaseContent',
          'ReleaseItem',
          'ReleasePart',
          'FeedbackBlock',
          'FeedbackDecision',
          'FeedbackMessage',
          'FeedbackMessageView',
          'FeedbackPerson',
          'FeedbackSeen',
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
          'PublishedFile',
          'PublishedStudyset',
          'ReleaseInfo',
          'ReleaseTag',
          'StudysetRelease',
          'ReviewLog',
          'PersonSettings',
          'Studyset',
          'CardTag',
          'LearningPathTag',
          'NoteTag',
          'Tag',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._ix7z5lt9.Protocol().getOwnTableDefinitions(),
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._izehhkf5.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'asset',
      dartName: 'Asset',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'sha256',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'mimeType',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'byteSize',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'asset_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'asset_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'asset_hash_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'assistant_conversation',
      dartName: 'AssistantConversation',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'assistant_conversation_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'assistant_conversation_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'assistant_turn',
      dartName: 'AssistantTurn',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'conversationId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'assistant_turn_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'assistant_turn_fk_1',
          columns: ['conversationId'],
          referenceTable: 'assistant_conversation',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'assistant_turn_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'assistant_turn_conversation_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'card',
      dartName: 'Card',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'card_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'card_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'card_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'card_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'card_burial',
      dartName: 'CardBurial',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'cardId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'buriedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'card_burial_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'card_burial_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'card_burial_card_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'card_revision',
      dartName: 'CardRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'cardId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'parents',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isp.ColumnDefinition(
          name: 'authorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'reportId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'card_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'card_revision_fk_1',
          columns: ['cardId'],
          referenceTable: 'card',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'card_revision_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'card_revision_card_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'card_tag',
      dartName: 'CardTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'cardId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'tagId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'card_tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'card_tag_fk_1',
          columns: ['tagId'],
          referenceTable: 'tag',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'card_tag_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'card_tag_card_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'cardId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'card_tag_tag_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'content_key',
      dartName: 'ContentKey',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'dataKeyId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'sealedKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'content_key_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'content_key_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'counted_learner',
      dartName: 'CountedLearner',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'since',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'counted_learner_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'course',
      dartName: 'Course',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'course_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'course_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'course_archived',
      dartName: 'CourseArchived',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'courseId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'archivedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'course_archived_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'course_archived_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'course_archived_course_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'course_favourite',
      dartName: 'CourseFavourite',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'courseId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'starredAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'course_favourite_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'course_favourite_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'course_favourite_course_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'course_step',
      dartName: 'CourseStep',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'courseId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'course_step_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'course_step_fk_1',
          columns: ['courseId'],
          referenceTable: 'course',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'course_step_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'course_step_course_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'courseId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'course_step_done',
      dartName: 'CourseStepDone',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'stepId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'day',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'course_step_done_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'course_step_done_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'course_step_done_step_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'dictionary_entry',
      dartName: 'DictionaryEntry',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'source',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'language',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'glossLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'headword',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'reading',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'rank',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'labels',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'searchKeys',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'looseKeys',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'entry',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'\'',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'dictionary_entry_source_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'source',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'glossLanguage',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sourceId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'dictionary_entry_rank_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'source',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'glossLanguage',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'rank',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'dictionary_key',
      dartName: 'DictionaryKey',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'source',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'glossLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'rank',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'dictionary_key_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'source',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'glossLanguage',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'key',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'dictionary_search_key',
      dartName: 'DictionarySearchKey',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'source',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'glossLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'key',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'loose',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'start1',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'start2',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'start3',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sourceId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'rank',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'dictionary_search_key_start_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'source',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'glossLanguage',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'start1',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'start2',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'start3',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'dictionary_source',
      dartName: 'DictionarySource',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'source',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sourceVersion',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'words\'',
        ),
        _isp.ColumnDefinition(
          name: 'language',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'glossLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'license',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'credits',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<protocol:DictionaryCredit>',
        ),
        _isp.ColumnDefinition(
          name: 'entryCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'fileName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'fileHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'loadedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'dictionary_source_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'source',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'glossLanguage',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'discussion_post',
      dartName: 'DiscussionPost',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'publishedStudysetId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'questionId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'parentId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'targetKind',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'targetItem',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'targetVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'topics',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'body',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'editedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'activeAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'hiddenAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'acceptedAnswerId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'acceptedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'discussion_post_fk_0',
          columns: ['publishedStudysetId'],
          referenceTable: 'published_studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'discussion_post_fk_1',
          columns: ['questionId'],
          referenceTable: 'discussion_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'discussion_post_fk_2',
          columns: ['parentId'],
          referenceTable: 'discussion_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'discussion_post_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'publishedStudysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'discussion_post_question_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'questionId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'discussion_post_writer_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'discussion_seen',
      dartName: 'DiscussionSeen',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'questionId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'seenAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'discussion_seen_fk_0',
          columns: ['questionId'],
          referenceTable: 'discussion_post',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'discussion_seen_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'questionId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'feedback_block',
      dartName: 'FeedbackBlock',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'blockedId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'feedback_block_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authorId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'blockedId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'feedback_decision',
      dartName: 'FeedbackDecision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'threadId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'decision',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'feedback_decision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'feedback_decision_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'feedback_decision_thread_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'feedback_message',
      dartName: 'FeedbackMessage',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'threadId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'feedback_message_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'feedback_message_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'feedback_message_thread_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'feedback_seen',
      dartName: 'FeedbackSeen',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'threadId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'seenAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'feedback_seen_pair_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'threadId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'feedback_thread',
      dartName: 'FeedbackThread',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'publicationId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'feedback_thread_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'feedback_thread_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'feedback_thread_publication_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'learning_copy',
      dartName: 'LearningCopy',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'publicationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'learning_copy_person_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'learning_path',
      dartName: 'LearningPath',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'learning_path_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'learning_path_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'learning_path_answer',
      dartName: 'LearningPathAnswer',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'stepId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'answeredAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'outcome',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'answer',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_answer_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'learning_path_answer_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'learning_path_answer_step_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'stepId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'learning_path_step',
      dartName: 'LearningPathStep',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'pathId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_step_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_step_fk_1',
          columns: ['pathId'],
          referenceTable: 'learning_path',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'learning_path_step_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'learning_path_step_path_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'pathId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'learning_path_step_revision',
      dartName: 'LearningPathStepRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'stepId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'parents',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isp.ColumnDefinition(
          name: 'authorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'reportId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_step_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_step_revision_fk_1',
          columns: ['stepId'],
          referenceTable: 'learning_path_step',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'learning_path_step_revision_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'learning_path_step_revision_step_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'learning_path_tag',
      dartName: 'LearningPathTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'pathId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'tagId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'learning_path_tag_fk_1',
          columns: ['tagId'],
          referenceTable: 'tag',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'learning_path_tag_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'learning_path_tag_path_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'pathId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'learning_path_tag_tag_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'note',
      dartName: 'Note',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'note_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'note_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'note_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'note_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'note_revision',
      dartName: 'NoteRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'noteId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'parents',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isp.ColumnDefinition(
          name: 'authorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'reportId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'note_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'note_revision_fk_1',
          columns: ['noteId'],
          referenceTable: 'note',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'note_revision_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'note_revision_note_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'note_tag',
      dartName: 'NoteTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'noteId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'tagId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'note_tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'note_tag_fk_1',
          columns: ['tagId'],
          referenceTable: 'tag',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'note_tag_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'note_tag_note_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'noteId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'note_tag_tag_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'pdf_reading',
      dartName: 'PdfReading',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'pdfSourceId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'readAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'page',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'pdf_reading_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'pdf_reading_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'pdf_reading_source_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'pdfSourceId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'pdf_source',
      dartName: 'PdfSource',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'a0\'',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'pdf_source_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'pdf_source_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'pdf_source_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'pdf_source_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'person_settings',
      dartName: 'PersonSettings',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'person_settings_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'person_settings_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'practice_item',
      dartName: 'PracticeItem',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'kind',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'environmentId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'practice_item_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'practice_item_fk_1',
          columns: ['studysetId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'practice_item_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'practice_item_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'kind',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'practice_item_revision',
      dartName: 'PracticeItemRevision',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'itemId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'parents',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<UuidValue>',
        ),
        _isp.ColumnDefinition(
          name: 'authorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'practice_item_revision_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'practice_item_revision_fk_1',
          columns: ['itemId'],
          referenceTable: 'practice_item',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'practice_item_revision_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'practice_item_revision_item_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'published_file',
      dartName: 'PublishedFile',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'publishedStudysetId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'sha256',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'prefix',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'published_file_fk_0',
          columns: ['publishedStudysetId'],
          referenceTable: 'published_studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'published_file_prefix_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'prefix',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'published_file_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'publishedStudysetId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'published_studyset',
      dartName: 'PublishedStudyset',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'publicId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'studysetId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'slug',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'withdrawnAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'learners',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'published_studyset_public_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'publicId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'published_studyset_studyset_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'studysetId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'published_studyset_slug_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'slug',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'release_tag',
      dartName: 'ReleaseTag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'publishedStudysetId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'nameKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'release_tag_fk_0',
          columns: ['publishedStudysetId'],
          referenceTable: 'published_studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'release_tag_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'publishedStudysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'nameKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'review_log',
      dartName: 'ReviewLog',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'cardId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'rating',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'reviewedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'durationMs',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'mode',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'review\'',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'review_log_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'review_log_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'review_log_card_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'cardId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'studyset',
      dartName: 'Studyset',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'parentId',
          columnType: _isp.ColumnType.uuid,
          isNullable: true,
          dartType: 'UuidValue?',
        ),
        _isp.ColumnDefinition(
          name: 'position',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'a0\'',
        ),
        _isp.ColumnDefinition(
          name: 'archivedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'starredAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'studyset_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isp.ForeignKeyDefinition(
          constraintName: 'studyset_fk_1',
          columns: ['parentId'],
          referenceTable: 'studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
          deferrable: _isp.DeferrableConstraint.initiallyDeferred,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'studyset_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'studyset_parent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'parentId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
    _isp.TableDefinition(
      name: 'studyset_release',
      dartName: 'StudysetRelease',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'publishedStudysetId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'commit',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'tree',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'notes',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'license',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'studysetCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'cardCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'noteCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'pathCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'pdfCount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'releasedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'title',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'\'',
        ),
        _isp.ColumnDefinition(
          name: 'secondaryTitle',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'frontLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'backLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'licenseHolder',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'licenseYear',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'basedOn',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'colorName',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'studyset_release_fk_0',
          columns: ['publishedStudysetId'],
          referenceTable: 'published_studyset',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'studyset_release_version_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'publishedStudysetId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'version',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'tag',
      dartName: 'Tag',
      schema: 'public',
      module: 'halkyone_halkyon',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'spaceId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'keyId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'payload',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'tag_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'tag_space_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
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
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _ig6tsv8f.DiscussionPost) {
      return _ig6tsv8f.DiscussionPost.fromJson(data) as T;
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
    if (t == _iui8gn57.DiscussionSeen) {
      return _iui8gn57.DiscussionSeen.fromJson(data) as T;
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
    if (t == _iyckmb26.CountedLearner) {
      return _iyckmb26.CountedLearner.fromJson(data) as T;
    }
    if (t == _iaxdli27.ExploreEntry) {
      return _iaxdli27.ExploreEntry.fromJson(data) as T;
    }
    if (t == _ibl9h9o9.ExploreQuery) {
      return _ibl9h9o9.ExploreQuery.fromJson(data) as T;
    }
    if (t == _ip8uabek.LearningCopy) {
      return _ip8uabek.LearningCopy.fromJson(data) as T;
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
    if (t == _is663hjt.FeedbackBlock) {
      return _is663hjt.FeedbackBlock.fromJson(data) as T;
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
    if (t == _izm0nigq.FeedbackSeen) {
      return _izm0nigq.FeedbackSeen.fromJson(data) as T;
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
    if (t == _imlpm86k.PublishedFile) {
      return _imlpm86k.PublishedFile.fromJson(data) as T;
    }
    if (t == _irp51t0o.PublishedStudyset) {
      return _irp51t0o.PublishedStudyset.fromJson(data) as T;
    }
    if (t == _i7kd0wkp.ReleaseInfo) {
      return _i7kd0wkp.ReleaseInfo.fromJson(data) as T;
    }
    if (t == _inx8y8hg.ReleaseTag) {
      return _inx8y8hg.ReleaseTag.fromJson(data) as T;
    }
    if (t == _i6qpha3x.StudysetRelease) {
      return _i6qpha3x.StudysetRelease.fromJson(data) as T;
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
    if (t == _is.getType<_ipb7vkxr.Asset?>()) {
      return (data != null ? _ipb7vkxr.Asset.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_it5d94hq.FileLimitExceededException?>()) {
      return (data != null
              ? _it5d94hq.FileLimitExceededException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iurwo9k8.FileUsage?>()) {
      return (data != null ? _iurwo9k8.FileUsage.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ikd6xdrt.AssistantConversation?>()) {
      return (data != null
              ? _ikd6xdrt.AssistantConversation.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i5vmmfj2.AssistantTurn?>()) {
      return (data != null ? _i5vmmfj2.AssistantTurn.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i6c5ny7n.Device?>()) {
      return (data != null ? _i6c5ny7n.Device.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipiw1cmx.Card?>()) {
      return (data != null ? _ipiw1cmx.Card.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia1q7gg2.CardBurial?>()) {
      return (data != null ? _ia1q7gg2.CardBurial.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipbyuef1.CardRevision?>()) {
      return (data != null ? _ipbyuef1.CardRevision.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i8oee73b.NotFoundException?>()) {
      return (data != null ? _i8oee73b.NotFoundException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_id5akob6.Course?>()) {
      return (data != null ? _id5akob6.Course.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ia2to6gp.CourseArchived?>()) {
      return (data != null ? _ia2to6gp.CourseArchived.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iub2otoc.CourseFavourite?>()) {
      return (data != null ? _iub2otoc.CourseFavourite.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i5bioxh9.CourseStep?>()) {
      return (data != null ? _i5bioxh9.CourseStep.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipw4yqdo.CourseStepDone?>()) {
      return (data != null ? _ipw4yqdo.CourseStepDone.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iexe4ymt.DeviceDictionaryFile?>()) {
      return (data != null
              ? _iexe4ymt.DeviceDictionaryFile.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ii4hopsr.DictionaryCredit?>()) {
      return (data != null ? _ii4hopsr.DictionaryCredit.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4ipxv77.DictionaryEntry?>()) {
      return (data != null ? _i4ipxv77.DictionaryEntry.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ivbh47kc.DictionaryHit?>()) {
      return (data != null ? _ivbh47kc.DictionaryHit.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i9gd3xbn.DictionaryKey?>()) {
      return (data != null ? _i9gd3xbn.DictionaryKey.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i6b9unou.DictionaryKeyHit?>()) {
      return (data != null ? _i6b9unou.DictionaryKeyHit.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ip3xfr1w.DictionarySearchKey?>()) {
      return (data != null
              ? _ip3xfr1w.DictionarySearchKey.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ie12eb65.DictionarySource?>()) {
      return (data != null ? _ie12eb65.DictionarySource.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ig6tsv8f.DiscussionPost?>()) {
      return (data != null ? _ig6tsv8f.DiscussionPost.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ifltqotq.DiscussionPostView?>()) {
      return (data != null ? _ifltqotq.DiscussionPostView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iysrt1r7.DiscussionRefusal?>()) {
      return (data != null ? _iysrt1r7.DiscussionRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1nsp6ib.DiscussionRefusedException?>()) {
      return (data != null
              ? _i1nsp6ib.DiscussionRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iui8gn57.DiscussionSeen?>()) {
      return (data != null ? _iui8gn57.DiscussionSeen.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i5mmlb7v.DiscussionSummary?>()) {
      return (data != null ? _i5mmlb7v.DiscussionSummary.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ijf8cxgd.DiscussionTarget?>()) {
      return (data != null ? _ijf8cxgd.DiscussionTarget.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixby8mme.DiscussionView?>()) {
      return (data != null ? _ixby8mme.DiscussionView.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1e7dzqy.CopyReport?>()) {
      return (data != null ? _i1e7dzqy.CopyReport.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iyckmb26.CountedLearner?>()) {
      return (data != null ? _iyckmb26.CountedLearner.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iaxdli27.ExploreEntry?>()) {
      return (data != null ? _iaxdli27.ExploreEntry.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ibl9h9o9.ExploreQuery?>()) {
      return (data != null ? _ibl9h9o9.ExploreQuery.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ip8uabek.LearningCopy?>()) {
      return (data != null ? _ip8uabek.LearningCopy.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iknl1rxs.PublishedFileMatch?>()) {
      return (data != null ? _iknl1rxs.PublishedFileMatch.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ievpeb4f.ReleaseContent?>()) {
      return (data != null ? _ievpeb4f.ReleaseContent.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iaswq7ap.ReleaseItem?>()) {
      return (data != null ? _iaswq7ap.ReleaseItem.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i0tkr6he.ReleasePart?>()) {
      return (data != null ? _i0tkr6he.ReleasePart.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_is663hjt.FeedbackBlock?>()) {
      return (data != null ? _is663hjt.FeedbackBlock.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idsmz0xa.FeedbackDecision?>()) {
      return (data != null ? _idsmz0xa.FeedbackDecision.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iqqrr7at.FeedbackMessage?>()) {
      return (data != null ? _iqqrr7at.FeedbackMessage.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_inlv2ksv.FeedbackMessageView?>()) {
      return (data != null
              ? _inlv2ksv.FeedbackMessageView.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i8yyqgue.FeedbackPerson?>()) {
      return (data != null ? _i8yyqgue.FeedbackPerson.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izm0nigq.FeedbackSeen?>()) {
      return (data != null ? _izm0nigq.FeedbackSeen.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ihfcaz5v.FeedbackThread?>()) {
      return (data != null ? _ihfcaz5v.FeedbackThread.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_in90wtl8.FeedbackView?>()) {
      return (data != null ? _in90wtl8.FeedbackView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9fqesmy.GrammarCheck?>()) {
      return (data != null ? _i9fqesmy.GrammarCheck.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ic4rezvx.GrammarMatch?>()) {
      return (data != null ? _ic4rezvx.GrammarMatch.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i0nzmh1m.GrammarRefusal?>()) {
      return (data != null ? _i0nzmh1m.GrammarRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ixpk31s8.GrammarRefusedException?>()) {
      return (data != null
              ? _ixpk31s8.GrammarRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iskrg2g3.InstanceInfo?>()) {
      return (data != null ? _iskrg2g3.InstanceInfo.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivt5m868.LearningPath?>()) {
      return (data != null ? _ivt5m868.LearningPath.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iy9sv3bs.LearningPathAnswer?>()) {
      return (data != null ? _iy9sv3bs.LearningPathAnswer.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_irnpk9dc.LearningPathStep?>()) {
      return (data != null ? _irnpk9dc.LearningPathStep.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i59qfu1l.LearningPathStepRevision?>()) {
      return (data != null
              ? _i59qfu1l.LearningPathStepRevision.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i9njjhyv.Note?>()) {
      return (data != null ? _i9njjhyv.Note.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6j5dng4.NoteRevision?>()) {
      return (data != null ? _i6j5dng4.NoteRevision.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i4l20c7i.PdfReading?>()) {
      return (data != null ? _i4l20c7i.PdfReading.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iz838ro9.PdfSource?>()) {
      return (data != null ? _iz838ro9.PdfSource.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iyx9y9hq.PracticeItem?>()) {
      return (data != null ? _iyx9y9hq.PracticeItem.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iogi2ccl.PracticeItemRevision?>()) {
      return (data != null
              ? _iogi2ccl.PracticeItemRevision.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_imed3x5d.ContentKey?>()) {
      return (data != null ? _imed3x5d.ContentKey.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9o1kyhh.Publication?>()) {
      return (data != null ? _i9o1kyhh.Publication.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iofgvwaa.PublishRefusal?>()) {
      return (data != null ? _iofgvwaa.PublishRefusal.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_itdn8966.PublishRefusedException?>()) {
      return (data != null
              ? _itdn8966.PublishRefusedException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_imlpm86k.PublishedFile?>()) {
      return (data != null ? _imlpm86k.PublishedFile.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_irp51t0o.PublishedStudyset?>()) {
      return (data != null ? _irp51t0o.PublishedStudyset.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i7kd0wkp.ReleaseInfo?>()) {
      return (data != null ? _i7kd0wkp.ReleaseInfo.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_inx8y8hg.ReleaseTag?>()) {
      return (data != null ? _inx8y8hg.ReleaseTag.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6qpha3x.StudysetRelease?>()) {
      return (data != null ? _i6qpha3x.StudysetRelease.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_irzjbdqz.ReviewLog?>()) {
      return (data != null ? _irzjbdqz.ReviewLog.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_irnhx5e5.PersonSettings?>()) {
      return (data != null ? _irnhx5e5.PersonSettings.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ikbclmae.Studyset?>()) {
      return (data != null ? _ikbclmae.Studyset.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6jz6nyq.CardTag?>()) {
      return (data != null ? _i6jz6nyq.CardTag.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i31v2f8r.LearningPathTag?>()) {
      return (data != null ? _i31v2f8r.LearningPathTag.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_itkfn57x.NoteTag?>()) {
      return (data != null ? _itkfn57x.NoteTag.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ie8t3ar4.Tag?>()) {
      return (data != null ? _ie8t3ar4.Tag.fromJson(data) : null) as T;
    }
    if (t == List<_is.UuidValue>) {
      return (data as List).map((e) => deserialize<_is.UuidValue>(e)).toList()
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
    if (t == _is.getType<List<String>?>()) {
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
    if (t == _is.getType<List<_is.UuidValue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_is.UuidValue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ic2echv1.Device>) {
      return (data as List)
              .map((e) => deserialize<_ic2echv1.Device>(e))
              .toList()
          as T;
    }
    if (t == List<_ist77yvb.DeviceDictionaryFile>) {
      return (data as List)
              .map((e) => deserialize<_ist77yvb.DeviceDictionaryFile>(e))
              .toList()
          as T;
    }
    if (t == List<_ihi0pb46.DictionarySource>) {
      return (data as List)
              .map((e) => deserialize<_ihi0pb46.DictionarySource>(e))
              .toList()
          as T;
    }
    if (t == List<_irqbn1r5.DictionaryHit>) {
      return (data as List)
              .map((e) => deserialize<_irqbn1r5.DictionaryHit>(e))
              .toList()
          as T;
    }
    if (t == List<_itex65zf.DictionaryKeyHit>) {
      return (data as List)
              .map((e) => deserialize<_itex65zf.DictionaryKeyHit>(e))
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
    if (t == List<_ifve4etu.DiscussionSummary>) {
      return (data as List)
              .map((e) => deserialize<_ifve4etu.DiscussionSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_i7bfuvnb.ExploreEntry>) {
      return (data as List)
              .map((e) => deserialize<_i7bfuvnb.ExploreEntry>(e))
              .toList()
          as T;
    }
    if (t == List<_iet8lw0q.PublishedFileMatch>) {
      return (data as List)
              .map((e) => deserialize<_iet8lw0q.PublishedFileMatch>(e))
              .toList()
          as T;
    }
    if (t == List<_is.UuidValue>) {
      return (data as List).map((e) => deserialize<_is.UuidValue>(e)).toList()
          as T;
    }
    if (t == List<_irdjtbu6.ReleaseInfo>) {
      return (data as List)
              .map((e) => deserialize<_irdjtbu6.ReleaseInfo>(e))
              .toList()
          as T;
    }
    if (t == List<_igcr7hxr.CopyReport>) {
      return (data as List)
              .map((e) => deserialize<_igcr7hxr.CopyReport>(e))
              .toList()
          as T;
    }
    if (t == List<_ioiu4wfw.FeedbackView>) {
      return (data as List)
              .map((e) => deserialize<_ioiu4wfw.FeedbackView>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<Map<String, String>?>()) {
      return (data != null
              ? (data as Map).map(
                  (k, v) =>
                      MapEntry(deserialize<String>(k), deserialize<String>(v)),
                )
              : null)
          as T;
    }
    if (t == _is.getType<List<_is.UuidValue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_is.UuidValue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == _is.getType<List<String>?>()) {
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
      } on _is.DeserializationTypeNotFoundException catch (_) {}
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
      _ig6tsv8f.DiscussionPost => 'DiscussionPost',
      _ifltqotq.DiscussionPostView => 'DiscussionPostView',
      _iysrt1r7.DiscussionRefusal => 'DiscussionRefusal',
      _i1nsp6ib.DiscussionRefusedException => 'DiscussionRefusedException',
      _iui8gn57.DiscussionSeen => 'DiscussionSeen',
      _i5mmlb7v.DiscussionSummary => 'DiscussionSummary',
      _ijf8cxgd.DiscussionTarget => 'DiscussionTarget',
      _ixby8mme.DiscussionView => 'DiscussionView',
      _i1e7dzqy.CopyReport => 'CopyReport',
      _iyckmb26.CountedLearner => 'CountedLearner',
      _iaxdli27.ExploreEntry => 'ExploreEntry',
      _ibl9h9o9.ExploreQuery => 'ExploreQuery',
      _ip8uabek.LearningCopy => 'LearningCopy',
      _iknl1rxs.PublishedFileMatch => 'PublishedFileMatch',
      _ievpeb4f.ReleaseContent => 'ReleaseContent',
      _iaswq7ap.ReleaseItem => 'ReleaseItem',
      _i0tkr6he.ReleasePart => 'ReleasePart',
      _is663hjt.FeedbackBlock => 'FeedbackBlock',
      _idsmz0xa.FeedbackDecision => 'FeedbackDecision',
      _iqqrr7at.FeedbackMessage => 'FeedbackMessage',
      _inlv2ksv.FeedbackMessageView => 'FeedbackMessageView',
      _i8yyqgue.FeedbackPerson => 'FeedbackPerson',
      _izm0nigq.FeedbackSeen => 'FeedbackSeen',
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
      _imlpm86k.PublishedFile => 'PublishedFile',
      _irp51t0o.PublishedStudyset => 'PublishedStudyset',
      _i7kd0wkp.ReleaseInfo => 'ReleaseInfo',
      _inx8y8hg.ReleaseTag => 'ReleaseTag',
      _i6qpha3x.StudysetRelease => 'StudysetRelease',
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
      case _ig6tsv8f.DiscussionPost():
        return 'DiscussionPost';
      case _ifltqotq.DiscussionPostView():
        return 'DiscussionPostView';
      case _iysrt1r7.DiscussionRefusal():
        return 'DiscussionRefusal';
      case _i1nsp6ib.DiscussionRefusedException():
        return 'DiscussionRefusedException';
      case _iui8gn57.DiscussionSeen():
        return 'DiscussionSeen';
      case _i5mmlb7v.DiscussionSummary():
        return 'DiscussionSummary';
      case _ijf8cxgd.DiscussionTarget():
        return 'DiscussionTarget';
      case _ixby8mme.DiscussionView():
        return 'DiscussionView';
      case _i1e7dzqy.CopyReport():
        return 'CopyReport';
      case _iyckmb26.CountedLearner():
        return 'CountedLearner';
      case _iaxdli27.ExploreEntry():
        return 'ExploreEntry';
      case _ibl9h9o9.ExploreQuery():
        return 'ExploreQuery';
      case _ip8uabek.LearningCopy():
        return 'LearningCopy';
      case _iknl1rxs.PublishedFileMatch():
        return 'PublishedFileMatch';
      case _ievpeb4f.ReleaseContent():
        return 'ReleaseContent';
      case _iaswq7ap.ReleaseItem():
        return 'ReleaseItem';
      case _i0tkr6he.ReleasePart():
        return 'ReleasePart';
      case _is663hjt.FeedbackBlock():
        return 'FeedbackBlock';
      case _idsmz0xa.FeedbackDecision():
        return 'FeedbackDecision';
      case _iqqrr7at.FeedbackMessage():
        return 'FeedbackMessage';
      case _inlv2ksv.FeedbackMessageView():
        return 'FeedbackMessageView';
      case _i8yyqgue.FeedbackPerson():
        return 'FeedbackPerson';
      case _izm0nigq.FeedbackSeen():
        return 'FeedbackSeen';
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
      case _imlpm86k.PublishedFile():
        return 'PublishedFile';
      case _irp51t0o.PublishedStudyset():
        return 'PublishedStudyset';
      case _i7kd0wkp.ReleaseInfo():
        return 'ReleaseInfo';
      case _inx8y8hg.ReleaseTag():
        return 'ReleaseTag';
      case _i6qpha3x.StudysetRelease():
        return 'StudysetRelease';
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
    className = _ix7z5lt9.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'halkyone_base.$className';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _izehhkf5.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_offline_sync.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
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
    if (dataClassName == 'DiscussionPost') {
      return deserialize<_ig6tsv8f.DiscussionPost>(data['data']);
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
    if (dataClassName == 'DiscussionSeen') {
      return deserialize<_iui8gn57.DiscussionSeen>(data['data']);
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
    if (dataClassName == 'CountedLearner') {
      return deserialize<_iyckmb26.CountedLearner>(data['data']);
    }
    if (dataClassName == 'ExploreEntry') {
      return deserialize<_iaxdli27.ExploreEntry>(data['data']);
    }
    if (dataClassName == 'ExploreQuery') {
      return deserialize<_ibl9h9o9.ExploreQuery>(data['data']);
    }
    if (dataClassName == 'LearningCopy') {
      return deserialize<_ip8uabek.LearningCopy>(data['data']);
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
    if (dataClassName == 'FeedbackBlock') {
      return deserialize<_is663hjt.FeedbackBlock>(data['data']);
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
    if (dataClassName == 'FeedbackSeen') {
      return deserialize<_izm0nigq.FeedbackSeen>(data['data']);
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
    if (dataClassName == 'PublishedFile') {
      return deserialize<_imlpm86k.PublishedFile>(data['data']);
    }
    if (dataClassName == 'PublishedStudyset') {
      return deserialize<_irp51t0o.PublishedStudyset>(data['data']);
    }
    if (dataClassName == 'ReleaseInfo') {
      return deserialize<_i7kd0wkp.ReleaseInfo>(data['data']);
    }
    if (dataClassName == 'ReleaseTag') {
      return deserialize<_inx8y8hg.ReleaseTag>(data['data']);
    }
    if (dataClassName == 'StudysetRelease') {
      return deserialize<_i6qpha3x.StudysetRelease>(data['data']);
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
      return _ix7z5lt9.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(14),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_offline_sync.')) {
      return _izehhkf5.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(23),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _ix7z5lt9.Protocol().registerHostProtocol('halkyone_halkyon', this);
    _iais.Protocol().registerHostProtocol('halkyone_halkyon', this);
    _izehhkf5.Protocol().registerHostProtocol('halkyone_halkyon', this);
    _iacs.Protocol().registerHostProtocol('halkyone_halkyon', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _ix7z5lt9.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _izehhkf5.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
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
      case _i4ipxv77.DictionaryEntry:
        return _i4ipxv77.DictionaryEntry.t;
      case _i9gd3xbn.DictionaryKey:
        return _i9gd3xbn.DictionaryKey.t;
      case _ip3xfr1w.DictionarySearchKey:
        return _ip3xfr1w.DictionarySearchKey.t;
      case _ie12eb65.DictionarySource:
        return _ie12eb65.DictionarySource.t;
      case _ig6tsv8f.DiscussionPost:
        return _ig6tsv8f.DiscussionPost.t;
      case _iui8gn57.DiscussionSeen:
        return _iui8gn57.DiscussionSeen.t;
      case _iyckmb26.CountedLearner:
        return _iyckmb26.CountedLearner.t;
      case _ip8uabek.LearningCopy:
        return _ip8uabek.LearningCopy.t;
      case _is663hjt.FeedbackBlock:
        return _is663hjt.FeedbackBlock.t;
      case _idsmz0xa.FeedbackDecision:
        return _idsmz0xa.FeedbackDecision.t;
      case _iqqrr7at.FeedbackMessage:
        return _iqqrr7at.FeedbackMessage.t;
      case _izm0nigq.FeedbackSeen:
        return _izm0nigq.FeedbackSeen.t;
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
      case _imlpm86k.PublishedFile:
        return _imlpm86k.PublishedFile.t;
      case _irp51t0o.PublishedStudyset:
        return _irp51t0o.PublishedStudyset.t;
      case _inx8y8hg.ReleaseTag:
        return _inx8y8hg.ReleaseTag.t;
      case _i6qpha3x.StudysetRelease:
        return _i6qpha3x.StudysetRelease.t;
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
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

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
      return _ix7z5lt9.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _izehhkf5.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
