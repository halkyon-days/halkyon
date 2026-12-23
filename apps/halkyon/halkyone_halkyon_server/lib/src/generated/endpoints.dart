/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:halkyone_base_server/halkyone_base_server.dart' as _ix7z5lt9;
import 'package:halkyone_halkyon_server/src/generated/discussion/discussion_target.dart'
    as _istq9rq1;
import 'package:halkyone_halkyon_server/src/generated/explore/copy_report.dart'
    as _igcr7hxr;
import 'package:halkyone_halkyon_server/src/generated/explore/explore_query.dart'
    as _ilqe38ec;
import 'package:halkyone_halkyon_server/src/generated/future_calls.dart'
    as _ibdj3764;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart'
    as _izehhkf5;

import '../asset/asset_endpoint.dart' as _ibwtj1i8;
import '../auth/devices_endpoint.dart' as _iduct7ue;
import '../dictionary/dictionary_endpoint.dart' as _ilgtwlto;
import '../discussion/discussion_endpoint.dart' as _ienplr78;
import '../explore/explore_endpoint.dart' as _i897jtwc;
import '../explore/learning_count_endpoint.dart' as _is6pj3q5;
import '../feedback/feedback_endpoint.dart' as _i3n4p88h;
import '../grammar/grammar_endpoint.dart' as _icdgmtmg;
import '../instance/instance_endpoint.dart' as _i3g8bfc2;
import '../publish/publish_endpoint.dart' as _iyiav298;
export 'future_calls.dart' show ServerpodFutureCallsGetter;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
    modules['halkyone_base'] = _ix7z5lt9.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_idp'] = _iais.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_offline_sync'] = _izehhkf5.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_core'] = _iacs.Endpoints()
      ..initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'asset': _ibwtj1i8.AssetEndpoint()
        ..initialize(
          server,
          'asset',
          null,
        ),
      'devices': _iduct7ue.DevicesEndpoint()
        ..initialize(
          server,
          'devices',
          null,
        ),
      'dictionary': _ilgtwlto.DictionaryEndpoint()
        ..initialize(
          server,
          'dictionary',
          null,
        ),
      'discussions': _ienplr78.DiscussionsEndpoint()
        ..initialize(
          server,
          'discussions',
          null,
        ),
      'discussion': _ienplr78.DiscussionEndpoint()
        ..initialize(
          server,
          'discussion',
          null,
        ),
      'explore': _i897jtwc.ExploreEndpoint()
        ..initialize(
          server,
          'explore',
          null,
        ),
      'learningCount': _is6pj3q5.LearningCountEndpoint()
        ..initialize(
          server,
          'learningCount',
          null,
        ),
      'feedback': _i3n4p88h.FeedbackEndpoint()
        ..initialize(
          server,
          'feedback',
          null,
        ),
      'inbox': _i3n4p88h.InboxEndpoint()
        ..initialize(
          server,
          'inbox',
          null,
        ),
      'grammar': _icdgmtmg.GrammarEndpoint()
        ..initialize(
          server,
          'grammar',
          null,
        ),
      'instance': _i3g8bfc2.InstanceEndpoint()
        ..initialize(
          server,
          'instance',
          null,
        ),
      'publish': _iyiav298.PublishEndpoint()
        ..initialize(
          server,
          'publish',
          null,
        ),
    };
    connectors['asset'] = _is.EndpointConnector(
      name: 'asset',
      endpoint: endpoints['asset']!,
      methodConnectors: {
        'startUpload': _is.MethodConnector(
          name: 'startUpload',
          params: {
            'sha256': _is.ParameterDescription(
              name: 'sha256',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'byteSize': _is.ParameterDescription(
              name: 'byteSize',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'encrypted': _is.ParameterDescription(
              name: 'encrypted',
              type: _is.getType<bool?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['asset'] as _ibwtj1i8.AssetEndpoint).startUpload(
                    session,
                    params['sha256'],
                    params['byteSize'],
                    encrypted: params['encrypted'],
                  ),
        ),
        'finishUpload': _is.MethodConnector(
          name: 'finishUpload',
          params: {
            'sha256': _is.ParameterDescription(
              name: 'sha256',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'encrypted': _is.ParameterDescription(
              name: 'encrypted',
              type: _is.getType<bool?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['asset'] as _ibwtj1i8.AssetEndpoint).finishUpload(
                    session,
                    params['sha256'],
                    encrypted: params['encrypted'],
                  ),
        ),
        'usage': _is.MethodConnector(
          name: 'usage',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['asset'] as _ibwtj1i8.AssetEndpoint).usage(
                session,
              ),
        ),
        'download': _is.MethodConnector(
          name: 'download',
          params: {
            'assetId': _is.ParameterDescription(
              name: 'assetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['asset'] as _ibwtj1i8.AssetEndpoint).download(
                    session,
                    params['assetId'],
                  ),
        ),
      },
    );
    connectors['devices'] = _is.EndpointConnector(
      name: 'devices',
      endpoint: endpoints['devices']!,
      methodConnectors: {
        'list': _is.MethodConnector(
          name: 'list',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['devices'] as _iduct7ue.DevicesEndpoint)
                  .list(session),
        ),
        'signOut': _is.MethodConnector(
          name: 'signOut',
          params: {
            'sessionId': _is.ParameterDescription(
              name: 'sessionId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['devices'] as _iduct7ue.DevicesEndpoint).signOut(
                    session,
                    params['sessionId'],
                  ),
        ),
      },
    );
    connectors['dictionary'] = _is.EndpointConnector(
      name: 'dictionary',
      endpoint: endpoints['dictionary']!,
      methodConnectors: {
        'deviceFiles': _is.MethodConnector(
          name: 'deviceFiles',
          params: {
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .deviceFiles(
                        session,
                        params['language'],
                      ),
        ),
        'dictionaries': _is.MethodConnector(
          name: 'dictionaries',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .dictionaries(session),
        ),
        'search': _is.MethodConnector(
          name: 'search',
          params: {
            'source': _is.ParameterDescription(
              name: 'source',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'glossLanguage': _is.ParameterDescription(
              name: 'glossLanguage',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'limit': _is.ParameterDescription(
              name: 'limit',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .search(
                        session,
                        params['source'],
                        params['glossLanguage'],
                        params['query'],
                        limit: params['limit'],
                      ),
        ),
        'withKeys': _is.MethodConnector(
          name: 'withKeys',
          params: {
            'source': _is.ParameterDescription(
              name: 'source',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'glossLanguage': _is.ParameterDescription(
              name: 'glossLanguage',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'keys': _is.ParameterDescription(
              name: 'keys',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .withKeys(
                        session,
                        params['source'],
                        params['glossLanguage'],
                        params['keys'],
                      ),
        ),
        'countLabelled': _is.MethodConnector(
          name: 'countLabelled',
          params: {
            'source': _is.ParameterDescription(
              name: 'source',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'glossLanguage': _is.ParameterDescription(
              name: 'glossLanguage',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'label': _is.ParameterDescription(
              name: 'label',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .countLabelled(
                        session,
                        params['source'],
                        params['glossLanguage'],
                        params['label'],
                      ),
        ),
        'labelled': _is.MethodConnector(
          name: 'labelled',
          params: {
            'source': _is.ParameterDescription(
              name: 'source',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'glossLanguage': _is.ParameterDescription(
              name: 'glossLanguage',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'label': _is.ParameterDescription(
              name: 'label',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'offset': _is.ParameterDescription(
              name: 'offset',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'limit': _is.ParameterDescription(
              name: 'limit',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .labelled(
                        session,
                        params['source'],
                        params['glossLanguage'],
                        params['label'],
                        offset: params['offset'],
                        limit: params['limit'],
                      ),
        ),
        'changed': _is.MethodConnector(
          name: 'changed',
          params: {
            'source': _is.ParameterDescription(
              name: 'source',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'glossLanguage': _is.ParameterDescription(
              name: 'glossLanguage',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'versions': _is.ParameterDescription(
              name: 'versions',
              type: _is.getType<Map<String, String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .changed(
                        session,
                        params['source'],
                        params['glossLanguage'],
                        params['versions'],
                      ),
        ),
        'entries': _is.MethodConnector(
          name: 'entries',
          params: {
            'source': _is.ParameterDescription(
              name: 'source',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'glossLanguage': _is.ParameterDescription(
              name: 'glossLanguage',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'sourceIds': _is.ParameterDescription(
              name: 'sourceIds',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dictionary'] as _ilgtwlto.DictionaryEndpoint)
                      .entries(
                        session,
                        params['source'],
                        params['glossLanguage'],
                        params['sourceIds'],
                      ),
        ),
      },
    );
    connectors['discussions'] = _is.EndpointConnector(
      name: 'discussions',
      endpoint: endpoints['discussions']!,
      methodConnectors: {
        'list': _is.MethodConnector(
          name: 'list',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'topic': _is.ParameterDescription(
              name: 'topic',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'item': _is.ParameterDescription(
              name: 'item',
              type: _is.getType<_istq9rq1.DiscussionTarget?>(),
              nullable: true,
            ),
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'page': _is.ParameterDescription(
              name: 'page',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussions'] as _ienplr78.DiscussionsEndpoint)
                      .list(
                        session,
                        params['publicId'],
                        topic: params['topic'],
                        item: params['item'],
                        query: params['query'],
                        page: params['page'],
                      ),
        ),
        'read': _is.MethodConnector(
          name: 'read',
          params: {
            'questionId': _is.ParameterDescription(
              name: 'questionId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussions'] as _ienplr78.DiscussionsEndpoint)
                      .read(
                        session,
                        params['questionId'],
                      ),
        ),
        'askRefusal': _is.MethodConnector(
          name: 'askRefusal',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussions'] as _ienplr78.DiscussionsEndpoint)
                      .askRefusal(
                        session,
                        params['publicId'],
                      ),
        ),
      },
    );
    connectors['discussion'] = _is.EndpointConnector(
      name: 'discussion',
      endpoint: endpoints['discussion']!,
      methodConnectors: {
        'ask': _is.MethodConnector(
          name: 'ask',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'target': _is.ParameterDescription(
              name: 'target',
              type: _is.getType<_istq9rq1.DiscussionTarget>(),
              nullable: false,
            ),
            'title': _is.ParameterDescription(
              name: 'title',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'body': _is.ParameterDescription(
              name: 'body',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint).ask(
                    session,
                    params['publicId'],
                    params['target'],
                    params['title'],
                    params['body'],
                  ),
        ),
        'answer': _is.MethodConnector(
          name: 'answer',
          params: {
            'questionId': _is.ParameterDescription(
              name: 'questionId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'body': _is.ParameterDescription(
              name: 'body',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .answer(
                        session,
                        params['questionId'],
                        params['body'],
                      ),
        ),
        'comment': _is.MethodConnector(
          name: 'comment',
          params: {
            'onId': _is.ParameterDescription(
              name: 'onId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'text': _is.ParameterDescription(
              name: 'text',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .comment(
                        session,
                        params['onId'],
                        params['text'],
                      ),
        ),
        'edit': _is.MethodConnector(
          name: 'edit',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'body': _is.ParameterDescription(
              name: 'body',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'title': _is.ParameterDescription(
              name: 'title',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .edit(
                        session,
                        params['postId'],
                        params['body'],
                        title: params['title'],
                      ),
        ),
        'delete': _is.MethodConnector(
          name: 'delete',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .delete(
                        session,
                        params['postId'],
                      ),
        ),
        'accept': _is.MethodConnector(
          name: 'accept',
          params: {
            'questionId': _is.ParameterDescription(
              name: 'questionId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'answerId': _is.ParameterDescription(
              name: 'answerId',
              type: _is.getType<_is.UuidValue?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .accept(
                        session,
                        params['questionId'],
                        params['answerId'],
                      ),
        ),
        'hide': _is.MethodConnector(
          name: 'hide',
          params: {
            'postId': _is.ParameterDescription(
              name: 'postId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'hidden': _is.ParameterDescription(
              name: 'hidden',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .hide(
                        session,
                        params['postId'],
                        params['hidden'],
                      ),
        ),
        'inbox': _is.MethodConnector(
          name: 'inbox',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .inbox(session),
        ),
        'unseen': _is.MethodConnector(
          name: 'unseen',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .unseen(session),
        ),
        'markSeen': _is.MethodConnector(
          name: 'markSeen',
          params: {
            'questionId': _is.ParameterDescription(
              name: 'questionId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['discussion'] as _ienplr78.DiscussionEndpoint)
                      .markSeen(
                        session,
                        params['questionId'],
                      ),
        ),
      },
    );
    connectors['explore'] = _is.EndpointConnector(
      name: 'explore',
      endpoint: endpoints['explore']!,
      methodConnectors: {
        'list': _is.MethodConnector(
          name: 'list',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<_ilqe38ec.ExploreQuery>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['explore'] as _i897jtwc.ExploreEndpoint).list(
                    session,
                    params['query'],
                  ),
        ),
        'licenses': _is.MethodConnector(
          name: 'licenses',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['explore'] as _i897jtwc.ExploreEndpoint)
                  .licenses(session),
        ),
        'filesWithPrefix': _is.MethodConnector(
          name: 'filesWithPrefix',
          params: {
            'prefix': _is.ParameterDescription(
              name: 'prefix',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['explore'] as _i897jtwc.ExploreEndpoint)
                  .filesWithPrefix(
                    session,
                    params['prefix'],
                  ),
        ),
        'entries': _is.MethodConnector(
          name: 'entries',
          params: {
            'publicIds': _is.ParameterDescription(
              name: 'publicIds',
              type: _is.getType<List<_is.UuidValue>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['explore'] as _i897jtwc.ExploreEndpoint).entries(
                    session,
                    params['publicIds'],
                  ),
        ),
        'release': _is.MethodConnector(
          name: 'release',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'version': _is.ParameterDescription(
              name: 'version',
              type: _is.getType<int?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['explore'] as _i897jtwc.ExploreEndpoint).release(
                    session,
                    params['publicId'],
                    version: params['version'],
                  ),
        ),
        'releases': _is.MethodConnector(
          name: 'releases',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['explore'] as _i897jtwc.ExploreEndpoint).releases(
                    session,
                    params['publicId'],
                  ),
        ),
        'releasePart': _is.MethodConnector(
          name: 'releasePart',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'version': _is.ParameterDescription(
              name: 'version',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'offset': _is.ParameterDescription(
              name: 'offset',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'count': _is.ParameterDescription(
              name: 'count',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['explore'] as _i897jtwc.ExploreEndpoint)
                  .releasePart(
                    session,
                    params['publicId'],
                    version: params['version'],
                    offset: params['offset'],
                    count: params['count'],
                  ),
        ),
        'file': _is.MethodConnector(
          name: 'file',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'version': _is.ParameterDescription(
              name: 'version',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'sha256': _is.ParameterDescription(
              name: 'sha256',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['explore'] as _i897jtwc.ExploreEndpoint).file(
                    session,
                    params['publicId'],
                    params['version'],
                    params['sha256'],
                  ),
        ),
      },
    );
    connectors['learningCount'] = _is.EndpointConnector(
      name: 'learningCount',
      endpoint: endpoints['learningCount']!,
      methodConnectors: {
        'counted': _is.MethodConnector(
          name: 'counted',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['learningCount']
                          as _is6pj3q5.LearningCountEndpoint)
                      .counted(session),
        ),
        'setCounted': _is.MethodConnector(
          name: 'setCounted',
          params: {
            'counted': _is.ParameterDescription(
              name: 'counted',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['learningCount']
                          as _is6pj3q5.LearningCountEndpoint)
                      .setCounted(
                        session,
                        params['counted'],
                      ),
        ),
        'reportCopies': _is.MethodConnector(
          name: 'reportCopies',
          params: {
            'copies': _is.ParameterDescription(
              name: 'copies',
              type: _is.getType<List<_igcr7hxr.CopyReport>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['learningCount']
                          as _is6pj3q5.LearningCountEndpoint)
                      .reportCopies(
                        session,
                        params['copies'],
                      ),
        ),
      },
    );
    connectors['feedback'] = _is.EndpointConnector(
      name: 'feedback',
      endpoint: endpoints['feedback']!,
      methodConnectors: {
        'threadsOf': _is.MethodConnector(
          name: 'threadsOf',
          params: {
            'publicId': _is.ParameterDescription(
              name: 'publicId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['feedback'] as _i3n4p88h.FeedbackEndpoint)
                  .threadsOf(
                    session,
                    params['publicId'],
                  ),
        ),
        'threadsInSpace': _is.MethodConnector(
          name: 'threadsInSpace',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['feedback'] as _i3n4p88h.FeedbackEndpoint)
                  .threadsInSpace(
                    session,
                    params['space'],
                  ),
        ),
        'draftFile': _is.MethodConnector(
          name: 'draftFile',
          params: {
            'threadId': _is.ParameterDescription(
              name: 'threadId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'assetId': _is.ParameterDescription(
              name: 'assetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['feedback'] as _i3n4p88h.FeedbackEndpoint)
                  .draftFile(
                    session,
                    params['threadId'],
                    params['assetId'],
                  ),
        ),
      },
    );
    connectors['inbox'] = _is.EndpointConnector(
      name: 'inbox',
      endpoint: endpoints['inbox']!,
      methodConnectors: {
        'inbox': _is.MethodConnector(
          name: 'inbox',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['inbox'] as _i3n4p88h.InboxEndpoint).inbox(
                session,
              ),
        ),
        'unseen': _is.MethodConnector(
          name: 'unseen',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['inbox'] as _i3n4p88h.InboxEndpoint).unseen(
                session,
              ),
        ),
        'markSeen': _is.MethodConnector(
          name: 'markSeen',
          params: {
            'threadId': _is.ParameterDescription(
              name: 'threadId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['inbox'] as _i3n4p88h.InboxEndpoint).markSeen(
                    session,
                    params['threadId'],
                  ),
        ),
        'block': _is.MethodConnector(
          name: 'block',
          params: {
            'handle': _is.ParameterDescription(
              name: 'handle',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['inbox'] as _i3n4p88h.InboxEndpoint).block(
                session,
                params['handle'],
              ),
        ),
        'unblock': _is.MethodConnector(
          name: 'unblock',
          params: {
            'handle': _is.ParameterDescription(
              name: 'handle',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['inbox'] as _i3n4p88h.InboxEndpoint).unblock(
                    session,
                    params['handle'],
                  ),
        ),
        'blockedPeople': _is.MethodConnector(
          name: 'blockedPeople',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['inbox'] as _i3n4p88h.InboxEndpoint)
                  .blockedPeople(session),
        ),
        'file': _is.MethodConnector(
          name: 'file',
          params: {
            'threadId': _is.ParameterDescription(
              name: 'threadId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'sha256': _is.ParameterDescription(
              name: 'sha256',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['inbox'] as _i3n4p88h.InboxEndpoint).file(
                session,
                params['threadId'],
                params['sha256'],
              ),
        ),
      },
    );
    connectors['grammar'] = _is.EndpointConnector(
      name: 'grammar',
      endpoint: endpoints['grammar']!,
      methodConnectors: {
        'check': _is.MethodConnector(
          name: 'check',
          params: {
            'text': _is.ParameterDescription(
              name: 'text',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['grammar'] as _icdgmtmg.GrammarEndpoint).check(
                    session,
                    text: params['text'],
                    language: params['language'],
                  ),
        ),
      },
    );
    connectors['instance'] = _is.EndpointConnector(
      name: 'instance',
      endpoint: endpoints['instance']!,
      methodConnectors: {
        'info': _is.MethodConnector(
          name: 'info',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['instance'] as _i3g8bfc2.InstanceEndpoint)
                  .info(session),
        ),
      },
    );
    connectors['publish'] = _is.EndpointConnector(
      name: 'publish',
      endpoint: endpoints['publish']!,
      methodConnectors: {
        'publication': _is.MethodConnector(
          name: 'publication',
          params: {
            'studysetId': _is.ParameterDescription(
              name: 'studysetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['publish'] as _iyiav298.PublishEndpoint)
                  .publication(
                    session,
                    params['studysetId'],
                  ),
        ),
        'releasedMaterial': _is.MethodConnector(
          name: 'releasedMaterial',
          params: {
            'studysetId': _is.ParameterDescription(
              name: 'studysetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['publish'] as _iyiav298.PublishEndpoint)
                  .releasedMaterial(
                    session,
                    params['studysetId'],
                  ),
        ),
        'published': _is.MethodConnector(
          name: 'published',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['publish'] as _iyiav298.PublishEndpoint)
                  .published(session),
        ),
        'publish': _is.MethodConnector(
          name: 'publish',
          params: {
            'studysetId': _is.ParameterDescription(
              name: 'studysetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'slug': _is.ParameterDescription(
              name: 'slug',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'notes': _is.ParameterDescription(
              name: 'notes',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'description': _is.ParameterDescription(
              name: 'description',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'tagNames': _is.ParameterDescription(
              name: 'tagNames',
              type: _is.getType<Map<String, String>?>(),
              nullable: true,
            ),
            'leftOut': _is.ParameterDescription(
              name: 'leftOut',
              type: _is.getType<List<_is.UuidValue>?>(),
              nullable: true,
            ),
            'releaseTags': _is.ParameterDescription(
              name: 'releaseTags',
              type: _is.getType<List<String>?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['publish'] as _iyiav298.PublishEndpoint).publish(
                    session,
                    params['studysetId'],
                    params['slug'],
                    params['notes'],
                    description: params['description'],
                    tagNames: params['tagNames'],
                    leftOut: params['leftOut'],
                    releaseTags: params['releaseTags'],
                  ),
        ),
        'withdraw': _is.MethodConnector(
          name: 'withdraw',
          params: {
            'studysetId': _is.ParameterDescription(
              name: 'studysetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['publish'] as _iyiav298.PublishEndpoint).withdraw(
                    session,
                    params['studysetId'],
                  ),
        ),
        'tagRelease': _is.MethodConnector(
          name: 'tagRelease',
          params: {
            'studysetId': _is.ParameterDescription(
              name: 'studysetId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'version': _is.ParameterDescription(
              name: 'version',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'tags': _is.ParameterDescription(
              name: 'tags',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['publish'] as _iyiav298.PublishEndpoint)
                  .tagRelease(
                    session,
                    params['studysetId'],
                    params['version'],
                    params['tags'],
                  ),
        ),
      },
    );
  }

  @override
  _is.FutureCallDispatch? get futureCalls {
    return _ibdj3764.FutureCalls();
  }
}
