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
import 'dart:typed_data' as _idt;

import 'package:halkyone_base_server/src/generated/assistant/assistant_limits.dart'
    as _i4ll5tpu;
import 'package:halkyone_base_server/src/generated/assistant/assistant_question.dart'
    as _i7912v9n;
import 'package:halkyone_base_server/src/generated/auth/email_code_purpose.dart'
    as _ikv19cgz;
import 'package:halkyone_base_server/src/generated/password/deletion_proof.dart'
    as _i5bmfwqm;
import 'package:halkyone_base_server/src/generated/password/new_password.dart'
    as _iph37ehv;
import 'package:halkyone_base_server/src/generated/password/owner_proof.dart'
    as _i04m3nf2;
import 'package:halkyone_base_server/src/generated/password/password_setup.dart'
    as _isdmounl;
import 'package:halkyone_base_server/src/generated/password/wrapped_keys.dart'
    as _ialil4cj;
import 'package:halkyone_base_server/src/generated/push/push_registration.dart'
    as _imxnw9g1;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_role.dart'
    as _i78pe7fq;
import 'package:halkyone_base_server/src/generated/shared_space/shared_space_sealed_key.dart'
    as _ijzjhdz2;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;

import '../admission/waiting_endpoint.dart' as _io1anh6d;
import '../agent/agent_sign_in_endpoint.dart' as _ihy68adx;
import '../agent/agents_endpoint.dart' as _i7o3zwnt;
import '../assistant/assistant_endpoint.dart' as _i1zejsgk;
import '../assistant/assistant_operator_endpoint.dart' as _ijs35jr5;
import '../auth/account_endpoint.dart' as _ii6ycf6v;
import '../auth/email_code_endpoint.dart' as _in3cimlf;
import '../files/files_endpoint.dart' as _idx8vriz;
import '../instance/instance_endpoint.dart' as _i3g8bfc2;
import '../operator/instance_operator_endpoint.dart' as _iyf6lavu;
import '../passkey/passkey_endpoint.dart' as _in7apfl9;
import '../passkey/passkey_sign_in_endpoint.dart' as _iun9lepp;
import '../password/account_recovery_endpoint.dart' as _ivnbjhab;
import '../password/authenticator_endpoint.dart' as _i3xqawxj;
import '../password/password_endpoint.dart' as _ig7fyg1b;
import '../password/password_sign_in_endpoint.dart' as _ik13m562;
import '../profile/profile_endpoint.dart' as _i6ky944g;
import '../push/push_endpoint.dart' as _ii21ahkp;
import '../shared_space/shared_space_endpoint.dart' as _i858tn7r;
import '../shared_space/shared_space_keys_endpoint.dart' as _izzpx5a5;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
    modules['serverpod_auth_idp'] = _iais.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_core'] = _iacs.Endpoints()
      ..initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'waiting': _io1anh6d.WaitingEndpoint()
        ..initialize(
          server,
          'waiting',
          'halkyone_base',
        ),
      'agentSignIn': _ihy68adx.AgentSignInEndpoint()
        ..initialize(
          server,
          'agentSignIn',
          'halkyone_base',
        ),
      'agents': _i7o3zwnt.AgentsEndpoint()
        ..initialize(
          server,
          'agents',
          'halkyone_base',
        ),
      'assistant': _i1zejsgk.AssistantEndpoint()
        ..initialize(
          server,
          'assistant',
          'halkyone_base',
        ),
      'assistantOperator': _ijs35jr5.AssistantOperatorEndpoint()
        ..initialize(
          server,
          'assistantOperator',
          'halkyone_base',
        ),
      'account': _ii6ycf6v.AccountEndpoint()
        ..initialize(
          server,
          'account',
          'halkyone_base',
        ),
      'emailCode': _in3cimlf.EmailCodeEndpoint()
        ..initialize(
          server,
          'emailCode',
          'halkyone_base',
        ),
      'files': _idx8vriz.FilesEndpoint()
        ..initialize(
          server,
          'files',
          'halkyone_base',
        ),
      'instance': _i3g8bfc2.InstanceEndpoint()
        ..initialize(
          server,
          'instance',
          'halkyone_base',
        ),
      'instanceOperator': _iyf6lavu.InstanceOperatorEndpoint()
        ..initialize(
          server,
          'instanceOperator',
          'halkyone_base',
        ),
      'passkey': _in7apfl9.PasskeyEndpoint()
        ..initialize(
          server,
          'passkey',
          'halkyone_base',
        ),
      'passkeySignIn': _iun9lepp.PasskeySignInEndpoint()
        ..initialize(
          server,
          'passkeySignIn',
          'halkyone_base',
        ),
      'accountRecovery': _ivnbjhab.AccountRecoveryEndpoint()
        ..initialize(
          server,
          'accountRecovery',
          'halkyone_base',
        ),
      'authenticator': _i3xqawxj.AuthenticatorEndpoint()
        ..initialize(
          server,
          'authenticator',
          'halkyone_base',
        ),
      'password': _ig7fyg1b.PasswordEndpoint()
        ..initialize(
          server,
          'password',
          'halkyone_base',
        ),
      'passwordSignIn': _ik13m562.PasswordSignInEndpoint()
        ..initialize(
          server,
          'passwordSignIn',
          'halkyone_base',
        ),
      'profile': _i6ky944g.ProfileEndpoint()
        ..initialize(
          server,
          'profile',
          'halkyone_base',
        ),
      'profiles': _i6ky944g.ProfilesEndpoint()
        ..initialize(
          server,
          'profiles',
          'halkyone_base',
        ),
      'push': _ii21ahkp.PushEndpoint()
        ..initialize(
          server,
          'push',
          'halkyone_base',
        ),
      'sharedSpace': _i858tn7r.SharedSpaceEndpoint()
        ..initialize(
          server,
          'sharedSpace',
          'halkyone_base',
        ),
      'sharedSpaceKeys': _izzpx5a5.SharedSpaceKeysEndpoint()
        ..initialize(
          server,
          'sharedSpaceKeys',
          'halkyone_base',
        ),
    };
    connectors['waiting'] = _is.EndpointConnector(
      name: 'waiting',
      endpoint: endpoints['waiting']!,
      methodConnectors: {
        'look': _is.MethodConnector(
          name: 'look',
          params: {
            'pass': _is.ParameterDescription(
              name: 'pass',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['waiting'] as _io1anh6d.WaitingEndpoint).look(
                    session,
                    pass: params['pass'],
                  ),
        ),
        'deleteAccount': _is.MethodConnector(
          name: 'deleteAccount',
          params: {
            'pass': _is.ParameterDescription(
              name: 'pass',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['waiting'] as _io1anh6d.WaitingEndpoint)
                  .deleteAccount(
                    session,
                    pass: params['pass'],
                  ),
        ),
        'forget': _is.MethodConnector(
          name: 'forget',
          params: {
            'pass': _is.ParameterDescription(
              name: 'pass',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['waiting'] as _io1anh6d.WaitingEndpoint).forget(
                    session,
                    pass: params['pass'],
                  ),
        ),
        'beginChange': _is.MethodConnector(
          name: 'beginChange',
          params: {
            'pass': _is.ParameterDescription(
              name: 'pass',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['waiting'] as _io1anh6d.WaitingEndpoint)
                  .beginChange(
                    session,
                    pass: params['pass'],
                  ),
        ),
        'enrolAuthenticator': _is.MethodConnector(
          name: 'enrolAuthenticator',
          params: {
            'pass': _is.ParameterDescription(
              name: 'pass',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'name': _is.ParameterDescription(
              name: 'name',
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
              ) async => (endpoints['waiting'] as _io1anh6d.WaitingEndpoint)
                  .enrolAuthenticator(
                    session,
                    pass: params['pass'],
                    name: params['name'],
                    label: params['label'],
                  ),
        ),
        'confirmAuthenticator': _is.MethodConnector(
          name: 'confirmAuthenticator',
          params: {
            'pass': _is.ParameterDescription(
              name: 'pass',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'authenticator': _is.ParameterDescription(
              name: 'authenticator',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['waiting'] as _io1anh6d.WaitingEndpoint)
                  .confirmAuthenticator(
                    session,
                    pass: params['pass'],
                    authenticator: params['authenticator'],
                    code: params['code'],
                    proof: params['proof'],
                  ),
        ),
      },
    );
    connectors['agentSignIn'] = _is.EndpointConnector(
      name: 'agentSignIn',
      endpoint: endpoints['agentSignIn']!,
      methodConnectors: {
        'signIn': _is.MethodConnector(
          name: 'signIn',
          params: {
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agentSignIn'] as _ihy68adx.AgentSignInEndpoint)
                      .signIn(
                        session,
                        token: params['token'],
                      ),
        ),
      },
    );
    connectors['agents'] = _is.EndpointConnector(
      name: 'agents',
      endpoint: endpoints['agents']!,
      methodConnectors: {
        'create': _is.MethodConnector(
          name: 'create',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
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
                  (endpoints['agents'] as _i7o3zwnt.AgentsEndpoint).create(
                    session,
                    name: params['name'],
                    handle: params['handle'],
                  ),
        ),
        'mine': _is.MethodConnector(
          name: 'mine',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['agents'] as _i7o3zwnt.AgentsEndpoint).mine(
                session,
              ),
        ),
        'newToken': _is.MethodConnector(
          name: 'newToken',
          params: {
            'agent': _is.ParameterDescription(
              name: 'agent',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agents'] as _i7o3zwnt.AgentsEndpoint).newToken(
                    session,
                    agent: params['agent'],
                  ),
        ),
        'revoke': _is.MethodConnector(
          name: 'revoke',
          params: {
            'agent': _is.ParameterDescription(
              name: 'agent',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agents'] as _i7o3zwnt.AgentsEndpoint).revoke(
                    session,
                    agent: params['agent'],
                  ),
        ),
        'delete': _is.MethodConnector(
          name: 'delete',
          params: {
            'agent': _is.ParameterDescription(
              name: 'agent',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agents'] as _i7o3zwnt.AgentsEndpoint).delete(
                    session,
                    agent: params['agent'],
                  ),
        ),
        'setKeys': _is.MethodConnector(
          name: 'setKeys',
          params: {
            'encryption': _is.ParameterDescription(
              name: 'encryption',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'signing': _is.ParameterDescription(
              name: 'signing',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agents'] as _i7o3zwnt.AgentsEndpoint).setKeys(
                    session,
                    encryption: params['encryption'],
                    signing: params['signing'],
                  ),
        ),
      },
    );
    connectors['assistant'] = _is.EndpointConnector(
      name: 'assistant',
      endpoint: endpoints['assistant']!,
      methodConnectors: {
        'offered': _is.MethodConnector(
          name: 'offered',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['assistant'] as _i1zejsgk.AssistantEndpoint)
                  .offered(session),
        ),
        'agree': _is.MethodConnector(
          name: 'agree',
          params: {
            'assistant': _is.ParameterDescription(
              name: 'assistant',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistant'] as _i1zejsgk.AssistantEndpoint).agree(
                    session,
                    assistant: params['assistant'],
                  ),
        ),
        'figures': _is.MethodConnector(
          name: 'figures',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['assistant'] as _i1zejsgk.AssistantEndpoint)
                  .figures(session),
        ),
        'ask': _is.MethodStreamConnector(
          name: 'ask',
          params: {
            'question': _is.ParameterDescription(
              name: 'question',
              type: _is.getType<_i7912v9n.AssistantQuestion>(),
              nullable: false,
            ),
          },
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['assistant'] as _i1zejsgk.AssistantEndpoint).ask(
                session,
                question: params['question'],
              ),
        ),
      },
    );
    connectors['assistantOperator'] = _is.EndpointConnector(
      name: 'assistantOperator',
      endpoint: endpoints['assistantOperator']!,
      methodConnectors: {
        'setUp': _is.MethodConnector(
          name: 'setUp',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .setUp(session),
        ),
        'grantees': _is.MethodConnector(
          name: 'grantees',
          params: {
            'startingWith': _is.ParameterDescription(
              name: 'startingWith',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'offset': _is.ParameterDescription(
              name: 'offset',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .grantees(
                        session,
                        startingWith: params['startingWith'],
                        offset: params['offset'],
                      ),
        ),
        'granteesOf': _is.MethodConnector(
          name: 'granteesOf',
          params: {
            'accounts': _is.ParameterDescription(
              name: 'accounts',
              type: _is.getType<List<_is.UuidValue>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .granteesOf(
                        session,
                        accounts: params['accounts'],
                      ),
        ),
        'grant': _is.MethodConnector(
          name: 'grant',
          params: {
            'accounts': _is.ParameterDescription(
              name: 'accounts',
              type: _is.getType<List<_is.UuidValue>>(),
              nullable: false,
            ),
            'assistants': _is.ParameterDescription(
              name: 'assistants',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
            'budget': _is.ParameterDescription(
              name: 'budget',
              type: _is.getType<_i4ll5tpu.AssistantLimits>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .grant(
                        session,
                        accounts: params['accounts'],
                        assistants: params['assistants'],
                        budget: params['budget'],
                      ),
        ),
        'change': _is.MethodConnector(
          name: 'change',
          params: {
            'account': _is.ParameterDescription(
              name: 'account',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'assistants': _is.ParameterDescription(
              name: 'assistants',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
            'budget': _is.ParameterDescription(
              name: 'budget',
              type: _is.getType<_i4ll5tpu.AssistantLimits>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .change(
                        session,
                        account: params['account'],
                        assistants: params['assistants'],
                        budget: params['budget'],
                      ),
        ),
        'revoke': _is.MethodConnector(
          name: 'revoke',
          params: {
            'account': _is.ParameterDescription(
              name: 'account',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .revoke(
                        session,
                        account: params['account'],
                      ),
        ),
        'figures': _is.MethodConnector(
          name: 'figures',
          params: {
            'month': _is.ParameterDescription(
              name: 'month',
              type: _is.getType<DateTime>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['assistantOperator']
                          as _ijs35jr5.AssistantOperatorEndpoint)
                      .figures(
                        session,
                        month: params['month'],
                      ),
        ),
      },
    );
    connectors['account'] = _is.EndpointConnector(
      name: 'account',
      endpoint: endpoints['account']!,
      methodConnectors: {
        'delete': _is.MethodConnector(
          name: 'delete',
          params: {
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i5bmfwqm.DeletionProof?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['account'] as _ii6ycf6v.AccountEndpoint).delete(
                    session,
                    proof: params['proof'],
                  ),
        ),
        'signInWays': _is.MethodConnector(
          name: 'signInWays',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _ii6ycf6v.AccountEndpoint)
                  .signInWays(session),
        ),
        'operating': _is.MethodConnector(
          name: 'operating',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['account'] as _ii6ycf6v.AccountEndpoint)
                  .operating(session),
        ),
      },
    );
    connectors['emailCode'] = _is.EndpointConnector(
      name: 'emailCode',
      endpoint: endpoints['emailCode']!,
      methodConnectors: {
        'sendCode': _is.MethodConnector(
          name: 'sendCode',
          params: {
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'purpose': _is.ParameterDescription(
              name: 'purpose',
              type: _is.getType<_ikv19cgz.EmailCodePurpose>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['emailCode'] as _in3cimlf.EmailCodeEndpoint)
                  .sendCode(
                    session,
                    address: params['address'],
                    language: params['language'],
                    purpose: params['purpose'],
                  ),
        ),
      },
    );
    connectors['files'] = _is.EndpointConnector(
      name: 'files',
      endpoint: endpoints['files']!,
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
                  (endpoints['files'] as _idx8vriz.FilesEndpoint).startUpload(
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
                  (endpoints['files'] as _idx8vriz.FilesEndpoint).finishUpload(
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
              ) async => (endpoints['files'] as _idx8vriz.FilesEndpoint).usage(
                session,
              ),
        ),
        'download': _is.MethodConnector(
          name: 'download',
          params: {
            'rowId': _is.ParameterDescription(
              name: 'rowId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['files'] as _idx8vriz.FilesEndpoint).download(
                    session,
                    params['rowId'],
                  ),
        ),
      },
    );
    connectors['instance'] = _is.EndpointConnector(
      name: 'instance',
      endpoint: endpoints['instance']!,
      methodConnectors: {
        'basics': _is.MethodConnector(
          name: 'basics',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['instance'] as _i3g8bfc2.InstanceEndpoint)
                  .basics(session),
        ),
      },
    );
    connectors['instanceOperator'] = _is.EndpointConnector(
      name: 'instanceOperator',
      endpoint: endpoints['instanceOperator']!,
      methodConnectors: {
        'counts': _is.MethodConnector(
          name: 'counts',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .counts(session),
        ),
        'waiting': _is.MethodConnector(
          name: 'waiting',
          params: {
            'offset': _is.ParameterDescription(
              name: 'offset',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .waiting(
                        session,
                        offset: params['offset'],
                      ),
        ),
        'approve': _is.MethodConnector(
          name: 'approve',
          params: {
            'account': _is.ParameterDescription(
              name: 'account',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .approve(
                        session,
                        account: params['account'],
                      ),
        ),
        'refuse': _is.MethodConnector(
          name: 'refuse',
          params: {
            'account': _is.ParameterDescription(
              name: 'account',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .refuse(
                        session,
                        account: params['account'],
                      ),
        ),
        'accounts': _is.MethodConnector(
          name: 'accounts',
          params: {
            'startingWith': _is.ParameterDescription(
              name: 'startingWith',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'offset': _is.ParameterDescription(
              name: 'offset',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .accounts(
                        session,
                        startingWith: params['startingWith'],
                        offset: params['offset'],
                      ),
        ),
        'suspend': _is.MethodConnector(
          name: 'suspend',
          params: {
            'account': _is.ParameterDescription(
              name: 'account',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .suspend(
                        session,
                        account: params['account'],
                      ),
        ),
        'operators': _is.MethodConnector(
          name: 'operators',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .operators(session),
        ),
        'appoint': _is.MethodConnector(
          name: 'appoint',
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
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .appoint(
                        session,
                        handle: params['handle'],
                      ),
        ),
        'takeBack': _is.MethodConnector(
          name: 'takeBack',
          params: {
            'account': _is.ParameterDescription(
              name: 'account',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['instanceOperator']
                          as _iyf6lavu.InstanceOperatorEndpoint)
                      .takeBack(
                        session,
                        account: params['account'],
                      ),
        ),
      },
    );
    connectors['passkey'] = _is.EndpointConnector(
      name: 'passkey',
      endpoint: endpoints['passkey']!,
      methodConnectors: {
        'begin': _is.MethodConnector(
          name: 'begin',
          params: {
            'instanceUrl': _is.ParameterDescription(
              name: 'instanceUrl',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['passkey'] as _in7apfl9.PasskeyEndpoint).begin(
                    session,
                    instanceUrl: params['instanceUrl'],
                  ),
        ),
        'add': _is.MethodConnector(
          name: 'add',
          params: {
            'ceremony': _is.ParameterDescription(
              name: 'ceremony',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'response': _is.ParameterDescription(
              name: 'response',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'keys': _is.ParameterDescription(
              name: 'keys',
              type: _is.getType<_ialil4cj.WrappedKeys>(),
              nullable: false,
            ),
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['passkey'] as _in7apfl9.PasskeyEndpoint).add(
                    session,
                    ceremony: params['ceremony'],
                    response: params['response'],
                    keys: params['keys'],
                    proof: params['proof'],
                  ),
        ),
        'list': _is.MethodConnector(
          name: 'list',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['passkey'] as _in7apfl9.PasskeyEndpoint)
                  .list(session),
        ),
        'remove': _is.MethodConnector(
          name: 'remove',
          params: {
            'passkey': _is.ParameterDescription(
              name: 'passkey',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['passkey'] as _in7apfl9.PasskeyEndpoint).remove(
                    session,
                    passkey: params['passkey'],
                    proof: params['proof'],
                  ),
        ),
      },
    );
    connectors['passkeySignIn'] = _is.EndpointConnector(
      name: 'passkeySignIn',
      endpoint: endpoints['passkeySignIn']!,
      methodConnectors: {
        'begin': _is.MethodConnector(
          name: 'begin',
          params: {
            'instanceUrl': _is.ParameterDescription(
              name: 'instanceUrl',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['passkeySignIn']
                          as _iun9lepp.PasskeySignInEndpoint)
                      .begin(
                        session,
                        instanceUrl: params['instanceUrl'],
                      ),
        ),
        'complete': _is.MethodConnector(
          name: 'complete',
          params: {
            'ceremony': _is.ParameterDescription(
              name: 'ceremony',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'response': _is.ParameterDescription(
              name: 'response',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'instanceUrl': _is.ParameterDescription(
              name: 'instanceUrl',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['passkeySignIn']
                          as _iun9lepp.PasskeySignInEndpoint)
                      .complete(
                        session,
                        ceremony: params['ceremony'],
                        response: params['response'],
                        instanceUrl: params['instanceUrl'],
                      ),
        ),
      },
    );
    connectors['accountRecovery'] = _is.EndpointConnector(
      name: 'accountRecovery',
      endpoint: endpoints['accountRecovery']!,
      methodConnectors: {
        'resetAuthenticator': _is.MethodConnector(
          name: 'resetAuthenticator',
          params: {
            'challenge': _is.ParameterDescription(
              name: 'challenge',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'clientValue': _is.ParameterDescription(
              name: 'clientValue',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'clientProof': _is.ParameterDescription(
              name: 'clientProof',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue?>(),
              nullable: true,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'keyChallenge': _is.ParameterDescription(
              name: 'keyChallenge',
              type: _is.getType<_is.UuidValue?>(),
              nullable: true,
            ),
            'signature': _is.ParameterDescription(
              name: 'signature',
              type: _is.getType<_idt.ByteData?>(),
              nullable: true,
            ),
            'instanceUrl': _is.ParameterDescription(
              name: 'instanceUrl',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['accountRecovery']
                          as _ivnbjhab.AccountRecoveryEndpoint)
                      .resetAuthenticator(
                        session,
                        challenge: params['challenge'],
                        clientValue: params['clientValue'],
                        clientProof: params['clientProof'],
                        address: params['address'],
                        language: params['language'],
                        request: params['request'],
                        code: params['code'],
                        keyChallenge: params['keyChallenge'],
                        signature: params['signature'],
                        instanceUrl: params['instanceUrl'],
                      ),
        ),
        'beginKeyProof': _is.MethodConnector(
          name: 'beginKeyProof',
          params: {
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['accountRecovery']
                          as _ivnbjhab.AccountRecoveryEndpoint)
                      .beginKeyProof(
                        session,
                        address: params['address'],
                      ),
        ),
        'resetPassword': _is.MethodConnector(
          name: 'resetPassword',
          params: {
            'challenge': _is.ParameterDescription(
              name: 'challenge',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'signature': _is.ParameterDescription(
              name: 'signature',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'password': _is.ParameterDescription(
              name: 'password',
              type: _is.getType<_iph37ehv.NewPassword>(),
              nullable: false,
            ),
            'totpCode': _is.ParameterDescription(
              name: 'totpCode',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'recoveryCode': _is.ParameterDescription(
              name: 'recoveryCode',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'instanceUrl': _is.ParameterDescription(
              name: 'instanceUrl',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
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
                  (endpoints['accountRecovery']
                          as _ivnbjhab.AccountRecoveryEndpoint)
                      .resetPassword(
                        session,
                        challenge: params['challenge'],
                        signature: params['signature'],
                        password: params['password'],
                        totpCode: params['totpCode'],
                        recoveryCode: params['recoveryCode'],
                        instanceUrl: params['instanceUrl'],
                        address: params['address'],
                        language: params['language'],
                      ),
        ),
        'startAccountReset': _is.MethodConnector(
          name: 'startAccountReset',
          params: {
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['accountRecovery']
                          as _ivnbjhab.AccountRecoveryEndpoint)
                      .startAccountReset(
                        session,
                        address: params['address'],
                        language: params['language'],
                        request: params['request'],
                        code: params['code'],
                      ),
        ),
        'completeAccountReset': _is.MethodConnector(
          name: 'completeAccountReset',
          params: {
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'setup': _is.ParameterDescription(
              name: 'setup',
              type: _is.getType<_isdmounl.PasswordSetup>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['accountRecovery']
                          as _ivnbjhab.AccountRecoveryEndpoint)
                      .completeAccountReset(
                        session,
                        address: params['address'],
                        request: params['request'],
                        code: params['code'],
                        setup: params['setup'],
                      ),
        ),
      },
    );
    connectors['authenticator'] = _is.EndpointConnector(
      name: 'authenticator',
      endpoint: endpoints['authenticator']!,
      methodConnectors: {
        'enrol': _is.MethodConnector(
          name: 'enrol',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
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
                  (endpoints['authenticator']
                          as _i3xqawxj.AuthenticatorEndpoint)
                      .enrol(
                        session,
                        name: params['name'],
                        label: params['label'],
                      ),
        ),
        'confirm': _is.MethodConnector(
          name: 'confirm',
          params: {
            'authenticator': _is.ParameterDescription(
              name: 'authenticator',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['authenticator']
                          as _i3xqawxj.AuthenticatorEndpoint)
                      .confirm(
                        session,
                        authenticator: params['authenticator'],
                        code: params['code'],
                        proof: params['proof'],
                      ),
        ),
        'list': _is.MethodConnector(
          name: 'list',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['authenticator']
                          as _i3xqawxj.AuthenticatorEndpoint)
                      .list(session),
        ),
        'remove': _is.MethodConnector(
          name: 'remove',
          params: {
            'authenticator': _is.ParameterDescription(
              name: 'authenticator',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['authenticator']
                          as _i3xqawxj.AuthenticatorEndpoint)
                      .remove(
                        session,
                        authenticator: params['authenticator'],
                        proof: params['proof'],
                      ),
        ),
        'newRecoveryCodes': _is.MethodConnector(
          name: 'newRecoveryCodes',
          params: {
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['authenticator']
                          as _i3xqawxj.AuthenticatorEndpoint)
                      .newRecoveryCodes(
                        session,
                        proof: params['proof'],
                      ),
        ),
      },
    );
    connectors['password'] = _is.EndpointConnector(
      name: 'password',
      endpoint: endpoints['password']!,
      methodConnectors: {
        'set': _is.MethodConnector(
          name: 'set',
          params: {
            'setup': _is.ParameterDescription(
              name: 'setup',
              type: _is.getType<_isdmounl.PasswordSetup>(),
              nullable: false,
            ),
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue?>(),
              nullable: true,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'handle': _is.ParameterDescription(
              name: 'handle',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['password'] as _ig7fyg1b.PasswordEndpoint).set(
                    session,
                    setup: params['setup'],
                    request: params['request'],
                    code: params['code'],
                    handle: params['handle'],
                  ),
        ),
        'beginChange': _is.MethodConnector(
          name: 'beginChange',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['password'] as _ig7fyg1b.PasswordEndpoint)
                  .beginChange(session),
        ),
        'change': _is.MethodConnector(
          name: 'change',
          params: {
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
            'password': _is.ParameterDescription(
              name: 'password',
              type: _is.getType<_iph37ehv.NewPassword>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['password'] as _ig7fyg1b.PasswordEndpoint).change(
                    session,
                    proof: params['proof'],
                    password: params['password'],
                  ),
        ),
        'callOffResets': _is.MethodConnector(
          name: 'callOffResets',
          params: {
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['password'] as _ig7fyg1b.PasswordEndpoint)
                  .callOffResets(
                    session,
                    proof: params['proof'],
                  ),
        ),
        'setRecoveryKeys': _is.MethodConnector(
          name: 'setRecoveryKeys',
          params: {
            'proof': _is.ParameterDescription(
              name: 'proof',
              type: _is.getType<_i04m3nf2.OwnerProof>(),
              nullable: false,
            ),
            'recoveryKeys': _is.ParameterDescription(
              name: 'recoveryKeys',
              type: _is.getType<_ialil4cj.WrappedKeys>(),
              nullable: false,
            ),
            'recoveryProofKey': _is.ParameterDescription(
              name: 'recoveryProofKey',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['password'] as _ig7fyg1b.PasswordEndpoint)
                  .setRecoveryKeys(
                    session,
                    proof: params['proof'],
                    recoveryKeys: params['recoveryKeys'],
                    recoveryProofKey: params['recoveryProofKey'],
                  ),
        ),
        'dismissSessionEndedWarning': _is.MethodConnector(
          name: 'dismissSessionEndedWarning',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['password'] as _ig7fyg1b.PasswordEndpoint)
                  .dismissSessionEndedWarning(session),
        ),
      },
    );
    connectors['passwordSignIn'] = _is.EndpointConnector(
      name: 'passwordSignIn',
      endpoint: endpoints['passwordSignIn']!,
      methodConnectors: {
        'begin': _is.MethodConnector(
          name: 'begin',
          params: {
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['passwordSignIn']
                          as _ik13m562.PasswordSignInEndpoint)
                      .begin(
                        session,
                        address: params['address'],
                      ),
        ),
        'complete': _is.MethodConnector(
          name: 'complete',
          params: {
            'challenge': _is.ParameterDescription(
              name: 'challenge',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'clientValue': _is.ParameterDescription(
              name: 'clientValue',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'clientProof': _is.ParameterDescription(
              name: 'clientProof',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'totpCode': _is.ParameterDescription(
              name: 'totpCode',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'recoveryCode': _is.ParameterDescription(
              name: 'recoveryCode',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue?>(),
              nullable: true,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String?>(),
              nullable: true,
            ),
            'instanceUrl': _is.ParameterDescription(
              name: 'instanceUrl',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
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
                  (endpoints['passwordSignIn']
                          as _ik13m562.PasswordSignInEndpoint)
                      .complete(
                        session,
                        challenge: params['challenge'],
                        clientValue: params['clientValue'],
                        clientProof: params['clientProof'],
                        totpCode: params['totpCode'],
                        recoveryCode: params['recoveryCode'],
                        request: params['request'],
                        code: params['code'],
                        instanceUrl: params['instanceUrl'],
                        address: params['address'],
                        language: params['language'],
                      ),
        ),
        'checkHandle': _is.MethodConnector(
          name: 'checkHandle',
          params: {
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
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
                  (endpoints['passwordSignIn']
                          as _ik13m562.PasswordSignInEndpoint)
                      .checkHandle(
                        session,
                        request: params['request'],
                        handle: params['handle'],
                      ),
        ),
        'signUp': _is.MethodConnector(
          name: 'signUp',
          params: {
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'setup': _is.ParameterDescription(
              name: 'setup',
              type: _is.getType<_isdmounl.PasswordSetup>(),
              nullable: false,
            ),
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
                  (endpoints['passwordSignIn']
                          as _ik13m562.PasswordSignInEndpoint)
                      .signUp(
                        session,
                        request: params['request'],
                        code: params['code'],
                        setup: params['setup'],
                        handle: params['handle'],
                      ),
        ),
      },
    );
    connectors['profile'] = _is.EndpointConnector(
      name: 'profile',
      endpoint: endpoints['profile']!,
      methodConnectors: {
        'mine': _is.MethodConnector(
          name: 'mine',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['profile'] as _i6ky944g.ProfileEndpoint)
                  .mine(session),
        ),
        'save': _is.MethodConnector(
          name: 'save',
          params: {
            'handle': _is.ParameterDescription(
              name: 'handle',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'displayName': _is.ParameterDescription(
              name: 'displayName',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'bio': _is.ParameterDescription(
              name: 'bio',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'links': _is.ParameterDescription(
              name: 'links',
              type: _is.getType<List<String>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['profile'] as _i6ky944g.ProfileEndpoint).save(
                    session,
                    params['handle'],
                    params['displayName'],
                    params['bio'],
                    params['links'],
                  ),
        ),
        'checkLinks': _is.MethodConnector(
          name: 'checkLinks',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['profile'] as _i6ky944g.ProfileEndpoint)
                  .checkLinks(session),
        ),
        'checkHandle': _is.MethodConnector(
          name: 'checkHandle',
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
              ) async => (endpoints['profile'] as _i6ky944g.ProfileEndpoint)
                  .checkHandle(
                    session,
                    params['handle'],
                  ),
        ),
        'setAvatar': _is.MethodConnector(
          name: 'setAvatar',
          params: {
            'png': _is.ParameterDescription(
              name: 'png',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['profile'] as _i6ky944g.ProfileEndpoint).setAvatar(
                    session,
                    params['png'],
                  ),
        ),
        'removeAvatar': _is.MethodConnector(
          name: 'removeAvatar',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['profile'] as _i6ky944g.ProfileEndpoint)
                  .removeAvatar(session),
        ),
        'remove': _is.MethodConnector(
          name: 'remove',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['profile'] as _i6ky944g.ProfileEndpoint)
                  .remove(session),
        ),
      },
    );
    connectors['profiles'] = _is.EndpointConnector(
      name: 'profiles',
      endpoint: endpoints['profiles']!,
      methodConnectors: {
        'byHandle': _is.MethodConnector(
          name: 'byHandle',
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
              ) async => (endpoints['profiles'] as _i6ky944g.ProfilesEndpoint)
                  .byHandle(
                    session,
                    params['handle'],
                  ),
        ),
      },
    );
    connectors['push'] = _is.EndpointConnector(
      name: 'push',
      endpoint: endpoints['push']!,
      methodConnectors: {
        'vapidKey': _is.MethodConnector(
          name: 'vapidKey',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['push'] as _ii21ahkp.PushEndpoint).vapidKey(
                session,
              ),
        ),
        'register': _is.MethodConnector(
          name: 'register',
          params: {
            'registration': _is.ParameterDescription(
              name: 'registration',
              type: _is.getType<_imxnw9g1.PushRegistration>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['push'] as _ii21ahkp.PushEndpoint).register(
                session,
                params['registration'],
              ),
        ),
        'forget': _is.MethodConnector(
          name: 'forget',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['push'] as _ii21ahkp.PushEndpoint).forget(session),
        ),
        'changes': _is.MethodStreamConnector(
          name: 'changes',
          params: {},
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call: (
            _is.Session session,
            Map<String, dynamic> params,
            Map<String, Stream> streamParams,
          ) => (endpoints['push'] as _ii21ahkp.PushEndpoint).changes(session),
        ),
      },
    );
    connectors['sharedSpace'] = _is.EndpointConnector(
      name: 'sharedSpace',
      endpoint: endpoints['sharedSpace']!,
      methodConnectors: {
        'create': _is.MethodConnector(
          name: 'create',
          params: {
            'kind': _is.ParameterDescription(
              name: 'kind',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .create(
                        session,
                        params['kind'],
                      ),
        ),
        'mine': _is.MethodConnector(
          name: 'mine',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .mine(session),
        ),
        'markSeen': _is.MethodConnector(
          name: 'markSeen',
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
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .markSeen(
                        session,
                        params['space'],
                      ),
        ),
        'members': _is.MethodConnector(
          name: 'members',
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
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .members(
                        session,
                        params['space'],
                      ),
        ),
        'invite': _is.MethodConnector(
          name: 'invite',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'handle': _is.ParameterDescription(
              name: 'handle',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'role': _is.ParameterDescription(
              name: 'role',
              type: _is.getType<_i78pe7fq.SharedSpaceRole>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .invite(
                        session,
                        params['space'],
                        params['handle'],
                        params['role'],
                      ),
        ),
        'invitations': _is.MethodConnector(
          name: 'invitations',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .invitations(session),
        ),
        'join': _is.MethodConnector(
          name: 'join',
          params: {
            'invitation': _is.ParameterDescription(
              name: 'invitation',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .join(
                        session,
                        params['invitation'],
                      ),
        ),
        'decline': _is.MethodConnector(
          name: 'decline',
          params: {
            'invitation': _is.ParameterDescription(
              name: 'invitation',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .decline(
                        session,
                        params['invitation'],
                      ),
        ),
        'inviteByEmail': _is.MethodConnector(
          name: 'inviteByEmail',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'address': _is.ParameterDescription(
              name: 'address',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'role': _is.ParameterDescription(
              name: 'role',
              type: _is.getType<_i78pe7fq.SharedSpaceRole>(),
              nullable: false,
            ),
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
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .inviteByEmail(
                        session,
                        params['space'],
                        params['address'],
                        params['role'],
                        params['language'],
                      ),
        ),
        'preview': _is.MethodConnector(
          name: 'preview',
          params: {
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .preview(
                        session,
                        params['token'],
                      ),
        ),
        'acceptEmailInvitation': _is.MethodConnector(
          name: 'acceptEmailInvitation',
          params: {
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'request': _is.ParameterDescription(
              name: 'request',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .acceptEmailInvitation(
                        session,
                        params['token'],
                        params['request'],
                        params['code'],
                      ),
        ),
        'joinLink': _is.MethodConnector(
          name: 'joinLink',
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
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .joinLink(
                        session,
                        params['space'],
                      ),
        ),
        'setJoinLink': _is.MethodConnector(
          name: 'setJoinLink',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'on': _is.ParameterDescription(
              name: 'on',
              type: _is.getType<bool>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .setJoinLink(
                        session,
                        params['space'],
                        params['on'],
                      ),
        ),
        'joinByLink': _is.MethodConnector(
          name: 'joinByLink',
          params: {
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .joinByLink(
                        session,
                        params['token'],
                      ),
        ),
        'setRole': _is.MethodConnector(
          name: 'setRole',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'member': _is.ParameterDescription(
              name: 'member',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'role': _is.ParameterDescription(
              name: 'role',
              type: _is.getType<_i78pe7fq.SharedSpaceRole>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .setRole(
                        session,
                        params['space'],
                        params['member'],
                        params['role'],
                      ),
        ),
        'remove': _is.MethodConnector(
          name: 'remove',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'member': _is.ParameterDescription(
              name: 'member',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .remove(
                        session,
                        params['space'],
                        params['member'],
                      ),
        ),
        'handOn': _is.MethodConnector(
          name: 'handOn',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'member': _is.ParameterDescription(
              name: 'member',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .handOn(
                        session,
                        params['space'],
                        params['member'],
                      ),
        ),
        'leave': _is.MethodConnector(
          name: 'leave',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'nextOwner': _is.ParameterDescription(
              name: 'nextOwner',
              type: _is.getType<_is.UuidValue?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .leave(
                        session,
                        params['space'],
                        nextOwner: params['nextOwner'],
                      ),
        ),
        'delete': _is.MethodConnector(
          name: 'delete',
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
              ) async =>
                  (endpoints['sharedSpace'] as _i858tn7r.SharedSpaceEndpoint)
                      .delete(
                        session,
                        params['space'],
                      ),
        ),
      },
    );
    connectors['sharedSpaceKeys'] = _is.EndpointConnector(
      name: 'sharedSpaceKeys',
      endpoint: endpoints['sharedSpaceKeys']!,
      methodConnectors: {
        'memberKeys': _is.MethodConnector(
          name: 'memberKeys',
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
              ) async =>
                  (endpoints['sharedSpaceKeys']
                          as _izzpx5a5.SharedSpaceKeysEndpoint)
                      .memberKeys(
                        session,
                        params['space'],
                      ),
        ),
        'keysNeeded': _is.MethodConnector(
          name: 'keysNeeded',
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
              ) async =>
                  (endpoints['sharedSpaceKeys']
                          as _izzpx5a5.SharedSpaceKeysEndpoint)
                      .keysNeeded(
                        session,
                        params['space'],
                      ),
        ),
        'seal': _is.MethodConnector(
          name: 'seal',
          params: {
            'space': _is.ParameterDescription(
              name: 'space',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'keys': _is.ParameterDescription(
              name: 'keys',
              type: _is.getType<List<_ijzjhdz2.SharedSpaceSealedKey>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sharedSpaceKeys']
                          as _izzpx5a5.SharedSpaceKeysEndpoint)
                      .seal(
                        session,
                        params['space'],
                        params['keys'],
                      ),
        ),
        'rollDue': _is.MethodConnector(
          name: 'rollDue',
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
              ) async =>
                  (endpoints['sharedSpaceKeys']
                          as _izzpx5a5.SharedSpaceKeysEndpoint)
                      .rollDue(
                        session,
                        params['space'],
                      ),
        ),
        'mine': _is.MethodConnector(
          name: 'mine',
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
              ) async =>
                  (endpoints['sharedSpaceKeys']
                          as _izzpx5a5.SharedSpaceKeysEndpoint)
                      .mine(
                        session,
                        params['space'],
                      ),
        ),
      },
    );
  }
}
