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
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart'
    as _izehhkf5;

import 'journal/dream.dart' as _is2va3v7;
import 'library/lesson_done.dart' as _iji1zgj1;
import 'library/library_audio.dart' as _i7e5zeo1;
import 'library/library_catalogue.dart' as _iy25urx6;
import 'library/library_category.dart' as _i5arxw0y;
import 'library/library_course.dart' as _iq670z17;
import 'library/library_item.dart' as _i68e1vb3;
import 'library/library_lesson.dart' as _io7s64zq;
import 'privacy/content_key.dart' as _imed3x5d;
import 'settings/enhydra_settings.dart' as _ic3ba26i;
import 'sitting/sitting.dart' as _ic8w2fbu;
export 'journal/dream.dart';
export 'library/lesson_done.dart';
export 'library/library_audio.dart';
export 'library/library_catalogue.dart';
export 'library/library_category.dart';
export 'library/library_course.dart';
export 'library/library_item.dart';
export 'library/library_lesson.dart';
export 'privacy/content_key.dart';
export 'settings/enhydra_settings.dart';
export 'sitting/sitting.dart';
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
          _is.getType<_is2va3v7.Dream>,
          _is.getType<_iji1zgj1.LessonDone>,
          _is.getType<_i7e5zeo1.LibraryAudio>,
          _is.getType<_iy25urx6.LibraryCatalogue>,
          _is.getType<_i5arxw0y.LibraryCategory>,
          _is.getType<_iq670z17.LibraryCourse>,
          _is.getType<_i68e1vb3.LibraryItem>,
          _is.getType<_io7s64zq.LibraryLesson>,
          _is.getType<_imed3x5d.ContentKey>,
          _is.getType<_ic3ba26i.EnhydraSettings>,
          _is.getType<_ic8w2fbu.Sitting>,
          _is.getType<_is2va3v7.Dream?>,
          _is.getType<_iji1zgj1.LessonDone?>,
          _is.getType<_i7e5zeo1.LibraryAudio?>,
          _is.getType<_iy25urx6.LibraryCatalogue?>,
          _is.getType<_i5arxw0y.LibraryCategory?>,
          _is.getType<_iq670z17.LibraryCourse?>,
          _is.getType<_i68e1vb3.LibraryItem?>,
          _is.getType<_io7s64zq.LibraryLesson?>,
          _is.getType<_imed3x5d.ContentKey?>,
          _is.getType<_ic3ba26i.EnhydraSettings?>,
          _is.getType<_ic8w2fbu.Sitting?>,
          _is.getType<List<_i68e1vb3.LibraryItem>>,
          _is.getType<List<_iq670z17.LibraryCourse>>,
          _is.getType<List<_i5arxw0y.LibraryCategory>>,
          _is.getType<List<_io7s64zq.LibraryLesson>>,
          _is.getType<List<_i7e5zeo1.LibraryAudio>>,
        ],
        modules: const [
          _ix7z5lt9.Protocol.new,
          _iais.Protocol.new,
          _izehhkf5.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'Dream',
          'LessonDone',
          'LibraryAudio',
          'LibraryCatalogue',
          'LibraryCategory',
          'LibraryCourse',
          'LibraryItem',
          'LibraryLesson',
          'ContentKey',
          'EnhydraSettings',
          'Sitting',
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
      name: 'content_key',
      dartName: 'ContentKey',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          name: 'sealedKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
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
      name: 'dream',
      dartName: 'Dream',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'dream_fk_0',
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
          indexName: 'dream_space_idx',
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
      name: 'lesson_done',
      dartName: 'LessonDone',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'lesson_done_fk_0',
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
          indexName: 'lesson_done_space_idx',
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
      name: 'meditate_settings',
      dartName: 'EnhydraSettings',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'meditate_settings_fk_0',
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
          indexName: 'meditate_settings_space_idx',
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
      name: 'sitting',
      dartName: 'Sitting',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'sitting_fk_0',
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
          indexName: 'sitting_space_idx',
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

    if (t == _is2va3v7.Dream) {
      return _is2va3v7.Dream.fromJson(data) as T;
    }
    if (t == _iji1zgj1.LessonDone) {
      return _iji1zgj1.LessonDone.fromJson(data) as T;
    }
    if (t == _i7e5zeo1.LibraryAudio) {
      return _i7e5zeo1.LibraryAudio.fromJson(data) as T;
    }
    if (t == _iy25urx6.LibraryCatalogue) {
      return _iy25urx6.LibraryCatalogue.fromJson(data) as T;
    }
    if (t == _i5arxw0y.LibraryCategory) {
      return _i5arxw0y.LibraryCategory.fromJson(data) as T;
    }
    if (t == _iq670z17.LibraryCourse) {
      return _iq670z17.LibraryCourse.fromJson(data) as T;
    }
    if (t == _i68e1vb3.LibraryItem) {
      return _i68e1vb3.LibraryItem.fromJson(data) as T;
    }
    if (t == _io7s64zq.LibraryLesson) {
      return _io7s64zq.LibraryLesson.fromJson(data) as T;
    }
    if (t == _imed3x5d.ContentKey) {
      return _imed3x5d.ContentKey.fromJson(data) as T;
    }
    if (t == _ic3ba26i.EnhydraSettings) {
      return _ic3ba26i.EnhydraSettings.fromJson(data) as T;
    }
    if (t == _ic8w2fbu.Sitting) {
      return _ic8w2fbu.Sitting.fromJson(data) as T;
    }
    if (t == _is.getType<_is2va3v7.Dream?>()) {
      return (data != null ? _is2va3v7.Dream.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iji1zgj1.LessonDone?>()) {
      return (data != null ? _iji1zgj1.LessonDone.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i7e5zeo1.LibraryAudio?>()) {
      return (data != null ? _i7e5zeo1.LibraryAudio.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iy25urx6.LibraryCatalogue?>()) {
      return (data != null ? _iy25urx6.LibraryCatalogue.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i5arxw0y.LibraryCategory?>()) {
      return (data != null ? _i5arxw0y.LibraryCategory.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iq670z17.LibraryCourse?>()) {
      return (data != null ? _iq670z17.LibraryCourse.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i68e1vb3.LibraryItem?>()) {
      return (data != null ? _i68e1vb3.LibraryItem.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_io7s64zq.LibraryLesson?>()) {
      return (data != null ? _io7s64zq.LibraryLesson.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_imed3x5d.ContentKey?>()) {
      return (data != null ? _imed3x5d.ContentKey.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ic3ba26i.EnhydraSettings?>()) {
      return (data != null ? _ic3ba26i.EnhydraSettings.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ic8w2fbu.Sitting?>()) {
      return (data != null ? _ic8w2fbu.Sitting.fromJson(data) : null) as T;
    }
    if (t == List<_i68e1vb3.LibraryItem>) {
      return (data as List)
              .map((e) => deserialize<_i68e1vb3.LibraryItem>(e))
              .toList()
          as T;
    }
    if (t == List<_iq670z17.LibraryCourse>) {
      return (data as List)
              .map((e) => deserialize<_iq670z17.LibraryCourse>(e))
              .toList()
          as T;
    }
    if (t == List<_i5arxw0y.LibraryCategory>) {
      return (data as List)
              .map((e) => deserialize<_i5arxw0y.LibraryCategory>(e))
              .toList()
          as T;
    }
    if (t == List<_io7s64zq.LibraryLesson>) {
      return (data as List)
              .map((e) => deserialize<_io7s64zq.LibraryLesson>(e))
              .toList()
          as T;
    }
    if (t == List<_i7e5zeo1.LibraryAudio>) {
      return (data as List)
              .map((e) => deserialize<_i7e5zeo1.LibraryAudio>(e))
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
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _is2va3v7.Dream => 'Dream',
      _iji1zgj1.LessonDone => 'LessonDone',
      _i7e5zeo1.LibraryAudio => 'LibraryAudio',
      _iy25urx6.LibraryCatalogue => 'LibraryCatalogue',
      _i5arxw0y.LibraryCategory => 'LibraryCategory',
      _iq670z17.LibraryCourse => 'LibraryCourse',
      _i68e1vb3.LibraryItem => 'LibraryItem',
      _io7s64zq.LibraryLesson => 'LibraryLesson',
      _imed3x5d.ContentKey => 'ContentKey',
      _ic3ba26i.EnhydraSettings => 'EnhydraSettings',
      _ic8w2fbu.Sitting => 'Sitting',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_enhydra.',
        '',
      );
    }

    switch (data) {
      case _is2va3v7.Dream():
        return 'Dream';
      case _iji1zgj1.LessonDone():
        return 'LessonDone';
      case _i7e5zeo1.LibraryAudio():
        return 'LibraryAudio';
      case _iy25urx6.LibraryCatalogue():
        return 'LibraryCatalogue';
      case _i5arxw0y.LibraryCategory():
        return 'LibraryCategory';
      case _iq670z17.LibraryCourse():
        return 'LibraryCourse';
      case _i68e1vb3.LibraryItem():
        return 'LibraryItem';
      case _io7s64zq.LibraryLesson():
        return 'LibraryLesson';
      case _imed3x5d.ContentKey():
        return 'ContentKey';
      case _ic3ba26i.EnhydraSettings():
        return 'EnhydraSettings';
      case _ic8w2fbu.Sitting():
        return 'Sitting';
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
    if (dataClassName == 'Dream') {
      return deserialize<_is2va3v7.Dream>(data['data']);
    }
    if (dataClassName == 'LessonDone') {
      return deserialize<_iji1zgj1.LessonDone>(data['data']);
    }
    if (dataClassName == 'LibraryAudio') {
      return deserialize<_i7e5zeo1.LibraryAudio>(data['data']);
    }
    if (dataClassName == 'LibraryCatalogue') {
      return deserialize<_iy25urx6.LibraryCatalogue>(data['data']);
    }
    if (dataClassName == 'LibraryCategory') {
      return deserialize<_i5arxw0y.LibraryCategory>(data['data']);
    }
    if (dataClassName == 'LibraryCourse') {
      return deserialize<_iq670z17.LibraryCourse>(data['data']);
    }
    if (dataClassName == 'LibraryItem') {
      return deserialize<_i68e1vb3.LibraryItem>(data['data']);
    }
    if (dataClassName == 'LibraryLesson') {
      return deserialize<_io7s64zq.LibraryLesson>(data['data']);
    }
    if (dataClassName == 'ContentKey') {
      return deserialize<_imed3x5d.ContentKey>(data['data']);
    }
    if (dataClassName == 'EnhydraSettings') {
      return deserialize<_ic3ba26i.EnhydraSettings>(data['data']);
    }
    if (dataClassName == 'Sitting') {
      return deserialize<_ic8w2fbu.Sitting>(data['data']);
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
    _ix7z5lt9.Protocol().registerHostProtocol('halkyone_enhydra', this);
    _iais.Protocol().registerHostProtocol('halkyone_enhydra', this);
    _izehhkf5.Protocol().registerHostProtocol('halkyone_enhydra', this);
    _iacs.Protocol().registerHostProtocol('halkyone_enhydra', this);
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
      case _is2va3v7.Dream:
        return _is2va3v7.Dream.t;
      case _iji1zgj1.LessonDone:
        return _iji1zgj1.LessonDone.t;
      case _imed3x5d.ContentKey:
        return _imed3x5d.ContentKey.t;
      case _ic3ba26i.EnhydraSettings:
        return _ic3ba26i.EnhydraSettings.t;
      case _ic8w2fbu.Sitting:
        return _ic8w2fbu.Sitting.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_enhydra';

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
