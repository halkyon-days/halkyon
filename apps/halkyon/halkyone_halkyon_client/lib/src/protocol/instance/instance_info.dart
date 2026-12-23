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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// What this instance offers, so the app can adapt: every instance is run by
/// someone else, with its own configuration.
abstract class InstanceInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  InstanceInfo._({
    required this.sourceCodeUrl,
    this.minimumAppBuild,
    this.accountDomain,
    this.jellyfinUrl,
    this.grammarLanguages,
    this.emailSignIn,
    this.dataLocation,
    this.backupLocation,
    this.webAppUrl,
  });

  factory InstanceInfo({
    required String sourceCodeUrl,
    int? minimumAppBuild,
    String? accountDomain,
    String? jellyfinUrl,
    List<String>? grammarLanguages,
    bool? emailSignIn,
    String? dataLocation,
    String? backupLocation,
    String? webAppUrl,
  }) = _InstanceInfoImpl;

  factory InstanceInfo.fromJson(Map<String, dynamic> jsonSerialization) {
    return InstanceInfo(
      sourceCodeUrl: jsonSerialization['sourceCodeUrl'] as String,
      minimumAppBuild: jsonSerialization['minimumAppBuild'] as int?,
      accountDomain: jsonSerialization['accountDomain'] as String?,
      jellyfinUrl: jsonSerialization['jellyfinUrl'] as String?,
      grammarLanguages: jsonSerialization['grammarLanguages'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<List<String>>(
              jsonSerialization['grammarLanguages'],
            ),
      emailSignIn: jsonSerialization['emailSignIn'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['emailSignIn']),
      dataLocation: jsonSerialization['dataLocation'] as String?,
      backupLocation: jsonSerialization['backupLocation'] as String?,
      webAppUrl: jsonSerialization['webAppUrl'] as String?,
    );
  }

  /// Where the source of what this instance runs is; the licences require
  /// offering it to the people who use it.
  String sourceCodeUrl;

  /// The oldest build of the app (the number after `+` in its version) this
  /// server still works with; older apps ask to be updated. Null from servers
  /// that predate it: any build.
  int? minimumAppBuild;

  /// The domain people's handles are on (`halkyon.eu` in
  /// `ada@halkyon.eu`, ADR 0005). Null from servers that predate
  /// it.
  String? accountDomain;

  /// The Jellyfin server this instance suggests to its people, which the
  /// app offers to sign in to (decided 2026-10-13): the operator's
  /// JELLYFIN_URL, else jellyfin. on the domain registered for the
  /// instance, once a Jellyfin server answers there. Null where there is
  /// none, and from servers that predate it.
  String? jellyfinUrl;

  /// The languages its LanguageTool checks spelling and grammar in (ADR
  /// 0024), each without its variants (`de`, `ja`). Null where it has none,
  /// while it hasn't answered, and from servers that predate it.
  List<String>? grammarLanguages;

  /// Whether people can sign in with an email address here (ADR 0010): a
  /// code mailed to it. Null from servers that predate it: no.
  bool? emailSignIn;

  /// Where this instance keeps people's data, as its operator says
  /// (DATA_LOCATION, decided 2026-10-18): a country's code (ISO 3166-1
  /// alpha-2, `CH`) or `EU`; where the disks are, not which law governs.
  /// Null where the operator says nothing, and from servers that predate it.
  String? dataLocation;

  /// Where it keeps its backups (BACKUP_LOCATION): as [dataLocation], or
  /// `none` where it keeps none. Null where the operator says nothing.
  String? backupLocation;

  /// The instance's web app, where it serves one (`WEB_APP_ORIGIN`): the
  /// reading companion's link to the rest of the library (Halkyon's ADR
  /// 0047, D18). Older apps ignore it.
  String? webAppUrl;

  /// Returns a shallow copy of this [InstanceInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  InstanceInfo copyWith({
    String? sourceCodeUrl,
    int? minimumAppBuild,
    String? accountDomain,
    String? jellyfinUrl,
    List<String>? grammarLanguages = const _isc.$UndefinedList<String>(),
    bool? emailSignIn,
    String? dataLocation,
    String? backupLocation,
    String? webAppUrl,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'InstanceInfo',
      'sourceCodeUrl': sourceCodeUrl,
      if (minimumAppBuild != null) 'minimumAppBuild': minimumAppBuild,
      if (accountDomain != null) 'accountDomain': accountDomain,
      if (jellyfinUrl != null) 'jellyfinUrl': jellyfinUrl,
      if (grammarLanguages != null)
        'grammarLanguages': grammarLanguages?.toJson(),
      if (emailSignIn != null) 'emailSignIn': emailSignIn,
      if (dataLocation != null) 'dataLocation': dataLocation,
      if (backupLocation != null) 'backupLocation': backupLocation,
      if (webAppUrl != null) 'webAppUrl': webAppUrl,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'InstanceInfo',
      'sourceCodeUrl': sourceCodeUrl,
      if (minimumAppBuild != null) 'minimumAppBuild': minimumAppBuild,
      if (accountDomain != null) 'accountDomain': accountDomain,
      if (jellyfinUrl != null) 'jellyfinUrl': jellyfinUrl,
      if (grammarLanguages != null)
        'grammarLanguages': grammarLanguages?.toJson(),
      if (emailSignIn != null) 'emailSignIn': emailSignIn,
      if (dataLocation != null) 'dataLocation': dataLocation,
      if (backupLocation != null) 'backupLocation': backupLocation,
      if (webAppUrl != null) 'webAppUrl': webAppUrl,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _InstanceInfoImpl extends InstanceInfo {
  _InstanceInfoImpl({
    required String sourceCodeUrl,
    int? minimumAppBuild,
    String? accountDomain,
    String? jellyfinUrl,
    List<String>? grammarLanguages,
    bool? emailSignIn,
    String? dataLocation,
    String? backupLocation,
    String? webAppUrl,
  }) : super._(
         sourceCodeUrl: sourceCodeUrl,
         minimumAppBuild: minimumAppBuild,
         accountDomain: accountDomain,
         jellyfinUrl: jellyfinUrl,
         grammarLanguages: grammarLanguages,
         emailSignIn: emailSignIn,
         dataLocation: dataLocation,
         backupLocation: backupLocation,
         webAppUrl: webAppUrl,
       );

  /// Returns a shallow copy of this [InstanceInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  InstanceInfo copyWith({
    String? sourceCodeUrl,
    Object? minimumAppBuild = _Undefined,
    Object? accountDomain = _Undefined,
    Object? jellyfinUrl = _Undefined,
    List<String>? grammarLanguages = const _isc.$UndefinedList<String>(),
    Object? emailSignIn = _Undefined,
    Object? dataLocation = _Undefined,
    Object? backupLocation = _Undefined,
    Object? webAppUrl = _Undefined,
  }) {
    return InstanceInfo(
      sourceCodeUrl: sourceCodeUrl ?? this.sourceCodeUrl,
      minimumAppBuild: minimumAppBuild is int?
          ? minimumAppBuild
          : this.minimumAppBuild,
      accountDomain: accountDomain is String?
          ? accountDomain
          : this.accountDomain,
      jellyfinUrl: jellyfinUrl is String? ? jellyfinUrl : this.jellyfinUrl,
      grammarLanguages: grammarLanguages is _isc.UndefinedSentinel
          ? this.grammarLanguages?.map((e0) => e0).toList()
          : grammarLanguages,
      emailSignIn: emailSignIn is bool? ? emailSignIn : this.emailSignIn,
      dataLocation: dataLocation is String? ? dataLocation : this.dataLocation,
      backupLocation: backupLocation is String?
          ? backupLocation
          : this.backupLocation,
      webAppUrl: webAppUrl is String? ? webAppUrl : this.webAppUrl,
    );
  }
}
