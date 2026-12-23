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
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;

import 'package:halkyone_base_client/halkyone_base_client.dart' as _i4gzqx1y;
import 'package:halkyone_taygete_client/src/protocol/firmware/loop_firmware.dart'
    as _iy3i8s9w;
import 'package:halkyone_taygete_client/src/protocol/map/map_source.dart'
    as _ilu2w87y;
import 'package:halkyone_taygete_client/src/protocol/routing/planned_route.dart'
    as _i6ikgujd;
import 'package:halkyone_taygete_client/src/protocol/routing/route_point.dart'
    as _i0n58jrz;
import 'package:halkyone_taygete_client/src/protocol/routing/route_profile.dart'
    as _ia3fi71e;
import 'package:halkyone_taygete_client/src/protocol/search/place.dart'
    as _iyj4y5n0;
import 'package:halkyone_taygete_client/src/protocol/weather/weather_hour.dart'
    as _isxsuq4a;
import 'package:http/http.dart' as _i85jenna;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'protocol.dart' as _il2as5qe;
import 'sync_tables.dart' as _ii3f3u05;

import 'package:halkyone_taygete_client/migrations/migration_registry.dart';

/// The Polar Loop's firmware through the instance (ADR 0030, D10, D40), for
/// the people signed in: the instance asks Polar in their place, so Polar
/// learns its address rather than theirs.
/// {@category Endpoint}
class EndpointFirmware extends _isc.EndpointRef {
  EndpointFirmware(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'firmware';

  /// Whether the instance relays firmware.
  _ida.Future<bool> offered() => caller.callServerEndpoint<bool>(
    'firmware',
    'offered',
    {},
  );

  /// The update for the band of [uuid] (Polar's UUID made from its ID) at
  /// [firmwareVersion] with [hardwareCode]; null where there is none.
  _ida.Future<_iy3i8s9w.LoopFirmware?> check(
    String uuid,
    String firmwareVersion,
    String hardwareCode,
  ) => caller.callServerEndpoint<_iy3i8s9w.LoopFirmware?>(
    'firmware',
    'check',
    {
      'uuid': uuid,
      'firmwareVersion': firmwareVersion,
      'hardwareCode': hardwareCode,
    },
  );

  /// The file of [version] for bands of [hardwareCode], as a check named it.
  _ida.Future<_idt.ByteData> download(
    String hardwareCode,
    String version,
  ) => caller.callServerEndpoint<_idt.ByteData>(
    'firmware',
    'download',
    {
      'hardwareCode': hardwareCode,
      'version': version,
    },
  );
}

/// The map workouts are drawn on (ADR 0030, D11, D22, D50), for the people
/// signed in: an operator's provider may have its key in the style's
/// address, and the instance's own tiles are theirs alone.
/// {@category Endpoint}
class EndpointMap extends _isc.EndpointRef {
  EndpointMap(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'map';

  /// The instance's map source, as its operator sets it, with a key for its
  /// own tiles.
  _ida.Future<_ilu2w87y.MapSource> source() =>
      caller.callServerEndpoint<_ilu2w87y.MapSource>(
        'map',
        'source',
        {},
      );
}

/// Routes planned by the instance's BRouter (ADR 0030, D11, D44), for those
/// signed in: BRouter has no sign-in of its own, so the server alone reaches
/// it. Neither the waypoints nor the route are kept or logged. Refusals are
/// `RouteRefused`.
/// {@category Endpoint}
class EndpointRouting extends _isc.EndpointRef {
  EndpointRouting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'routing';

  /// Whether the instance plans routes.
  _ida.Future<bool> offered() => caller.callServerEndpoint<bool>(
    'routing',
    'offered',
    {},
  );

  /// The route through [waypoints], in order, for [profile]. Refused where
  /// the instance has no BRouter or it fails, for fewer than two or more
  /// than `Routing.maxWaypoints` waypoints, and beyond `Routing.perMinute`
  /// plans a minute.
  _ida.Future<_i6ikgujd.PlannedRoute> plan(
    List<_i0n58jrz.RoutePoint> waypoints,
    _ia3fi71e.RouteProfile profile,
  ) => caller.callServerEndpoint<_i6ikgujd.PlannedRoute>(
    'routing',
    'plan',
    {
      'waypoints': waypoints,
      'profile': profile,
    },
  );
}

/// Places found by the instance's Photon (ADR 0030, D50), for those signed
/// in: Photon has no sign-in of its own, so the server alone reaches it.
/// Neither the query nor the places are kept or logged. Refusals are
/// `SearchRefused`.
/// {@category Endpoint}
class EndpointSearch extends _isc.EndpointRef {
  EndpointSearch(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'search';

  /// Whether the instance searches for places.
  _ida.Future<bool> offered() => caller.callServerEndpoint<bool>(
    'search',
    'offered',
    {},
  );

  /// The places [query] finds, nearest [near] first (the map's centre),
  /// named in [language] (`en`, `de`; else each its own name). Refused where
  /// the instance has no Photon or it fails, for a query of fewer than
  /// `PlaceSearch.minQuery` or more than `PlaceSearch.maxQuery` characters,
  /// and beyond `PlaceSearch.perMinute` searches a minute.
  _ida.Future<List<_iyj4y5n0.Place>> places(
    String query, {
    _i0n58jrz.RoutePoint? near,
    String? language,
  }) => caller.callServerEndpoint<List<_iyj4y5n0.Place>>(
    'search',
    'places',
    {
      'query': query,
      'near': near,
      'language': language,
    },
  );
}

/// A workout's weather from Open-Meteo (ADR 0036), for those signed in: the
/// server asks in their place, so Open-Meteo never sees their address.
/// Neither the place nor the weather is kept or logged. Refusals are
/// `WeatherRefused`.
/// {@category Endpoint}
class EndpointWeather extends _isc.EndpointRef {
  EndpointWeather(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'weather';

  /// Whether the instance answers the weather.
  _ida.Future<bool> offered() => caller.callServerEndpoint<bool>(
    'weather',
    'offered',
    {},
  );

  /// The hours from [from] to [to] at [lat], [lon] (rounded to about a
  /// kilometre). Refused where the operator switched the weather off, for a
  /// place off the earth, a span empty, longer than `WorkoutWeather.maxSpan`,
  /// before 1940 or more than a day ahead, beyond `WorkoutWeather.perMinute`
  /// requests a minute, and where Open-Meteo doesn't answer.
  _ida.Future<List<_isxsuq4a.WeatherHour>> hours({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
  }) => caller.callServerEndpoint<List<_isxsuq4a.WeatherHour>>(
    'weather',
    'hours',
    {
      'lat': lat,
      'lon': lon,
      'from': from,
      'to': to,
    },
  );
}

class Modules {
  Modules(Client client) : _client = client;

  final Client _client;

  late final _i4gzqx1y.Caller base = _i4gzqx1y.Caller(_client);

  late final _iaic.Caller serverpod_auth_idp = _iaic.Caller(_client);

  late final _ipulbpi2.Caller offline_sync = _ipulbpi2.Caller(_client);

  late final _iacc.Caller serverpod_auth_core = _iacc.Caller(_client);
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointFirmware firmware = EndpointFirmware(this);

  late final EndpointMap map = EndpointMap(this);

  late final EndpointRouting routing = EndpointRouting(this);

  late final EndpointSearch search = EndpointSearch(this);

  late final EndpointWeather weather = EndpointWeather(this);

  late final Modules modules = Modules(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'firmware': firmware,
    'map': map,
    'routing': routing,
    'search': search,
    'weather': weather,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'base': modules.base,
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'offline_sync': modules.offline_sync,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };

  /// Creates a new client-side database session for the given path.
  ///
  /// The [path] is the file path to the SQLite database file. Since SQLite uses
  /// WAL mode, note that `[path]-shm` and `[path]-wal` files might also exist
  /// transiently for the database while the session is open.
  ///
  /// If [runMigrations] is true, pending migrations will be applied when
  /// opening the database. Be careful when setting this to false, as it might
  /// lead to inconsistencies between the models and the database.
  ///
  /// If [isDebugMode] is true, the database integrity will be verified after
  /// the migrations are applied to provide feedback of possible issues. On a
  /// Flutter application, this should be set to [kDebugMode].
  _ida.Future<_isd.ClientDatabaseSession> createSession(
    String path, {
    bool runMigrations = true,
    bool isDebugMode = false,
  }) async {
    return await _isd.ClientDatabaseSession.open(
      path,
      _il2as5qe.Protocol(),
      clientMigrations: MigrationRegistry.migrations,
      runMigrations: runMigrations,
      isDebugMode: isDebugMode,
    );
  }

  /// Creates a new client-side database session for the given path, wrapped
  /// with the `serverpod_offline_sync` engine for the tables declared with
  /// `database: sync`. See [createSession] for the [path], [runMigrations] and
  /// [isDebugMode] parameters.
  ///
  /// The [persistentUserId] is the user all local operations belong to. When
  /// omitted, the user must be passed through the transaction.
  _ida.Future<_ipulbpi2.OfflineSyncDatabaseSession> createSyncSession(
    String path, {
    bool runMigrations = true,
    bool isDebugMode = false,
    _isc.UuidValue? persistentUserId,
  }) async {
    final session = _ipulbpi2.OfflineSyncDatabaseSession.wraps(
      await createSession(
        path,
        runMigrations: runMigrations,
        isDebugMode: isDebugMode,
      ),
      syncTables: _ii3f3u05.syncTables,
      persistentUserId: persistentUserId,
    );
    await session.db.initialize();
    return session;
  }
}
