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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../admission/sign_up_mode.dart' as _iypagcol;

/// What every Halkyon instance tells its apps, to anyone, before anyone signs
/// in: which app it serves, how people sign in here, where the source of what it runs is, the
/// oldest app build it works with, and where it keeps people's data. Every
/// instance is run by someone else, with its own configuration.
abstract class InstanceBasics
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  InstanceBasics._({
    required this.app,
    required this.emailSignIn,
    required this.sourceCodeUrl,
    required this.minimumAppBuild,
    this.dataLocation,
    this.backupLocation,
    bool? passwordSignIn,
    _iypagcol.SignUpMode? signUp,
    bool? assistantOwnKeys,
    bool? agents,
    this.maxFileBytes,
  }) : passwordSignIn = passwordSignIn ?? false,
       signUp = signUp ?? _iypagcol.SignUpMode.open,
       assistantOwnKeys = assistantOwnKeys ?? false,
       agents = agents ?? false;

  factory InstanceBasics({
    required String app,
    required bool emailSignIn,
    required String sourceCodeUrl,
    required int minimumAppBuild,
    String? dataLocation,
    String? backupLocation,
    bool? passwordSignIn,
    _iypagcol.SignUpMode? signUp,
    bool? assistantOwnKeys,
    bool? agents,
    int? maxFileBytes,
  }) = _InstanceBasicsImpl;

  factory InstanceBasics.fromJson(Map<String, dynamic> jsonSerialization) {
    return InstanceBasics(
      app: jsonSerialization['app'] as String,
      emailSignIn: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['emailSignIn'],
      ),
      sourceCodeUrl: jsonSerialization['sourceCodeUrl'] as String,
      minimumAppBuild: jsonSerialization['minimumAppBuild'] as int,
      dataLocation: jsonSerialization['dataLocation'] as String?,
      backupLocation: jsonSerialization['backupLocation'] as String?,
      passwordSignIn: jsonSerialization['passwordSignIn'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['passwordSignIn'],
            ),
      signUp: jsonSerialization['signUp'] == null
          ? null
          : _iypagcol.SignUpMode.fromJson(
              (jsonSerialization['signUp'] as String),
            ),
      assistantOwnKeys: jsonSerialization['assistantOwnKeys'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['assistantOwnKeys'],
            ),
      agents: jsonSerialization['agents'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['agents']),
      maxFileBytes: jsonSerialization['maxFileBytes'] as int?,
    );
  }

  /// Which app this instance serves (`halkyon` for Halkyon Learn), as its host
  /// configures it: an app accepts only an instance of its own.
  String app;

  /// Whether people can sign in with an email address here: a code mailed
  /// to it.
  bool emailSignIn;

  /// Where the source of what this instance runs is; the licences require
  /// offering it to the people who use it.
  String sourceCodeUrl;

  /// The oldest build of the app (the number after `+` in its version) this
  /// server still works with; older apps ask to be updated.
  int minimumAppBuild;

  /// Where this instance keeps people's data, as its operator says
  /// (DATA_LOCATION): `EU`, a country's code (ISO 3166-1 alpha-2, `DE`) or a
  /// subdivision's (ISO 3166-2, `US-CA`, `DE-BY`), in capitals; where the
  /// disks are, not which law governs. Null where the operator says nothing.
  String? dataLocation;

  /// Where it keeps its backups (BACKUP_LOCATION): as [dataLocation], or
  /// `none` where it keeps none. Null where the operator says nothing.
  String? backupLocation;

  /// Whether people sign in with a password and TOTP here (ADR 0017): the
  /// operator set the keys it needs.
  bool passwordSignIn;

  /// Who may make an account here (Halkyon's ADR 0021, D19), as the
  /// register's operator says (SIGN_UP): open where an older instance says
  /// nothing.
  _iypagcol.SignUpMode signUp;

  /// Whether people may add assistants of their own, with their own keys,
  /// which the app then calls directly (Halkyon's ADR 0021, D5 and
  /// D6): the operator's word (ASSISTANT_OWN_KEYS); false on a member
  /// service, which offers no assistant yet (D43).
  bool assistantOwnKeys;

  /// Whether people may make agents here (Halkyon's ADR 0044, D45): the
  /// register's operator didn't switch them off (`AGENTS=off`).
  bool agents;

  /// The largest file this instance keeps of a person's, in bytes, as its
  /// operator says (FILE_MAX_MB, up to 500 MB; Halkyon's PDFs, ADR 0048's
  /// amendment of 23 Nov 2026): an app refuses a larger one before importing
  /// it. Null where the host keeps no files, or an older instance says
  /// nothing (100 MB then).
  int? maxFileBytes;

  /// Returns a shallow copy of this [InstanceBasics]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  InstanceBasics copyWith({
    String? app,
    bool? emailSignIn,
    String? sourceCodeUrl,
    int? minimumAppBuild,
    String? dataLocation,
    String? backupLocation,
    bool? passwordSignIn,
    _iypagcol.SignUpMode? signUp,
    bool? assistantOwnKeys,
    bool? agents,
    int? maxFileBytes,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.InstanceBasics',
      'app': app,
      'emailSignIn': emailSignIn,
      'sourceCodeUrl': sourceCodeUrl,
      'minimumAppBuild': minimumAppBuild,
      if (dataLocation != null) 'dataLocation': dataLocation,
      if (backupLocation != null) 'backupLocation': backupLocation,
      'passwordSignIn': passwordSignIn,
      'signUp': signUp.toJson(),
      'assistantOwnKeys': assistantOwnKeys,
      'agents': agents,
      if (maxFileBytes != null) 'maxFileBytes': maxFileBytes,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.InstanceBasics',
      'app': app,
      'emailSignIn': emailSignIn,
      'sourceCodeUrl': sourceCodeUrl,
      'minimumAppBuild': minimumAppBuild,
      if (dataLocation != null) 'dataLocation': dataLocation,
      if (backupLocation != null) 'backupLocation': backupLocation,
      'passwordSignIn': passwordSignIn,
      'signUp': signUp.toJson(),
      'assistantOwnKeys': assistantOwnKeys,
      'agents': agents,
      if (maxFileBytes != null) 'maxFileBytes': maxFileBytes,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _InstanceBasicsImpl extends InstanceBasics {
  _InstanceBasicsImpl({
    required String app,
    required bool emailSignIn,
    required String sourceCodeUrl,
    required int minimumAppBuild,
    String? dataLocation,
    String? backupLocation,
    bool? passwordSignIn,
    _iypagcol.SignUpMode? signUp,
    bool? assistantOwnKeys,
    bool? agents,
    int? maxFileBytes,
  }) : super._(
         app: app,
         emailSignIn: emailSignIn,
         sourceCodeUrl: sourceCodeUrl,
         minimumAppBuild: minimumAppBuild,
         dataLocation: dataLocation,
         backupLocation: backupLocation,
         passwordSignIn: passwordSignIn,
         signUp: signUp,
         assistantOwnKeys: assistantOwnKeys,
         agents: agents,
         maxFileBytes: maxFileBytes,
       );

  /// Returns a shallow copy of this [InstanceBasics]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  InstanceBasics copyWith({
    String? app,
    bool? emailSignIn,
    String? sourceCodeUrl,
    int? minimumAppBuild,
    Object? dataLocation = _Undefined,
    Object? backupLocation = _Undefined,
    bool? passwordSignIn,
    _iypagcol.SignUpMode? signUp,
    bool? assistantOwnKeys,
    bool? agents,
    Object? maxFileBytes = _Undefined,
  }) {
    return InstanceBasics(
      app: app ?? this.app,
      emailSignIn: emailSignIn ?? this.emailSignIn,
      sourceCodeUrl: sourceCodeUrl ?? this.sourceCodeUrl,
      minimumAppBuild: minimumAppBuild ?? this.minimumAppBuild,
      dataLocation: dataLocation is String? ? dataLocation : this.dataLocation,
      backupLocation: backupLocation is String?
          ? backupLocation
          : this.backupLocation,
      passwordSignIn: passwordSignIn ?? this.passwordSignIn,
      signUp: signUp ?? this.signUp,
      assistantOwnKeys: assistantOwnKeys ?? this.assistantOwnKeys,
      agents: agents ?? this.agents,
      maxFileBytes: maxFileBytes is int? ? maxFileBytes : this.maxFileBytes,
    );
  }
}
