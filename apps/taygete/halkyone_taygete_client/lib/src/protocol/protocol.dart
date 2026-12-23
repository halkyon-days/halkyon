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
import 'package:halkyone_taygete_client/src/protocol/routing/route_point.dart'
    as _i0n58jrz;
import 'package:halkyone_taygete_client/src/protocol/search/place.dart'
    as _iyj4y5n0;
import 'package:halkyone_taygete_client/src/protocol/weather/weather_hour.dart'
    as _isxsuq4a;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'day/day.dart' as _ikmv9f3y;
import 'day/day_series.dart' as _ir1ofny6;
import 'day/night.dart' as _i17cgxdf;
import 'equipment/training_place.dart' as _icbb9j80;
import 'firmware/loop_firmware.dart' as _i4qollgq;
import 'firmware/loop_firmware_refused.dart' as _ipcwdy0l;
import 'map/map_source.dart' as _ikw0qg8x;
import 'plan/plan.dart' as _i45prw73;
import 'privacy/content_key.dart' as _imed3x5d;
import 'profile/profile.dart' as _ia5j8fch;
import 'route/route.dart' as _i0mgeh8t;
import 'routing/planned_route.dart' as _ikjgxraq;
import 'routing/route_hint.dart' as _if6974nb;
import 'routing/route_point.dart' as _isqtfus6;
import 'routing/route_profile.dart' as _ifl4j5ep;
import 'routing/route_refused.dart' as _ix4aepwk;
import 'routing/route_stretch.dart' as _ic7f85bc;
import 'search/place.dart' as _iadh29yw;
import 'search/search_refused.dart' as _ihbxkwke;
import 'strength/strength_plan.dart' as _imwvu2mn;
import 'weather/weather_hour.dart' as _i9m2f53e;
import 'weather/weather_refused.dart' as _ieu1vbq0;
import 'weight/body_weight.dart' as _i1mqkkn3;
import 'workout/workout.dart' as _i5b9b17z;
import 'workout/workout_series.dart' as _i92mefto;
export 'day/day.dart';
export 'day/day_series.dart';
export 'day/night.dart';
export 'equipment/training_place.dart';
export 'firmware/loop_firmware.dart';
export 'firmware/loop_firmware_refused.dart';
export 'map/map_source.dart';
export 'plan/plan.dart';
export 'privacy/content_key.dart';
export 'profile/profile.dart';
export 'route/route.dart';
export 'routing/planned_route.dart';
export 'routing/route_hint.dart';
export 'routing/route_point.dart';
export 'routing/route_profile.dart';
export 'routing/route_refused.dart';
export 'routing/route_stretch.dart';
export 'search/place.dart';
export 'search/search_refused.dart';
export 'strength/strength_plan.dart';
export 'weather/weather_hour.dart';
export 'weather/weather_refused.dart';
export 'weight/body_weight.dart';
export 'workout/workout.dart';
export 'workout/workout_series.dart';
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
          _isc.getType<_ikmv9f3y.Day>,
          _isc.getType<_ir1ofny6.DaySeries>,
          _isc.getType<_i17cgxdf.Night>,
          _isc.getType<_icbb9j80.TrainingPlace>,
          _isc.getType<_i4qollgq.LoopFirmware>,
          _isc.getType<_ipcwdy0l.LoopFirmwareRefused>,
          _isc.getType<_ikw0qg8x.MapSource>,
          _isc.getType<_i45prw73.Plan>,
          _isc.getType<_imed3x5d.ContentKey>,
          _isc.getType<_ia5j8fch.Profile>,
          _isc.getType<_i0mgeh8t.SavedRoute>,
          _isc.getType<_ikjgxraq.PlannedRoute>,
          _isc.getType<_if6974nb.RouteHint>,
          _isc.getType<_isqtfus6.RoutePoint>,
          _isc.getType<_ifl4j5ep.RouteProfile>,
          _isc.getType<_ix4aepwk.RouteRefused>,
          _isc.getType<_ic7f85bc.RouteStretch>,
          _isc.getType<_iadh29yw.Place>,
          _isc.getType<_ihbxkwke.SearchRefused>,
          _isc.getType<_imwvu2mn.StrengthPlan>,
          _isc.getType<_i9m2f53e.WeatherHour>,
          _isc.getType<_ieu1vbq0.WeatherRefused>,
          _isc.getType<_i1mqkkn3.BodyWeight>,
          _isc.getType<_i5b9b17z.Workout>,
          _isc.getType<_i92mefto.WorkoutSeries>,
          _isc.getType<_ikmv9f3y.Day?>,
          _isc.getType<_ir1ofny6.DaySeries?>,
          _isc.getType<_i17cgxdf.Night?>,
          _isc.getType<_icbb9j80.TrainingPlace?>,
          _isc.getType<_i4qollgq.LoopFirmware?>,
          _isc.getType<_ipcwdy0l.LoopFirmwareRefused?>,
          _isc.getType<_ikw0qg8x.MapSource?>,
          _isc.getType<_i45prw73.Plan?>,
          _isc.getType<_imed3x5d.ContentKey?>,
          _isc.getType<_ia5j8fch.Profile?>,
          _isc.getType<_i0mgeh8t.SavedRoute?>,
          _isc.getType<_ikjgxraq.PlannedRoute?>,
          _isc.getType<_if6974nb.RouteHint?>,
          _isc.getType<_isqtfus6.RoutePoint?>,
          _isc.getType<_ifl4j5ep.RouteProfile?>,
          _isc.getType<_ix4aepwk.RouteRefused?>,
          _isc.getType<_ic7f85bc.RouteStretch?>,
          _isc.getType<_iadh29yw.Place?>,
          _isc.getType<_ihbxkwke.SearchRefused?>,
          _isc.getType<_imwvu2mn.StrengthPlan?>,
          _isc.getType<_i9m2f53e.WeatherHour?>,
          _isc.getType<_ieu1vbq0.WeatherRefused?>,
          _isc.getType<_i1mqkkn3.BodyWeight?>,
          _isc.getType<_i5b9b17z.Workout?>,
          _isc.getType<_i92mefto.WorkoutSeries?>,
          _isc.getType<List<_isqtfus6.RoutePoint>>,
          _isc.getType<List<double>>,
          _isc.getType<List<_if6974nb.RouteHint>>,
          _isc.getType<List<_ic7f85bc.RouteStretch>>,
          _isc.getType<List<_i0n58jrz.RoutePoint>>,
          _isc.getType<List<_iyj4y5n0.Place>>,
          _isc.getType<List<_isxsuq4a.WeatherHour>>,
        ],
        modules: const [
          _i4gzqx1y.Protocol.new,
          _iaic.Protocol.new,
          _ipulbpi2.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'Day',
          'DaySeries',
          'Night',
          'TrainingPlace',
          'LoopFirmware',
          'LoopFirmwareRefused',
          'MapSource',
          'Plan',
          'ContentKey',
          'Profile',
          'SavedRoute',
          'PlannedRoute',
          'RouteHint',
          'RoutePoint',
          'RouteProfile',
          'RouteRefused',
          'RouteStretch',
          'Place',
          'SearchRefused',
          'StrengthPlan',
          'WeatherHour',
          'WeatherRefused',
          'BodyWeight',
          'Workout',
          'WorkoutSeries',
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
      name: 'body_weight',
      dartName: 'BodyWeight',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'body_weight_fk_0',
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
          indexName: 'body_weight_space_idx',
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
      name: 'content_key',
      dartName: 'ContentKey',
      schema: 'public',
      module: 'halkyone_taygete',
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
          name: 'sealedKey',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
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
      name: 'day',
      dartName: 'Day',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'day_fk_0',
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
          indexName: 'day_space_idx',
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
      name: 'day_series',
      dartName: 'DaySeries',
      schema: 'public',
      module: 'halkyone_taygete',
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
          name: 'dayId',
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
          constraintName: 'day_series_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'day_series_fk_1',
          columns: ['dayId'],
          referenceTable: 'day',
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
          indexName: 'day_series_space_idx',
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
          indexName: 'day_series_day_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'dayId',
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
      name: 'night',
      dartName: 'Night',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'night_fk_0',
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
          indexName: 'night_space_idx',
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
      name: 'plan',
      dartName: 'Plan',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'plan_fk_0',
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
          indexName: 'plan_space_idx',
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
      name: 'profile',
      dartName: 'Profile',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'profile_fk_0',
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
          indexName: 'profile_space_idx',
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
      name: 'route',
      dartName: 'SavedRoute',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'route_fk_0',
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
          indexName: 'route_space_idx',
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
      name: 'strength_plan',
      dartName: 'StrengthPlan',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'strength_plan_fk_0',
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
          indexName: 'strength_plan_space_idx',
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
      name: 'training_place',
      dartName: 'TrainingPlace',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'training_place_fk_0',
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
          indexName: 'training_place_space_idx',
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
      name: 'workout',
      dartName: 'Workout',
      schema: 'public',
      module: 'halkyone_taygete',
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
          constraintName: 'workout_fk_0',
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
          indexName: 'workout_space_idx',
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
      name: 'workout_series',
      dartName: 'WorkoutSeries',
      schema: 'public',
      module: 'halkyone_taygete',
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
          name: 'workoutId',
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
          constraintName: 'workout_series_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
        _isd.ForeignKeyDefinition(
          constraintName: 'workout_series_fk_1',
          columns: ['workoutId'],
          referenceTable: 'workout',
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
          indexName: 'workout_series_space_idx',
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
          indexName: 'workout_series_workout_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'workoutId',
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

    if (t == _ikmv9f3y.Day) {
      return _ikmv9f3y.Day.fromJson(data) as T;
    }
    if (t == _ir1ofny6.DaySeries) {
      return _ir1ofny6.DaySeries.fromJson(data) as T;
    }
    if (t == _i17cgxdf.Night) {
      return _i17cgxdf.Night.fromJson(data) as T;
    }
    if (t == _icbb9j80.TrainingPlace) {
      return _icbb9j80.TrainingPlace.fromJson(data) as T;
    }
    if (t == _i4qollgq.LoopFirmware) {
      return _i4qollgq.LoopFirmware.fromJson(data) as T;
    }
    if (t == _ipcwdy0l.LoopFirmwareRefused) {
      return _ipcwdy0l.LoopFirmwareRefused.fromJson(data) as T;
    }
    if (t == _ikw0qg8x.MapSource) {
      return _ikw0qg8x.MapSource.fromJson(data) as T;
    }
    if (t == _i45prw73.Plan) {
      return _i45prw73.Plan.fromJson(data) as T;
    }
    if (t == _imed3x5d.ContentKey) {
      return _imed3x5d.ContentKey.fromJson(data) as T;
    }
    if (t == _ia5j8fch.Profile) {
      return _ia5j8fch.Profile.fromJson(data) as T;
    }
    if (t == _i0mgeh8t.SavedRoute) {
      return _i0mgeh8t.SavedRoute.fromJson(data) as T;
    }
    if (t == _ikjgxraq.PlannedRoute) {
      return _ikjgxraq.PlannedRoute.fromJson(data) as T;
    }
    if (t == _if6974nb.RouteHint) {
      return _if6974nb.RouteHint.fromJson(data) as T;
    }
    if (t == _isqtfus6.RoutePoint) {
      return _isqtfus6.RoutePoint.fromJson(data) as T;
    }
    if (t == _ifl4j5ep.RouteProfile) {
      return _ifl4j5ep.RouteProfile.fromJson(data) as T;
    }
    if (t == _ix4aepwk.RouteRefused) {
      return _ix4aepwk.RouteRefused.fromJson(data) as T;
    }
    if (t == _ic7f85bc.RouteStretch) {
      return _ic7f85bc.RouteStretch.fromJson(data) as T;
    }
    if (t == _iadh29yw.Place) {
      return _iadh29yw.Place.fromJson(data) as T;
    }
    if (t == _ihbxkwke.SearchRefused) {
      return _ihbxkwke.SearchRefused.fromJson(data) as T;
    }
    if (t == _imwvu2mn.StrengthPlan) {
      return _imwvu2mn.StrengthPlan.fromJson(data) as T;
    }
    if (t == _i9m2f53e.WeatherHour) {
      return _i9m2f53e.WeatherHour.fromJson(data) as T;
    }
    if (t == _ieu1vbq0.WeatherRefused) {
      return _ieu1vbq0.WeatherRefused.fromJson(data) as T;
    }
    if (t == _i1mqkkn3.BodyWeight) {
      return _i1mqkkn3.BodyWeight.fromJson(data) as T;
    }
    if (t == _i5b9b17z.Workout) {
      return _i5b9b17z.Workout.fromJson(data) as T;
    }
    if (t == _i92mefto.WorkoutSeries) {
      return _i92mefto.WorkoutSeries.fromJson(data) as T;
    }
    if (t == _isc.getType<_ikmv9f3y.Day?>()) {
      return (data != null ? _ikmv9f3y.Day.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ir1ofny6.DaySeries?>()) {
      return (data != null ? _ir1ofny6.DaySeries.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i17cgxdf.Night?>()) {
      return (data != null ? _i17cgxdf.Night.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_icbb9j80.TrainingPlace?>()) {
      return (data != null ? _icbb9j80.TrainingPlace.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4qollgq.LoopFirmware?>()) {
      return (data != null ? _i4qollgq.LoopFirmware.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ipcwdy0l.LoopFirmwareRefused?>()) {
      return (data != null
              ? _ipcwdy0l.LoopFirmwareRefused.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ikw0qg8x.MapSource?>()) {
      return (data != null ? _ikw0qg8x.MapSource.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i45prw73.Plan?>()) {
      return (data != null ? _i45prw73.Plan.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_imed3x5d.ContentKey?>()) {
      return (data != null ? _imed3x5d.ContentKey.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ia5j8fch.Profile?>()) {
      return (data != null ? _ia5j8fch.Profile.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i0mgeh8t.SavedRoute?>()) {
      return (data != null ? _i0mgeh8t.SavedRoute.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ikjgxraq.PlannedRoute?>()) {
      return (data != null ? _ikjgxraq.PlannedRoute.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_if6974nb.RouteHint?>()) {
      return (data != null ? _if6974nb.RouteHint.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_isqtfus6.RoutePoint?>()) {
      return (data != null ? _isqtfus6.RoutePoint.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ifl4j5ep.RouteProfile?>()) {
      return (data != null ? _ifl4j5ep.RouteProfile.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ix4aepwk.RouteRefused?>()) {
      return (data != null ? _ix4aepwk.RouteRefused.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ic7f85bc.RouteStretch?>()) {
      return (data != null ? _ic7f85bc.RouteStretch.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iadh29yw.Place?>()) {
      return (data != null ? _iadh29yw.Place.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ihbxkwke.SearchRefused?>()) {
      return (data != null ? _ihbxkwke.SearchRefused.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_imwvu2mn.StrengthPlan?>()) {
      return (data != null ? _imwvu2mn.StrengthPlan.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9m2f53e.WeatherHour?>()) {
      return (data != null ? _i9m2f53e.WeatherHour.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ieu1vbq0.WeatherRefused?>()) {
      return (data != null ? _ieu1vbq0.WeatherRefused.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1mqkkn3.BodyWeight?>()) {
      return (data != null ? _i1mqkkn3.BodyWeight.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i5b9b17z.Workout?>()) {
      return (data != null ? _i5b9b17z.Workout.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i92mefto.WorkoutSeries?>()) {
      return (data != null ? _i92mefto.WorkoutSeries.fromJson(data) : null)
          as T;
    }
    if (t == List<_isqtfus6.RoutePoint>) {
      return (data as List)
              .map((e) => deserialize<_isqtfus6.RoutePoint>(e))
              .toList()
          as T;
    }
    if (t == List<double>) {
      return (data as List).map((e) => deserialize<double>(e)).toList() as T;
    }
    if (t == List<_if6974nb.RouteHint>) {
      return (data as List)
              .map((e) => deserialize<_if6974nb.RouteHint>(e))
              .toList()
          as T;
    }
    if (t == List<_ic7f85bc.RouteStretch>) {
      return (data as List)
              .map((e) => deserialize<_ic7f85bc.RouteStretch>(e))
              .toList()
          as T;
    }
    if (t == List<_i0n58jrz.RoutePoint>) {
      return (data as List)
              .map((e) => deserialize<_i0n58jrz.RoutePoint>(e))
              .toList()
          as T;
    }
    if (t == List<_iyj4y5n0.Place>) {
      return (data as List).map((e) => deserialize<_iyj4y5n0.Place>(e)).toList()
          as T;
    }
    if (t == List<_isxsuq4a.WeatherHour>) {
      return (data as List)
              .map((e) => deserialize<_isxsuq4a.WeatherHour>(e))
              .toList()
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
      _ikmv9f3y.Day => 'Day',
      _ir1ofny6.DaySeries => 'DaySeries',
      _i17cgxdf.Night => 'Night',
      _icbb9j80.TrainingPlace => 'TrainingPlace',
      _i4qollgq.LoopFirmware => 'LoopFirmware',
      _ipcwdy0l.LoopFirmwareRefused => 'LoopFirmwareRefused',
      _ikw0qg8x.MapSource => 'MapSource',
      _i45prw73.Plan => 'Plan',
      _imed3x5d.ContentKey => 'ContentKey',
      _ia5j8fch.Profile => 'Profile',
      _i0mgeh8t.SavedRoute => 'SavedRoute',
      _ikjgxraq.PlannedRoute => 'PlannedRoute',
      _if6974nb.RouteHint => 'RouteHint',
      _isqtfus6.RoutePoint => 'RoutePoint',
      _ifl4j5ep.RouteProfile => 'RouteProfile',
      _ix4aepwk.RouteRefused => 'RouteRefused',
      _ic7f85bc.RouteStretch => 'RouteStretch',
      _iadh29yw.Place => 'Place',
      _ihbxkwke.SearchRefused => 'SearchRefused',
      _imwvu2mn.StrengthPlan => 'StrengthPlan',
      _i9m2f53e.WeatherHour => 'WeatherHour',
      _ieu1vbq0.WeatherRefused => 'WeatherRefused',
      _i1mqkkn3.BodyWeight => 'BodyWeight',
      _i5b9b17z.Workout => 'Workout',
      _i92mefto.WorkoutSeries => 'WorkoutSeries',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_taygete.',
        '',
      );
    }

    switch (data) {
      case _ikmv9f3y.Day():
        return 'Day';
      case _ir1ofny6.DaySeries():
        return 'DaySeries';
      case _i17cgxdf.Night():
        return 'Night';
      case _icbb9j80.TrainingPlace():
        return 'TrainingPlace';
      case _i4qollgq.LoopFirmware():
        return 'LoopFirmware';
      case _ipcwdy0l.LoopFirmwareRefused():
        return 'LoopFirmwareRefused';
      case _ikw0qg8x.MapSource():
        return 'MapSource';
      case _i45prw73.Plan():
        return 'Plan';
      case _imed3x5d.ContentKey():
        return 'ContentKey';
      case _ia5j8fch.Profile():
        return 'Profile';
      case _i0mgeh8t.SavedRoute():
        return 'SavedRoute';
      case _ikjgxraq.PlannedRoute():
        return 'PlannedRoute';
      case _if6974nb.RouteHint():
        return 'RouteHint';
      case _isqtfus6.RoutePoint():
        return 'RoutePoint';
      case _ifl4j5ep.RouteProfile():
        return 'RouteProfile';
      case _ix4aepwk.RouteRefused():
        return 'RouteRefused';
      case _ic7f85bc.RouteStretch():
        return 'RouteStretch';
      case _iadh29yw.Place():
        return 'Place';
      case _ihbxkwke.SearchRefused():
        return 'SearchRefused';
      case _imwvu2mn.StrengthPlan():
        return 'StrengthPlan';
      case _i9m2f53e.WeatherHour():
        return 'WeatherHour';
      case _ieu1vbq0.WeatherRefused():
        return 'WeatherRefused';
      case _i1mqkkn3.BodyWeight():
        return 'BodyWeight';
      case _i5b9b17z.Workout():
        return 'Workout';
      case _i92mefto.WorkoutSeries():
        return 'WorkoutSeries';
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
    if (dataClassName == 'Day') {
      return deserialize<_ikmv9f3y.Day>(data['data']);
    }
    if (dataClassName == 'DaySeries') {
      return deserialize<_ir1ofny6.DaySeries>(data['data']);
    }
    if (dataClassName == 'Night') {
      return deserialize<_i17cgxdf.Night>(data['data']);
    }
    if (dataClassName == 'TrainingPlace') {
      return deserialize<_icbb9j80.TrainingPlace>(data['data']);
    }
    if (dataClassName == 'LoopFirmware') {
      return deserialize<_i4qollgq.LoopFirmware>(data['data']);
    }
    if (dataClassName == 'LoopFirmwareRefused') {
      return deserialize<_ipcwdy0l.LoopFirmwareRefused>(data['data']);
    }
    if (dataClassName == 'MapSource') {
      return deserialize<_ikw0qg8x.MapSource>(data['data']);
    }
    if (dataClassName == 'Plan') {
      return deserialize<_i45prw73.Plan>(data['data']);
    }
    if (dataClassName == 'ContentKey') {
      return deserialize<_imed3x5d.ContentKey>(data['data']);
    }
    if (dataClassName == 'Profile') {
      return deserialize<_ia5j8fch.Profile>(data['data']);
    }
    if (dataClassName == 'SavedRoute') {
      return deserialize<_i0mgeh8t.SavedRoute>(data['data']);
    }
    if (dataClassName == 'PlannedRoute') {
      return deserialize<_ikjgxraq.PlannedRoute>(data['data']);
    }
    if (dataClassName == 'RouteHint') {
      return deserialize<_if6974nb.RouteHint>(data['data']);
    }
    if (dataClassName == 'RoutePoint') {
      return deserialize<_isqtfus6.RoutePoint>(data['data']);
    }
    if (dataClassName == 'RouteProfile') {
      return deserialize<_ifl4j5ep.RouteProfile>(data['data']);
    }
    if (dataClassName == 'RouteRefused') {
      return deserialize<_ix4aepwk.RouteRefused>(data['data']);
    }
    if (dataClassName == 'RouteStretch') {
      return deserialize<_ic7f85bc.RouteStretch>(data['data']);
    }
    if (dataClassName == 'Place') {
      return deserialize<_iadh29yw.Place>(data['data']);
    }
    if (dataClassName == 'SearchRefused') {
      return deserialize<_ihbxkwke.SearchRefused>(data['data']);
    }
    if (dataClassName == 'StrengthPlan') {
      return deserialize<_imwvu2mn.StrengthPlan>(data['data']);
    }
    if (dataClassName == 'WeatherHour') {
      return deserialize<_i9m2f53e.WeatherHour>(data['data']);
    }
    if (dataClassName == 'WeatherRefused') {
      return deserialize<_ieu1vbq0.WeatherRefused>(data['data']);
    }
    if (dataClassName == 'BodyWeight') {
      return deserialize<_i1mqkkn3.BodyWeight>(data['data']);
    }
    if (dataClassName == 'Workout') {
      return deserialize<_i5b9b17z.Workout>(data['data']);
    }
    if (dataClassName == 'WorkoutSeries') {
      return deserialize<_i92mefto.WorkoutSeries>(data['data']);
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
    _i4gzqx1y.Protocol().registerHostProtocol('halkyone_taygete', this);
    _iaic.Protocol().registerHostProtocol('halkyone_taygete', this);
    _ipulbpi2.Protocol().registerHostProtocol('halkyone_taygete', this);
    _iacc.Protocol().registerHostProtocol('halkyone_taygete', this);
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
      case _ikmv9f3y.Day:
        return _ikmv9f3y.Day.t;
      case _ir1ofny6.DaySeries:
        return _ir1ofny6.DaySeries.t;
      case _i17cgxdf.Night:
        return _i17cgxdf.Night.t;
      case _icbb9j80.TrainingPlace:
        return _icbb9j80.TrainingPlace.t;
      case _i45prw73.Plan:
        return _i45prw73.Plan.t;
      case _imed3x5d.ContentKey:
        return _imed3x5d.ContentKey.t;
      case _ia5j8fch.Profile:
        return _ia5j8fch.Profile.t;
      case _i0mgeh8t.SavedRoute:
        return _i0mgeh8t.SavedRoute.t;
      case _imwvu2mn.StrengthPlan:
        return _imwvu2mn.StrengthPlan.t;
      case _i1mqkkn3.BodyWeight:
        return _i1mqkkn3.BodyWeight.t;
      case _i5b9b17z.Workout:
        return _i5b9b17z.Workout.t;
      case _i92mefto.WorkoutSeries:
        return _i92mefto.WorkoutSeries.t;
    }
    return null;
  }

  @override
  List<_isd.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isd.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_taygete';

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
