import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:http/http.dart' as http;
import 'package:serverpod/serverpod.dart';

/// The instance's register as a member asks it (ADR 0016): over HTTP, at
/// its web server's [register] address, with the instance's shared [secret]
/// (`register_protocol.dart`). Refusals come back as the exceptions the
/// register threw; anything else failing as [RegisterUnavailableException].
final class RemoteRegister implements AccountRegister {
  RemoteRegister(
    this.register, {
    required this.secret,
    http.Client Function()? client,
  }) : _client = client ?? http.Client.new;

  /// The register's web server.
  final Uri register;

  /// The instance's shared secret.
  final String secret;

  final http.Client Function() _client;

  /// How long the register may take: a mail or a link check is in some
  /// answers.
  static const timeout = Duration(seconds: 30);

  Future<Map<String, Object?>> _ask(
    String operation,
    Map<String, Object?> arguments,
  ) async {
    final client = _client();
    try {
      final response = await client
          .post(
            register.resolve('$registerPath/$operation'),
            headers: {
              'authorization': 'Bearer $secret',
              'content-type': 'application/json',
            },
            body: jsonEncode(arguments),
          )
          .timeout(timeout);
      final Object? body;
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw RegisterUnavailableException(
          '$operation: ${response.statusCode}, not JSON',
        );
      }
      switch ((response.statusCode, body)) {
        case (200, final Map<String, Object?> answer):
          return answer;
        case (409, {'refusal': final refusal}):
          throw refusalFrom(refusal) ??
              RegisterUnavailableException(
                '$operation: a refusal unknown here',
              );
        case (404, {'notFound': 'profile'}):
          throw ProfileNotFoundException(what: 'profile');
        default:
          throw RegisterUnavailableException(
            '$operation: ${response.statusCode}',
          );
      }
    } on RegisterUnavailableException {
      rethrow;
    } on Exception catch (error) {
      if (refusalJson(error) != null || error is ProfileNotFoundException) {
        rethrow;
      }
      throw RegisterUnavailableException('$operation: ${error.runtimeType}');
    } finally {
      client.close();
    }
  }

  static Profile? _profile(Object? json) => switch (json) {
    final Map<String, Object?> profile => Profile.fromJson(profile),
    _ => null,
  };

  static UuidValue? _id(Object? json) =>
      json is String ? UuidValue.withValidation(json) : null;

  static String _bytes(ByteData bytes) => base64Encode(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );

  /// The model [read] makes of the answer's [name]; the register failing
  /// where it isn't one.
  static T _model<T>(
    String operation,
    Map<String, Object?> answer,
    String name,
    T Function(Map<String, dynamic> json) read,
  ) => switch (answer[name]) {
    final Map<String, Object?> json => read(json),
    _ => throw RegisterUnavailableException('$operation: no answer'),
  };

  static List<String> _strings(String operation, Object? json) =>
      switch (json) {
        final List<Object?> values when values.every((v) => v is String) =>
          values.cast<String>(),
        _ => throw RegisterUnavailableException('$operation: no answer'),
      };

  @override
  Future<Profile?> profileOf(Session session, UuidValue person) async =>
      _profile(
        (await _ask(RegisterOperation.profileOf, {
          'person': person.uuid,
        }))['profile'],
      );

  @override
  Future<Map<UuidValue, Profile>> profilesOf(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    final answer = await _ask(RegisterOperation.profilesOf, {
      'people': [for (final person in people) person.uuid],
    });
    return {
      if (answer['profiles'] case final Map<String, Object?> profiles)
        for (final MapEntry(:key, :value) in profiles.entries)
          UuidValue.withValidation(key): _profile(value)!,
    };
  }

  @override
  Future<Map<UuidValue, AccountPublicKeys>> publicKeysOf(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    final answer = await _ask(RegisterOperation.publicKeysOf, {
      'people': [for (final person in people) person.uuid],
    });
    ByteData bytes(Object? value) => switch (value) {
      final String text => ByteData.sublistView(base64Decode(text)),
      _ => throw RegisterUnavailableException('publicKeysOf: no keys'),
    };
    return {
      if (answer['keys'] case final Map<String, Object?> keys)
        for (final MapEntry(:key, :value) in keys.entries)
          if (value case final Map<String, Object?> pair)
            UuidValue.withValidation(key): AccountPublicKeys(
              encryption: bytes(pair['encryption']),
              signing: bytes(pair['signing']),
            ),
    };
  }

  @override
  Future<Profile?> profileByHandle(Session session, String handle) async =>
      _profile(
        (await _ask(RegisterOperation.profileByHandle, {
          'handle': handle,
        }))['profile'],
      );

  @override
  Future<UuidValue?> personWithHandle(Session session, String handle) async =>
      _id(
        (await _ask(RegisterOperation.personWithHandle, {
          'handle': handle,
        }))['person'],
      );

  @override
  Future<Profile> saveProfile(
    Session session,
    UuidValue person, {
    required String handle,
    required String displayName,
    required String bio,
    required List<String> links,
    String? network,
  }) async => _profile(
    (await _ask(RegisterOperation.saveProfile, {
      'person': person.uuid,
      'handle': handle,
      'displayName': displayName,
      'bio': bio,
      'links': links,
      'network': network,
    }))['profile'],
  )!;

  @override
  Future<ProfileRefusal?> checkHandle(
    Session session,
    UuidValue person,
    String handle, {
    required String network,
  }) async => switch ((await _ask(RegisterOperation.checkHandle, {
    'person': person.uuid,
    'handle': handle,
    'network': network,
  }))['refusal']) {
    final String reason => ProfileRefusal.values.asNameMap()[reason],
    _ => null,
  };

  @override
  Future<Profile> checkLinks(Session session, UuidValue person) async =>
      _profile(
        (await _ask(RegisterOperation.checkLinks, {
          'person': person.uuid,
        }))['profile'],
      )!;

  @override
  Future<Profile> setAvatar(
    Session session,
    UuidValue person,
    ByteData png,
  ) async => _profile(
    (await _ask(RegisterOperation.setAvatar, {
      'person': person.uuid,
      'png': base64Encode(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
      ),
    }))['profile'],
  )!;

  @override
  Future<Profile> removeAvatar(Session session, UuidValue person) async =>
      _profile(
        (await _ask(RegisterOperation.removeAvatar, {
          'person': person.uuid,
        }))['profile'],
      )!;

  @override
  Future<Profile?> removeProfile(Session session, UuidValue person) async =>
      _profile(
        (await _ask(RegisterOperation.removeProfile, {
          'person': person.uuid,
        }))['profile'],
      );

  @override
  Future<void> fixHandle(Session session, UuidValue person) =>
      _ask(RegisterOperation.fixHandle, {'person': person.uuid});

  @override
  Future<bool> emailSignInOffered(Session session) async =>
      (await _ask(RegisterOperation.emailSignInOffered, const {}))['offered'] ==
      true;

  @override
  Future<UuidValue> sendSignInCode(
    Session session, {
    required String address,
    required String language,
    required EmailCodePurpose purpose,
    required String network,
  }) async => _id(
    (await _ask(RegisterOperation.sendSignInCode, {
      'address': address,
      'language': language,
      'purpose': purpose.name,
      'network': network,
    }))['request'],
  )!;

  @override
  Future<String> sendSpaceInvitation(
    Session session, {
    required String address,
    required String language,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String network,
  }) async =>
      (await _ask(RegisterOperation.sendSpaceInvitation, {
            'address': address,
            'language': language,
            'inviter': inviter,
            'app': app,
            'link': '$link',
            'lapsesAt': lapsesAt.toUtc().toIso8601String(),
            'network': network,
          }))['addressHash']!
          as String;

  @override
  Future<String> proveAddressCode(
    Session session, {
    required UuidValue request,
    required String code,
    required EmailCodePurpose purpose,
  }) async =>
      (await _ask(RegisterOperation.proveAddressCode, {
            'request': request.uuid,
            'code': code,
            'purpose': purpose.name,
          }))['addressHash']!
          as String;

  @override
  Future<SignInWays> signInWaysOf(Session session, UuidValue person) async =>
      switch ((await _ask(RegisterOperation.signInWaysOf, {
        'person': person.uuid,
      }))['ways']) {
        final Map<String, Object?> ways => SignInWays.fromJson(ways),
        _ => throw RegisterUnavailableException(
          '${RegisterOperation.signInWaysOf}: no answer',
        ),
      };

  @override
  Future<void> noteSessionEndedForProofs(Session session, UuidValue person) =>
      _ask(RegisterOperation.noteSessionEndedForProofs, {
        'person': person.uuid,
      });

  @override
  Future<void> dismissSessionEndedWarning(
    Session session,
    UuidValue person, {
    required DateTime? sessionMadeAt,
  }) => _ask(RegisterOperation.dismissSessionEndedWarning, {
    'person': person.uuid,
    'sessionMadeAt': sessionMadeAt?.toUtc().toIso8601String(),
  });

  @override
  Future<bool> passwordSignInOffered(Session session) async =>
      (await _ask(
        RegisterOperation.passwordSignInOffered,
        const {},
      ))['offered'] ==
      true;

  @override
  Future<void> setPassword(
    Session session, {
    required UuidValue person,
    required PasswordSetup setup,
    UuidValue? request,
    String? code,
    String? handle,
    required String network,
    UuidValue? keepSession,
  }) => _ask(RegisterOperation.setPassword, {
    'person': person.uuid,
    'setup': setup.toJson(),
    'request': request?.uuid,
    'code': code,
    'handle': handle,
    'network': network,
    'keepSession': keepSession?.uuid,
  });

  @override
  Future<PasswordChallenge> beginPasswordSignIn(
    Session session, {
    required String address,
    required String network,
  }) async => _model<PasswordChallenge>(
    RegisterOperation.beginPasswordSignIn,
    await _ask(RegisterOperation.beginPasswordSignIn, {
      'address': address,
      'network': network,
    }),
    'challenge',
    PasswordChallenge.fromJson,
  );

  @override
  Future<PasswordProof> completePasswordSignIn(
    Session session, {
    required UuidValue challenge,
    required ByteData clientValue,
    required ByteData clientProof,
    String? totpCode,
    String? recoveryCode,
    UuidValue? request,
    String? code,
    required String instanceUrl,
    required String address,
    required String language,
  }) async => _model<PasswordProof>(
    RegisterOperation.completePasswordSignIn,
    await _ask(RegisterOperation.completePasswordSignIn, {
      'instanceUrl': instanceUrl,
      'address': address,
      'language': language,
      'challenge': challenge.uuid,
      'clientValue': _bytes(clientValue),
      'clientProof': _bytes(clientProof),
      'totpCode': totpCode,
      'recoveryCode': recoveryCode,
      'request': request?.uuid,
      'code': code,
    }),
    'proof',
    PasswordProof.fromJson,
  );

  @override
  Future<ProfileRefusal?> checkSignUpHandle(
    Session session, {
    required UuidValue request,
    required String handle,
    required String network,
  }) async => switch ((await _ask(RegisterOperation.checkSignUpHandle, {
    'request': request.uuid,
    'handle': handle,
    'network': network,
  }))['refusal']) {
    final String reason => ProfileRefusal.values.asNameMap()[reason],
    _ => null,
  };

  @override
  Future<UuidValue> signUpWithCode(
    Session session, {
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
    required String handle,
    required String network,
  }) async =>
      _id(
        (await _ask(RegisterOperation.signUpWithCode, {
          'request': request.uuid,
          'code': code,
          'setup': setup.toJson(),
          'handle': handle,
          'network': network,
        }))['account'],
      ) ??
      (throw RegisterUnavailableException(
        '${RegisterOperation.signUpWithCode}: no answer',
      ));

  @override
  Future<AuthenticatorEnrolment> enrolAuthenticator(
    Session session, {
    required UuidValue person,
    required String name,
    required String label,
  }) async => _model<AuthenticatorEnrolment>(
    RegisterOperation.enrolAuthenticator,
    await _ask(RegisterOperation.enrolAuthenticator, {
      'person': person.uuid,
      'name': name,
      'label': label,
    }),
    'enrolment',
    AuthenticatorEnrolment.fromJson,
  );

  @override
  Future<List<String>> confirmAuthenticator(
    Session session, {
    required UuidValue person,
    required UuidValue authenticator,
    required String code,
    OwnerProof? proof,
  }) async => _strings(
    RegisterOperation.confirmAuthenticator,
    (await _ask(RegisterOperation.confirmAuthenticator, {
      'person': person.uuid,
      'authenticator': authenticator.uuid,
      'code': code,
      'proof': proof?.toJson(),
    }))['recoveryCodes'],
  );

  @override
  Future<List<Authenticator>> authenticatorsOf(
    Session session,
    UuidValue person,
  ) async => switch ((await _ask(RegisterOperation.authenticatorsOf, {
    'person': person.uuid,
  }))['authenticators']) {
    final List<Object?> authenticators => [
      for (final authenticator in authenticators)
        if (authenticator case final Map<String, Object?> json)
          Authenticator.fromJson(json),
    ],
    _ => throw RegisterUnavailableException(
      '${RegisterOperation.authenticatorsOf}: no answer',
    ),
  };

  @override
  Future<void> removeAuthenticator(
    Session session, {
    required UuidValue person,
    required UuidValue authenticator,
    OwnerProof? proof,
  }) => _ask(RegisterOperation.removeAuthenticator, {
    'person': person.uuid,
    'authenticator': authenticator.uuid,
    'proof': proof?.toJson(),
  });

  @override
  Future<List<String>> newRecoveryCodes(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
  }) async => _strings(
    RegisterOperation.newRecoveryCodes,
    (await _ask(RegisterOperation.newRecoveryCodes, {
      'person': person.uuid,
      'proof': proof.toJson(),
    }))['recoveryCodes'],
  );

  @override
  Future<PasskeyOptions> beginPasskeySignIn(
    Session session, {
    required PasskeyRelyingParty party,
    required String network,
  }) async => _model<PasskeyOptions>(
    RegisterOperation.beginPasskeySignIn,
    await _ask(RegisterOperation.beginPasskeySignIn, {
      'party': party.toJson(),
      'network': network,
    }),
    'options',
    PasskeyOptions.fromJson,
  );

  @override
  Future<PasskeyProof> completePasskeySignIn(
    Session session, {
    required PasskeyRelyingParty party,
    required UuidValue ceremony,
    required String response,
  }) async => _model<PasskeyProof>(
    RegisterOperation.completePasskeySignIn,
    await _ask(RegisterOperation.completePasskeySignIn, {
      'party': party.toJson(),
      'ceremony': ceremony.uuid,
      'response': response,
    }),
    'proof',
    PasskeyProof.fromJson,
  );

  @override
  Future<PasskeyOptions> beginPasskey(
    Session session, {
    required UuidValue person,
    required PasskeyRelyingParty party,
  }) async => _model<PasskeyOptions>(
    RegisterOperation.beginPasskey,
    await _ask(RegisterOperation.beginPasskey, {
      'person': person.uuid,
      'party': party.toJson(),
    }),
    'options',
    PasskeyOptions.fromJson,
  );

  @override
  Future<Passkey> addPasskey(
    Session session, {
    required UuidValue person,
    required PasskeyRelyingParty party,
    required UuidValue ceremony,
    required String response,
    required WrappedKeys keys,
    required OwnerProof proof,
  }) async => _model<Passkey>(
    RegisterOperation.addPasskey,
    await _ask(RegisterOperation.addPasskey, {
      'person': person.uuid,
      'party': party.toJson(),
      'ceremony': ceremony.uuid,
      'response': response,
      'keys': keys.toJson(),
      'proof': proof.toJson(),
    }),
    'passkey',
    Passkey.fromJson,
  );

  @override
  Future<List<Passkey>> passkeysOf(Session session, UuidValue person) async =>
      switch ((await _ask(RegisterOperation.passkeysOf, {
        'person': person.uuid,
      }))['passkeys']) {
        final List<Object?> passkeys => [
          for (final passkey in passkeys)
            if (passkey case final Map<String, Object?> json)
              Passkey.fromJson(json),
        ],
        _ => throw RegisterUnavailableException(
          '${RegisterOperation.passkeysOf}: no answer',
        ),
      };

  @override
  Future<void> removePasskey(
    Session session, {
    required UuidValue person,
    required UuidValue passkey,
    required OwnerProof proof,
  }) => _ask(RegisterOperation.removePasskey, {
    'person': person.uuid,
    'passkey': passkey.uuid,
    'proof': proof.toJson(),
  });

  @override
  Future<ResetPending> resetAuthenticator(
    Session session, {
    required UuidValue challenge,
    required ByteData clientValue,
    required ByteData clientProof,
    required String address,
    required String language,
    UuidValue? request,
    String? code,
    UuidValue? keyChallenge,
    ByteData? signature,
    required String instanceUrl,
  }) async => _model<ResetPending>(
    RegisterOperation.resetAuthenticator,
    await _ask(RegisterOperation.resetAuthenticator, {
      'instanceUrl': instanceUrl,
      'challenge': challenge.uuid,
      'clientValue': _bytes(clientValue),
      'clientProof': _bytes(clientProof),
      'address': address,
      'language': language,
      'request': request?.uuid,
      'code': code,
      'keyChallenge': keyChallenge?.uuid,
      'signature': signature == null ? null : _bytes(signature),
    }),
    'pending',
    ResetPending.fromJson,
  );

  @override
  Future<KeyProofChallenge> beginKeyProof(
    Session session, {
    required String address,
    required String network,
  }) async => _model<KeyProofChallenge>(
    RegisterOperation.beginKeyProof,
    await _ask(RegisterOperation.beginKeyProof, {
      'address': address,
      'network': network,
    }),
    'challenge',
    KeyProofChallenge.fromJson,
  );

  @override
  Future<AccountSessionsEnded> resetPasswordWithPhrase(
    Session session, {
    required UuidValue challenge,
    required ByteData signature,
    required NewPassword password,
    String? totpCode,
    String? recoveryCode,
    required String instanceUrl,
    required String address,
    required String language,
  }) async => _sessionsEnded(
    RegisterOperation.resetPasswordWithPhrase,
    await _ask(RegisterOperation.resetPasswordWithPhrase, {
      'instanceUrl': instanceUrl,
      'address': address,
      'language': language,
      'challenge': challenge.uuid,
      'signature': _bytes(signature),
      'password': password.toJson(),
      'totpCode': totpCode,
      'recoveryCode': recoveryCode,
    }),
  );

  /// The account and the moment its sessions ended, as the register answered
  /// [operation]; the register failing where they aren't.
  static AccountSessionsEnded _sessionsEnded(
    String operation,
    Map<String, Object?> answer,
  ) => switch ((
    _id(answer['account']),
    answer['endedBefore'] is String
        ? DateTime.tryParse(answer['endedBefore']! as String)
        : null,
  )) {
    (final account?, final endedBefore?) => (
      account: account,
      endedBefore: endedBefore.toUtc(),
    ),
    _ => throw RegisterUnavailableException('$operation: no answer'),
  };

  @override
  Future<ResetPending> startAccountReset(
    Session session, {
    required String address,
    required String language,
    required UuidValue request,
    required String code,
  }) async => _model<ResetPending>(
    RegisterOperation.startAccountReset,
    await _ask(RegisterOperation.startAccountReset, {
      'address': address,
      'language': language,
      'request': request.uuid,
      'code': code,
    }),
    'pending',
    ResetPending.fromJson,
  );

  @override
  Future<AccountSessionsEnded> completeAccountReset(
    Session session, {
    required String address,
    required UuidValue request,
    required String code,
    required PasswordSetup setup,
  }) async => _sessionsEnded(
    RegisterOperation.completeAccountReset,
    await _ask(RegisterOperation.completeAccountReset, {
      'address': address,
      'request': request.uuid,
      'code': code,
      'setup': setup.toJson(),
    }),
  );

  @override
  Future<PasswordChallenge> beginPasswordChange(
    Session session, {
    required UuidValue person,
  }) async => _model<PasswordChallenge>(
    RegisterOperation.beginPasswordChange,
    await _ask(RegisterOperation.beginPasswordChange, {'person': person.uuid}),
    'challenge',
    PasswordChallenge.fromJson,
  );

  @override
  Future<void> changePassword(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
    required NewPassword password,
    UuidValue? keepSession,
  }) => _ask(RegisterOperation.changePassword, {
    'person': person.uuid,
    'proof': proof.toJson(),
    'password': password.toJson(),
    'keepSession': keepSession?.uuid,
  });

  @override
  Future<void> callOffResets(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
  }) => _ask(RegisterOperation.callOffResets, {
    'person': person.uuid,
    'proof': proof.toJson(),
  });

  @override
  Future<void> setRecoveryKeys(
    Session session, {
    required UuidValue person,
    required OwnerProof proof,
    required WrappedKeys recoveryKeys,
    required ByteData recoveryProofKey,
  }) => _ask(RegisterOperation.setRecoveryKeys, {
    'person': person.uuid,
    'proof': proof.toJson(),
    'recoveryKeys': recoveryKeys.toJson(),
    'recoveryProofKey': _bytes(recoveryProofKey),
  });

  @override
  Future<void> deleteAccount(
    Session session,
    UuidValue person, {
    DeletionProof? proof,
  }) => _ask(RegisterOperation.deleteAccount, {
    'person': person.uuid,
    'proof': proof?.toJson(),
  });

  @override
  Future<Set<UuidValue>> knownAccounts(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    final answer = await _ask(RegisterOperation.knownAccounts, {
      'people': [for (final person in people) person.uuid],
    });
    return {
      if (answer['known'] case final List<Object?> known)
        for (final person in known) ?_id(person),
    };
  }

  @override
  Future<SignUpMode> signUpMode(Session session) async =>
      switch ((await _ask(RegisterOperation.signUpMode, const {}))['mode']) {
        final String mode => SignUpMode.values.asNameMap()[mode],
        _ => null,
      } ??
      (throw RegisterUnavailableException(
        '${RegisterOperation.signUpMode}: no answer',
      ));

  @override
  Future<AccountWaitingException?> waitOf(
    Session session,
    UuidValue account,
  ) async => switch ((await _ask(RegisterOperation.waitOf, {
    'account': account.uuid,
  }))['waiting']) {
    final Map<String, Object?> waiting => AccountWaitingException.fromJson(
      waiting,
    ),
    _ => null,
  };

  @override
  Future<WaitingState> lookWhileWaiting(Session session, String pass) async =>
      switch ((await _ask(RegisterOperation.lookWhileWaiting, {
        'pass': pass,
      }))['state']) {
        final String state => WaitingState.values.asNameMap()[state],
        _ => null,
      } ??
      (throw RegisterUnavailableException(
        '${RegisterOperation.lookWhileWaiting}: no answer',
      ));

  @override
  Future<bool> deleteWaitingAccount(Session session, String pass) async =>
      (await _ask(RegisterOperation.deleteWaitingAccount, {
        'pass': pass,
      }))['deleted'] ==
      true;

  @override
  Future<void> forgetWaitingPass(Session session, String pass) async {
    await _ask(RegisterOperation.forgetWaitingPass, {'pass': pass});
  }

  @override
  Future<UuidValue> accountWaitingFirstAuthenticator(
    Session session,
    String pass,
  ) async =>
      _id(
        (await _ask(RegisterOperation.accountWaitingFirstAuthenticator, {
          'pass': pass,
        }))['account'],
      ) ??
      (throw RegisterUnavailableException(
        '${RegisterOperation.accountWaitingFirstAuthenticator}: no answer',
      ));

  @override
  Future<bool> agentsOffered(Session session) async =>
      (await _ask(RegisterOperation.agentsOffered, const {}))['offered'] ==
      true;

  @override
  Future<AgentMade> createAgent(
    Session session, {
    required UuidValue owner,
    required String name,
    required String handle,
    required String network,
  }) async => _model<AgentMade>(
    RegisterOperation.createAgent,
    await _ask(RegisterOperation.createAgent, {
      'owner': owner.uuid,
      'name': name,
      'handle': handle,
      'network': network,
    }),
    'made',
    AgentMade.fromJson,
  );

  @override
  Future<List<AgentInfo>> agentsOf(Session session, UuidValue owner) async {
    final answer = await _ask(RegisterOperation.agentsOf, {
      'owner': owner.uuid,
    });
    return switch (answer['agents']) {
      final List<Object?> agents => [
        for (final agent in agents)
          if (agent case final Map<String, Object?> json)
            AgentInfo.fromJson(json),
      ],
      _ => throw RegisterUnavailableException('agentsOf: no agents'),
    };
  }

  @override
  Future<AgentMade> newAgentToken(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  }) async => _model<AgentMade>(
    RegisterOperation.newAgentToken,
    await _ask(RegisterOperation.newAgentToken, {
      'owner': owner.uuid,
      'agent': agent.uuid,
    }),
    'made',
    AgentMade.fromJson,
  );

  @override
  Future<void> revokeAgentToken(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  }) async {
    await _ask(RegisterOperation.revokeAgentToken, {
      'owner': owner.uuid,
      'agent': agent.uuid,
    });
  }

  @override
  Future<void> deleteAgent(
    Session session, {
    required UuidValue owner,
    required UuidValue agent,
  }) async {
    await _ask(RegisterOperation.deleteAgent, {
      'owner': owner.uuid,
      'agent': agent.uuid,
    });
  }

  @override
  Future<UuidValue> agentWithToken(
    Session session, {
    required String token,
    required String network,
  }) async =>
      _id(
        (await _ask(RegisterOperation.agentWithToken, {
          'token': token,
          'network': network,
        }))['agent'],
      ) ??
      (throw RegisterUnavailableException('agentWithToken: no agent'));

  @override
  Future<void> setAgentKeys(
    Session session, {
    required UuidValue agent,
    required ByteData encryption,
    required ByteData signing,
  }) async {
    await _ask(RegisterOperation.setAgentKeys, {
      'agent': agent.uuid,
      'encryption': _bytes(encryption),
      'signing': _bytes(signing),
    });
  }

  @override
  Future<Map<UuidValue, UuidValue>> agentOwners(
    Session session,
    Set<UuidValue> people,
  ) async {
    if (people.isEmpty) {
      return const {};
    }
    final answer = await _ask(RegisterOperation.agentOwners, {
      'people': [for (final person in people) person.uuid],
    });
    return {
      if (answer['owners'] case final Map<String, Object?> owners)
        for (final MapEntry(:key, :value) in owners.entries)
          UuidValue.withValidation(key): ?_id(value),
    };
  }
}
