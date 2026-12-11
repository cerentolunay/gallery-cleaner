// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $MediaRefsTable extends MediaRefs
    with TableInfo<$MediaRefsTable, MediaRefRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaRefsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  @override
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nativeIdMeta = const VerificationMeta(
    'nativeId',
  );
  @override
  late final GeneratedColumn<String> nativeId = GeneratedColumn<String>(
    'native_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<String?, String> volume =
      GeneratedColumn<String>(
        'volume',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      ).withConverter<String?>($MediaRefsTable.$convertervolume);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> capturedAt =
      GeneratedColumn<int>(
        'captured_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MediaRefsTable.$convertercapturedAtn);
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favorite" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastSeenAt =
      GeneratedColumn<int>(
        'last_seen_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MediaRefsTable.$converterlastSeenAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    platform,
    nativeId,
    volume,
    capturedAt,
    width,
    height,
    bytes,
    favorite,
    lastSeenAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_ref';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaRefRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    } else if (isInserting) {
      context.missing(_platformMeta);
    }
    if (data.containsKey('native_id')) {
      context.handle(
        _nativeIdMeta,
        nativeId.isAcceptableOrUnknown(data['native_id']!, _nativeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nativeIdMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {platform, nativeId, volume},
  ];
  @override
  MediaRefRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaRefRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      nativeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}native_id'],
      )!,
      volume: $MediaRefsTable.$convertervolume.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}volume'],
        )!,
      ),
      capturedAt: $MediaRefsTable.$convertercapturedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}captured_at'],
        ),
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      ),
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favorite'],
      ),
      lastSeenAt: $MediaRefsTable.$converterlastSeenAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_seen_at'],
        )!,
      ),
    );
  }

  @override
  $MediaRefsTable createAlias(String alias) {
    return $MediaRefsTable(attachedDatabase, alias);
  }

  static TypeConverter<String?, String> $convertervolume =
      const NormalizedVolumeConverter();
  static TypeConverter<DateTime, int> $convertercapturedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $convertercapturedAtn =
      NullAwareTypeConverter.wrap($convertercapturedAt);
  static TypeConverter<DateTime, int> $converterlastSeenAt =
      const UtcDateTimeConverter();
}

class MediaRefRow extends DataClass implements Insertable<MediaRefRow> {
  final String id;
  final String platform;
  final String nativeId;
  final String? volume;
  final DateTime? capturedAt;
  final int? width;
  final int? height;
  final int? bytes;
  final bool? favorite;
  final DateTime lastSeenAt;
  const MediaRefRow({
    required this.id,
    required this.platform,
    required this.nativeId,
    this.volume,
    this.capturedAt,
    this.width,
    this.height,
    this.bytes,
    this.favorite,
    required this.lastSeenAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['platform'] = Variable<String>(platform);
    map['native_id'] = Variable<String>(nativeId);
    if (!nullToAbsent || volume != null) {
      map['volume'] = Variable<String>(
        $MediaRefsTable.$convertervolume.toSql(volume),
      );
    }
    if (!nullToAbsent || capturedAt != null) {
      map['captured_at'] = Variable<int>(
        $MediaRefsTable.$convertercapturedAtn.toSql(capturedAt),
      );
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || bytes != null) {
      map['bytes'] = Variable<int>(bytes);
    }
    if (!nullToAbsent || favorite != null) {
      map['favorite'] = Variable<bool>(favorite);
    }
    {
      map['last_seen_at'] = Variable<int>(
        $MediaRefsTable.$converterlastSeenAt.toSql(lastSeenAt),
      );
    }
    return map;
  }

  MediaRefsCompanion toCompanion(bool nullToAbsent) {
    return MediaRefsCompanion(
      id: Value(id),
      platform: Value(platform),
      nativeId: Value(nativeId),
      volume: volume == null && nullToAbsent
          ? const Value.absent()
          : Value(volume),
      capturedAt: capturedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(capturedAt),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      bytes: bytes == null && nullToAbsent
          ? const Value.absent()
          : Value(bytes),
      favorite: favorite == null && nullToAbsent
          ? const Value.absent()
          : Value(favorite),
      lastSeenAt: Value(lastSeenAt),
    );
  }

  factory MediaRefRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaRefRow(
      id: serializer.fromJson<String>(json['id']),
      platform: serializer.fromJson<String>(json['platform']),
      nativeId: serializer.fromJson<String>(json['nativeId']),
      volume: serializer.fromJson<String?>(json['volume']),
      capturedAt: serializer.fromJson<DateTime?>(json['capturedAt']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      bytes: serializer.fromJson<int?>(json['bytes']),
      favorite: serializer.fromJson<bool?>(json['favorite']),
      lastSeenAt: serializer.fromJson<DateTime>(json['lastSeenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'platform': serializer.toJson<String>(platform),
      'nativeId': serializer.toJson<String>(nativeId),
      'volume': serializer.toJson<String?>(volume),
      'capturedAt': serializer.toJson<DateTime?>(capturedAt),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'bytes': serializer.toJson<int?>(bytes),
      'favorite': serializer.toJson<bool?>(favorite),
      'lastSeenAt': serializer.toJson<DateTime>(lastSeenAt),
    };
  }

  MediaRefRow copyWith({
    String? id,
    String? platform,
    String? nativeId,
    Value<String?> volume = const Value.absent(),
    Value<DateTime?> capturedAt = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> bytes = const Value.absent(),
    Value<bool?> favorite = const Value.absent(),
    DateTime? lastSeenAt,
  }) => MediaRefRow(
    id: id ?? this.id,
    platform: platform ?? this.platform,
    nativeId: nativeId ?? this.nativeId,
    volume: volume.present ? volume.value : this.volume,
    capturedAt: capturedAt.present ? capturedAt.value : this.capturedAt,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    bytes: bytes.present ? bytes.value : this.bytes,
    favorite: favorite.present ? favorite.value : this.favorite,
    lastSeenAt: lastSeenAt ?? this.lastSeenAt,
  );
  MediaRefRow copyWithCompanion(MediaRefsCompanion data) {
    return MediaRefRow(
      id: data.id.present ? data.id.value : this.id,
      platform: data.platform.present ? data.platform.value : this.platform,
      nativeId: data.nativeId.present ? data.nativeId.value : this.nativeId,
      volume: data.volume.present ? data.volume.value : this.volume,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      lastSeenAt: data.lastSeenAt.present
          ? data.lastSeenAt.value
          : this.lastSeenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaRefRow(')
          ..write('id: $id, ')
          ..write('platform: $platform, ')
          ..write('nativeId: $nativeId, ')
          ..write('volume: $volume, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('bytes: $bytes, ')
          ..write('favorite: $favorite, ')
          ..write('lastSeenAt: $lastSeenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    platform,
    nativeId,
    volume,
    capturedAt,
    width,
    height,
    bytes,
    favorite,
    lastSeenAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaRefRow &&
          other.id == this.id &&
          other.platform == this.platform &&
          other.nativeId == this.nativeId &&
          other.volume == this.volume &&
          other.capturedAt == this.capturedAt &&
          other.width == this.width &&
          other.height == this.height &&
          other.bytes == this.bytes &&
          other.favorite == this.favorite &&
          other.lastSeenAt == this.lastSeenAt);
}

class MediaRefsCompanion extends UpdateCompanion<MediaRefRow> {
  final Value<String> id;
  final Value<String> platform;
  final Value<String> nativeId;
  final Value<String?> volume;
  final Value<DateTime?> capturedAt;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> bytes;
  final Value<bool?> favorite;
  final Value<DateTime> lastSeenAt;
  final Value<int> rowid;
  const MediaRefsCompanion({
    this.id = const Value.absent(),
    this.platform = const Value.absent(),
    this.nativeId = const Value.absent(),
    this.volume = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.bytes = const Value.absent(),
    this.favorite = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaRefsCompanion.insert({
    required String id,
    required String platform,
    required String nativeId,
    this.volume = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.bytes = const Value.absent(),
    this.favorite = const Value.absent(),
    required DateTime lastSeenAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       platform = Value(platform),
       nativeId = Value(nativeId),
       lastSeenAt = Value(lastSeenAt);
  static Insertable<MediaRefRow> custom({
    Expression<String>? id,
    Expression<String>? platform,
    Expression<String>? nativeId,
    Expression<String>? volume,
    Expression<int>? capturedAt,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? bytes,
    Expression<bool>? favorite,
    Expression<int>? lastSeenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (platform != null) 'platform': platform,
      if (nativeId != null) 'native_id': nativeId,
      if (volume != null) 'volume': volume,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (bytes != null) 'bytes': bytes,
      if (favorite != null) 'favorite': favorite,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaRefsCompanion copyWith({
    Value<String>? id,
    Value<String>? platform,
    Value<String>? nativeId,
    Value<String?>? volume,
    Value<DateTime?>? capturedAt,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? bytes,
    Value<bool?>? favorite,
    Value<DateTime>? lastSeenAt,
    Value<int>? rowid,
  }) {
    return MediaRefsCompanion(
      id: id ?? this.id,
      platform: platform ?? this.platform,
      nativeId: nativeId ?? this.nativeId,
      volume: volume ?? this.volume,
      capturedAt: capturedAt ?? this.capturedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      bytes: bytes ?? this.bytes,
      favorite: favorite ?? this.favorite,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (nativeId.present) {
      map['native_id'] = Variable<String>(nativeId.value);
    }
    if (volume.present) {
      map['volume'] = Variable<String>(
        $MediaRefsTable.$convertervolume.toSql(volume.value),
      );
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(
        $MediaRefsTable.$convertercapturedAtn.toSql(capturedAt.value),
      );
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<int>(
        $MediaRefsTable.$converterlastSeenAt.toSql(lastSeenAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaRefsCompanion(')
          ..write('id: $id, ')
          ..write('platform: $platform, ')
          ..write('nativeId: $nativeId, ')
          ..write('volume: $volume, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('bytes: $bytes, ')
          ..write('favorite: $favorite, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CleaningSessionsTable extends CleaningSessions
    with TableInfo<$CleaningSessionsTable, CleaningSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CleaningSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filterJsonMeta = const VerificationMeta(
    'filterJson',
  );
  @override
  late final GeneratedColumn<String> filterJson = GeneratedColumn<String>(
    'filter_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CleaningSessionsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CleaningSessionsTable.$converterupdatedAt);
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  @override
  late final GeneratedColumn<int> cursor = GeneratedColumn<int>(
    'cursor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    status,
    filterJson,
    createdAt,
    updatedAt,
    cursor,
    revision,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cleaning_session';
  @override
  VerificationContext validateIntegrity(
    Insertable<CleaningSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('filter_json')) {
      context.handle(
        _filterJsonMeta,
        filterJson.isAcceptableOrUnknown(data['filter_json']!, _filterJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_filterJsonMeta);
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CleaningSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CleaningSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      filterJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filter_json'],
      )!,
      createdAt: $CleaningSessionsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $CleaningSessionsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cursor'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
    );
  }

  @override
  $CleaningSessionsTable createAlias(String alias) {
    return $CleaningSessionsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
}

class CleaningSessionRow extends DataClass
    implements Insertable<CleaningSessionRow> {
  final String id;
  final String status;
  final String filterJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? cursor;
  final int revision;
  const CleaningSessionRow({
    required this.id,
    required this.status,
    required this.filterJson,
    required this.createdAt,
    required this.updatedAt,
    this.cursor,
    required this.revision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['status'] = Variable<String>(status);
    map['filter_json'] = Variable<String>(filterJson);
    {
      map['created_at'] = Variable<int>(
        $CleaningSessionsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $CleaningSessionsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || cursor != null) {
      map['cursor'] = Variable<int>(cursor);
    }
    map['revision'] = Variable<int>(revision);
    return map;
  }

  CleaningSessionsCompanion toCompanion(bool nullToAbsent) {
    return CleaningSessionsCompanion(
      id: Value(id),
      status: Value(status),
      filterJson: Value(filterJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      cursor: cursor == null && nullToAbsent
          ? const Value.absent()
          : Value(cursor),
      revision: Value(revision),
    );
  }

  factory CleaningSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CleaningSessionRow(
      id: serializer.fromJson<String>(json['id']),
      status: serializer.fromJson<String>(json['status']),
      filterJson: serializer.fromJson<String>(json['filterJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      cursor: serializer.fromJson<int?>(json['cursor']),
      revision: serializer.fromJson<int>(json['revision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'status': serializer.toJson<String>(status),
      'filterJson': serializer.toJson<String>(filterJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'cursor': serializer.toJson<int?>(cursor),
      'revision': serializer.toJson<int>(revision),
    };
  }

  CleaningSessionRow copyWith({
    String? id,
    String? status,
    String? filterJson,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<int?> cursor = const Value.absent(),
    int? revision,
  }) => CleaningSessionRow(
    id: id ?? this.id,
    status: status ?? this.status,
    filterJson: filterJson ?? this.filterJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    cursor: cursor.present ? cursor.value : this.cursor,
    revision: revision ?? this.revision,
  );
  CleaningSessionRow copyWithCompanion(CleaningSessionsCompanion data) {
    return CleaningSessionRow(
      id: data.id.present ? data.id.value : this.id,
      status: data.status.present ? data.status.value : this.status,
      filterJson: data.filterJson.present
          ? data.filterJson.value
          : this.filterJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      revision: data.revision.present ? data.revision.value : this.revision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CleaningSessionRow(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('filterJson: $filterJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cursor: $cursor, ')
          ..write('revision: $revision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    status,
    filterJson,
    createdAt,
    updatedAt,
    cursor,
    revision,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CleaningSessionRow &&
          other.id == this.id &&
          other.status == this.status &&
          other.filterJson == this.filterJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.cursor == this.cursor &&
          other.revision == this.revision);
}

class CleaningSessionsCompanion extends UpdateCompanion<CleaningSessionRow> {
  final Value<String> id;
  final Value<String> status;
  final Value<String> filterJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int?> cursor;
  final Value<int> revision;
  final Value<int> rowid;
  const CleaningSessionsCompanion({
    this.id = const Value.absent(),
    this.status = const Value.absent(),
    this.filterJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.cursor = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CleaningSessionsCompanion.insert({
    required String id,
    required String status,
    required String filterJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.cursor = const Value.absent(),
    this.revision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       status = Value(status),
       filterJson = Value(filterJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CleaningSessionRow> custom({
    Expression<String>? id,
    Expression<String>? status,
    Expression<String>? filterJson,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? cursor,
    Expression<int>? revision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (status != null) 'status': status,
      if (filterJson != null) 'filter_json': filterJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (cursor != null) 'cursor': cursor,
      if (revision != null) 'revision': revision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CleaningSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? status,
    Value<String>? filterJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int?>? cursor,
    Value<int>? revision,
    Value<int>? rowid,
  }) {
    return CleaningSessionsCompanion(
      id: id ?? this.id,
      status: status ?? this.status,
      filterJson: filterJson ?? this.filterJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      cursor: cursor ?? this.cursor,
      revision: revision ?? this.revision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (filterJson.present) {
      map['filter_json'] = Variable<String>(filterJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $CleaningSessionsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $CleaningSessionsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (cursor.present) {
      map['cursor'] = Variable<int>(cursor.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CleaningSessionsCompanion(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('filterJson: $filterJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cursor: $cursor, ')
          ..write('revision: $revision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionItemsTable extends SessionItems
    with TableInfo<$SessionItemsTable, SessionItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cleaning_session (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_ref (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  @override
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decisionMeta = const VerificationMeta(
    'decision',
  );
  @override
  late final GeneratedColumn<String> decision = GeneratedColumn<String>(
    'decision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, mediaId, ordinal, decision];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_item';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
      );
    } else if (isInserting) {
      context.missing(_ordinalMeta);
    }
    if (data.containsKey('decision')) {
      context.handle(
        _decisionMeta,
        decision.isAcceptableOrUnknown(data['decision']!, _decisionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, mediaId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sessionId, ordinal},
  ];
  @override
  SessionItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionItemRow(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      decision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decision'],
      ),
    );
  }

  @override
  $SessionItemsTable createAlias(String alias) {
    return $SessionItemsTable(attachedDatabase, alias);
  }
}

class SessionItemRow extends DataClass implements Insertable<SessionItemRow> {
  final String sessionId;
  final String mediaId;
  final int ordinal;

  /// NULL is unreviewed, including undo back to the initial state.
  final String? decision;
  const SessionItemRow({
    required this.sessionId,
    required this.mediaId,
    required this.ordinal,
    this.decision,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['media_id'] = Variable<String>(mediaId);
    map['ordinal'] = Variable<int>(ordinal);
    if (!nullToAbsent || decision != null) {
      map['decision'] = Variable<String>(decision);
    }
    return map;
  }

  SessionItemsCompanion toCompanion(bool nullToAbsent) {
    return SessionItemsCompanion(
      sessionId: Value(sessionId),
      mediaId: Value(mediaId),
      ordinal: Value(ordinal),
      decision: decision == null && nullToAbsent
          ? const Value.absent()
          : Value(decision),
    );
  }

  factory SessionItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionItemRow(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      ordinal: serializer.fromJson<int>(json['ordinal']),
      decision: serializer.fromJson<String?>(json['decision']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'mediaId': serializer.toJson<String>(mediaId),
      'ordinal': serializer.toJson<int>(ordinal),
      'decision': serializer.toJson<String?>(decision),
    };
  }

  SessionItemRow copyWith({
    String? sessionId,
    String? mediaId,
    int? ordinal,
    Value<String?> decision = const Value.absent(),
  }) => SessionItemRow(
    sessionId: sessionId ?? this.sessionId,
    mediaId: mediaId ?? this.mediaId,
    ordinal: ordinal ?? this.ordinal,
    decision: decision.present ? decision.value : this.decision,
  );
  SessionItemRow copyWithCompanion(SessionItemsCompanion data) {
    return SessionItemRow(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
      decision: data.decision.present ? data.decision.value : this.decision,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionItemRow(')
          ..write('sessionId: $sessionId, ')
          ..write('mediaId: $mediaId, ')
          ..write('ordinal: $ordinal, ')
          ..write('decision: $decision')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, mediaId, ordinal, decision);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionItemRow &&
          other.sessionId == this.sessionId &&
          other.mediaId == this.mediaId &&
          other.ordinal == this.ordinal &&
          other.decision == this.decision);
}

class SessionItemsCompanion extends UpdateCompanion<SessionItemRow> {
  final Value<String> sessionId;
  final Value<String> mediaId;
  final Value<int> ordinal;
  final Value<String?> decision;
  final Value<int> rowid;
  const SessionItemsCompanion({
    this.sessionId = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.ordinal = const Value.absent(),
    this.decision = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionItemsCompanion.insert({
    required String sessionId,
    required String mediaId,
    required int ordinal,
    this.decision = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       mediaId = Value(mediaId),
       ordinal = Value(ordinal);
  static Insertable<SessionItemRow> custom({
    Expression<String>? sessionId,
    Expression<String>? mediaId,
    Expression<int>? ordinal,
    Expression<String>? decision,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (mediaId != null) 'media_id': mediaId,
      if (ordinal != null) 'ordinal': ordinal,
      if (decision != null) 'decision': decision,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionItemsCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? mediaId,
    Value<int>? ordinal,
    Value<String?>? decision,
    Value<int>? rowid,
  }) {
    return SessionItemsCompanion(
      sessionId: sessionId ?? this.sessionId,
      mediaId: mediaId ?? this.mediaId,
      ordinal: ordinal ?? this.ordinal,
      decision: decision ?? this.decision,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
    }
    if (decision.present) {
      map['decision'] = Variable<String>(decision.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionItemsCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('mediaId: $mediaId, ')
          ..write('ordinal: $ordinal, ')
          ..write('decision: $decision, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DecisionEventsTable extends DecisionEvents
    with TableInfo<$DecisionEventsTable, DecisionEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecisionEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cleaning_session (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_ref (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _previousDecisionMeta = const VerificationMeta(
    'previousDecision',
  );
  @override
  late final GeneratedColumn<String> previousDecision = GeneratedColumn<String>(
    'previous_decision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newDecisionMeta = const VerificationMeta(
    'newDecision',
  );
  @override
  late final GeneratedColumn<String> newDecision = GeneratedColumn<String>(
    'new_decision',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($DecisionEventsTable.$convertercreatedAt);
  static const VerificationMeta _undoTargetMeta = const VerificationMeta(
    'undoTarget',
  );
  @override
  late final GeneratedColumn<String> undoTarget = GeneratedColumn<String>(
    'undo_target',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decision_event (event_id) ON DELETE RESTRICT',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    eventId,
    sessionId,
    mediaId,
    previousDecision,
    newDecision,
    sequence,
    createdAt,
    undoTarget,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decision_event';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecisionEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('previous_decision')) {
      context.handle(
        _previousDecisionMeta,
        previousDecision.isAcceptableOrUnknown(
          data['previous_decision']!,
          _previousDecisionMeta,
        ),
      );
    }
    if (data.containsKey('new_decision')) {
      context.handle(
        _newDecisionMeta,
        newDecision.isAcceptableOrUnknown(
          data['new_decision']!,
          _newDecisionMeta,
        ),
      );
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    if (data.containsKey('undo_target')) {
      context.handle(
        _undoTargetMeta,
        undoTarget.isAcceptableOrUnknown(data['undo_target']!, _undoTargetMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sessionId, sequence},
  ];
  @override
  DecisionEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecisionEventRow(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      previousDecision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_decision'],
      ),
      newDecision: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_decision'],
      ),
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      createdAt: $DecisionEventsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      undoTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}undo_target'],
      ),
    );
  }

  @override
  $DecisionEventsTable createAlias(String alias) {
    return $DecisionEventsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
}

class DecisionEventRow extends DataClass
    implements Insertable<DecisionEventRow> {
  final String eventId;
  final String sessionId;
  final String mediaId;
  final String? previousDecision;
  final String? newDecision;
  final int sequence;
  final DateTime createdAt;
  final String? undoTarget;
  const DecisionEventRow({
    required this.eventId,
    required this.sessionId,
    required this.mediaId,
    this.previousDecision,
    this.newDecision,
    required this.sequence,
    required this.createdAt,
    this.undoTarget,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    map['session_id'] = Variable<String>(sessionId);
    map['media_id'] = Variable<String>(mediaId);
    if (!nullToAbsent || previousDecision != null) {
      map['previous_decision'] = Variable<String>(previousDecision);
    }
    if (!nullToAbsent || newDecision != null) {
      map['new_decision'] = Variable<String>(newDecision);
    }
    map['sequence'] = Variable<int>(sequence);
    {
      map['created_at'] = Variable<int>(
        $DecisionEventsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    if (!nullToAbsent || undoTarget != null) {
      map['undo_target'] = Variable<String>(undoTarget);
    }
    return map;
  }

  DecisionEventsCompanion toCompanion(bool nullToAbsent) {
    return DecisionEventsCompanion(
      eventId: Value(eventId),
      sessionId: Value(sessionId),
      mediaId: Value(mediaId),
      previousDecision: previousDecision == null && nullToAbsent
          ? const Value.absent()
          : Value(previousDecision),
      newDecision: newDecision == null && nullToAbsent
          ? const Value.absent()
          : Value(newDecision),
      sequence: Value(sequence),
      createdAt: Value(createdAt),
      undoTarget: undoTarget == null && nullToAbsent
          ? const Value.absent()
          : Value(undoTarget),
    );
  }

  factory DecisionEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecisionEventRow(
      eventId: serializer.fromJson<String>(json['eventId']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      previousDecision: serializer.fromJson<String?>(json['previousDecision']),
      newDecision: serializer.fromJson<String?>(json['newDecision']),
      sequence: serializer.fromJson<int>(json['sequence']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      undoTarget: serializer.fromJson<String?>(json['undoTarget']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'eventId': serializer.toJson<String>(eventId),
      'sessionId': serializer.toJson<String>(sessionId),
      'mediaId': serializer.toJson<String>(mediaId),
      'previousDecision': serializer.toJson<String?>(previousDecision),
      'newDecision': serializer.toJson<String?>(newDecision),
      'sequence': serializer.toJson<int>(sequence),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'undoTarget': serializer.toJson<String?>(undoTarget),
    };
  }

  DecisionEventRow copyWith({
    String? eventId,
    String? sessionId,
    String? mediaId,
    Value<String?> previousDecision = const Value.absent(),
    Value<String?> newDecision = const Value.absent(),
    int? sequence,
    DateTime? createdAt,
    Value<String?> undoTarget = const Value.absent(),
  }) => DecisionEventRow(
    eventId: eventId ?? this.eventId,
    sessionId: sessionId ?? this.sessionId,
    mediaId: mediaId ?? this.mediaId,
    previousDecision: previousDecision.present
        ? previousDecision.value
        : this.previousDecision,
    newDecision: newDecision.present ? newDecision.value : this.newDecision,
    sequence: sequence ?? this.sequence,
    createdAt: createdAt ?? this.createdAt,
    undoTarget: undoTarget.present ? undoTarget.value : this.undoTarget,
  );
  DecisionEventRow copyWithCompanion(DecisionEventsCompanion data) {
    return DecisionEventRow(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      previousDecision: data.previousDecision.present
          ? data.previousDecision.value
          : this.previousDecision,
      newDecision: data.newDecision.present
          ? data.newDecision.value
          : this.newDecision,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      undoTarget: data.undoTarget.present
          ? data.undoTarget.value
          : this.undoTarget,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecisionEventRow(')
          ..write('eventId: $eventId, ')
          ..write('sessionId: $sessionId, ')
          ..write('mediaId: $mediaId, ')
          ..write('previousDecision: $previousDecision, ')
          ..write('newDecision: $newDecision, ')
          ..write('sequence: $sequence, ')
          ..write('createdAt: $createdAt, ')
          ..write('undoTarget: $undoTarget')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    sessionId,
    mediaId,
    previousDecision,
    newDecision,
    sequence,
    createdAt,
    undoTarget,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecisionEventRow &&
          other.eventId == this.eventId &&
          other.sessionId == this.sessionId &&
          other.mediaId == this.mediaId &&
          other.previousDecision == this.previousDecision &&
          other.newDecision == this.newDecision &&
          other.sequence == this.sequence &&
          other.createdAt == this.createdAt &&
          other.undoTarget == this.undoTarget);
}

class DecisionEventsCompanion extends UpdateCompanion<DecisionEventRow> {
  final Value<String> eventId;
  final Value<String> sessionId;
  final Value<String> mediaId;
  final Value<String?> previousDecision;
  final Value<String?> newDecision;
  final Value<int> sequence;
  final Value<DateTime> createdAt;
  final Value<String?> undoTarget;
  final Value<int> rowid;
  const DecisionEventsCompanion({
    this.eventId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.previousDecision = const Value.absent(),
    this.newDecision = const Value.absent(),
    this.sequence = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.undoTarget = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DecisionEventsCompanion.insert({
    required String eventId,
    required String sessionId,
    required String mediaId,
    this.previousDecision = const Value.absent(),
    this.newDecision = const Value.absent(),
    required int sequence,
    required DateTime createdAt,
    this.undoTarget = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId),
       sessionId = Value(sessionId),
       mediaId = Value(mediaId),
       sequence = Value(sequence),
       createdAt = Value(createdAt);
  static Insertable<DecisionEventRow> custom({
    Expression<String>? eventId,
    Expression<String>? sessionId,
    Expression<String>? mediaId,
    Expression<String>? previousDecision,
    Expression<String>? newDecision,
    Expression<int>? sequence,
    Expression<int>? createdAt,
    Expression<String>? undoTarget,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (sessionId != null) 'session_id': sessionId,
      if (mediaId != null) 'media_id': mediaId,
      if (previousDecision != null) 'previous_decision': previousDecision,
      if (newDecision != null) 'new_decision': newDecision,
      if (sequence != null) 'sequence': sequence,
      if (createdAt != null) 'created_at': createdAt,
      if (undoTarget != null) 'undo_target': undoTarget,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DecisionEventsCompanion copyWith({
    Value<String>? eventId,
    Value<String>? sessionId,
    Value<String>? mediaId,
    Value<String?>? previousDecision,
    Value<String?>? newDecision,
    Value<int>? sequence,
    Value<DateTime>? createdAt,
    Value<String?>? undoTarget,
    Value<int>? rowid,
  }) {
    return DecisionEventsCompanion(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      mediaId: mediaId ?? this.mediaId,
      previousDecision: previousDecision ?? this.previousDecision,
      newDecision: newDecision ?? this.newDecision,
      sequence: sequence ?? this.sequence,
      createdAt: createdAt ?? this.createdAt,
      undoTarget: undoTarget ?? this.undoTarget,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (previousDecision.present) {
      map['previous_decision'] = Variable<String>(previousDecision.value);
    }
    if (newDecision.present) {
      map['new_decision'] = Variable<String>(newDecision.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $DecisionEventsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (undoTarget.present) {
      map['undo_target'] = Variable<String>(undoTarget.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecisionEventsCompanion(')
          ..write('eventId: $eventId, ')
          ..write('sessionId: $sessionId, ')
          ..write('mediaId: $mediaId, ')
          ..write('previousDecision: $previousDecision, ')
          ..write('newDecision: $newDecision, ')
          ..write('sequence: $sequence, ')
          ..write('createdAt: $createdAt, ')
          ..write('undoTarget: $undoTarget, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrashOperationsTable extends TrashOperations
    with TableInfo<$TrashOperationsTable, TrashOperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrashOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cleaning_session (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> requestedAt =
      GeneratedColumn<int>(
        'requested_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TrashOperationsTable.$converterrequestedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> finishedAt =
      GeneratedColumn<int>(
        'finished_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TrashOperationsTable.$converterfinishedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    state,
    requestedAt,
    finishedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trash_operation';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrashOperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrashOperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrashOperationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      requestedAt: $TrashOperationsTable.$converterrequestedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}requested_at'],
        )!,
      ),
      finishedAt: $TrashOperationsTable.$converterfinishedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}finished_at'],
        ),
      ),
    );
  }

  @override
  $TrashOperationsTable createAlias(String alias) {
    return $TrashOperationsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterrequestedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterfinishedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterfinishedAtn =
      NullAwareTypeConverter.wrap($converterfinishedAt);
}

class TrashOperationRow extends DataClass
    implements Insertable<TrashOperationRow> {
  final String id;
  final String sessionId;

  /// Operation-state vocabulary is defined by the later trash orchestration.
  final String state;
  final DateTime requestedAt;
  final DateTime? finishedAt;
  const TrashOperationRow({
    required this.id,
    required this.sessionId,
    required this.state,
    required this.requestedAt,
    this.finishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['state'] = Variable<String>(state);
    {
      map['requested_at'] = Variable<int>(
        $TrashOperationsTable.$converterrequestedAt.toSql(requestedAt),
      );
    }
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(
        $TrashOperationsTable.$converterfinishedAtn.toSql(finishedAt),
      );
    }
    return map;
  }

  TrashOperationsCompanion toCompanion(bool nullToAbsent) {
    return TrashOperationsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      state: Value(state),
      requestedAt: Value(requestedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
    );
  }

  factory TrashOperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrashOperationRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      state: serializer.fromJson<String>(json['state']),
      requestedAt: serializer.fromJson<DateTime>(json['requestedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'state': serializer.toJson<String>(state),
      'requestedAt': serializer.toJson<DateTime>(requestedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
    };
  }

  TrashOperationRow copyWith({
    String? id,
    String? sessionId,
    String? state,
    DateTime? requestedAt,
    Value<DateTime?> finishedAt = const Value.absent(),
  }) => TrashOperationRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    state: state ?? this.state,
    requestedAt: requestedAt ?? this.requestedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
  );
  TrashOperationRow copyWithCompanion(TrashOperationsCompanion data) {
    return TrashOperationRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      state: data.state.present ? data.state.value : this.state,
      requestedAt: data.requestedAt.present
          ? data.requestedAt.value
          : this.requestedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrashOperationRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('state: $state, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, sessionId, state, requestedAt, finishedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrashOperationRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.state == this.state &&
          other.requestedAt == this.requestedAt &&
          other.finishedAt == this.finishedAt);
}

class TrashOperationsCompanion extends UpdateCompanion<TrashOperationRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> state;
  final Value<DateTime> requestedAt;
  final Value<DateTime?> finishedAt;
  final Value<int> rowid;
  const TrashOperationsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.state = const Value.absent(),
    this.requestedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrashOperationsCompanion.insert({
    required String id,
    required String sessionId,
    required String state,
    required DateTime requestedAt,
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       state = Value(state),
       requestedAt = Value(requestedAt);
  static Insertable<TrashOperationRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? state,
    Expression<int>? requestedAt,
    Expression<int>? finishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (state != null) 'state': state,
      if (requestedAt != null) 'requested_at': requestedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrashOperationsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? state,
    Value<DateTime>? requestedAt,
    Value<DateTime?>? finishedAt,
    Value<int>? rowid,
  }) {
    return TrashOperationsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      state: state ?? this.state,
      requestedAt: requestedAt ?? this.requestedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (requestedAt.present) {
      map['requested_at'] = Variable<int>(
        $TrashOperationsTable.$converterrequestedAt.toSql(requestedAt.value),
      );
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(
        $TrashOperationsTable.$converterfinishedAtn.toSql(finishedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrashOperationsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('state: $state, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrashItemsTable extends TrashItems
    with TableInfo<$TrashItemsTable, TrashItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrashItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES trash_operation (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_ref (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  @override
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> verifiedAt =
      GeneratedColumn<int>(
        'verified_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TrashItemsTable.$converterverifiedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    mediaId,
    status,
    errorCode,
    verifiedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trash_item';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrashItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId, mediaId};
  @override
  TrashItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrashItemRow(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
      verifiedAt: $TrashItemsTable.$converterverifiedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}verified_at'],
        ),
      ),
    );
  }

  @override
  $TrashItemsTable createAlias(String alias) {
    return $TrashItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterverifiedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterverifiedAtn =
      NullAwareTypeConverter.wrap($converterverifiedAt);
}

class TrashItemRow extends DataClass implements Insertable<TrashItemRow> {
  final String operationId;
  final String mediaId;
  final String status;
  final String? errorCode;
  final DateTime? verifiedAt;
  const TrashItemRow({
    required this.operationId,
    required this.mediaId,
    required this.status,
    this.errorCode,
    this.verifiedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['media_id'] = Variable<String>(mediaId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    if (!nullToAbsent || verifiedAt != null) {
      map['verified_at'] = Variable<int>(
        $TrashItemsTable.$converterverifiedAtn.toSql(verifiedAt),
      );
    }
    return map;
  }

  TrashItemsCompanion toCompanion(bool nullToAbsent) {
    return TrashItemsCompanion(
      operationId: Value(operationId),
      mediaId: Value(mediaId),
      status: Value(status),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
      verifiedAt: verifiedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(verifiedAt),
    );
  }

  factory TrashItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrashItemRow(
      operationId: serializer.fromJson<String>(json['operationId']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      status: serializer.fromJson<String>(json['status']),
      errorCode: serializer.fromJson<String?>(json['errorCode']),
      verifiedAt: serializer.fromJson<DateTime?>(json['verifiedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'mediaId': serializer.toJson<String>(mediaId),
      'status': serializer.toJson<String>(status),
      'errorCode': serializer.toJson<String?>(errorCode),
      'verifiedAt': serializer.toJson<DateTime?>(verifiedAt),
    };
  }

  TrashItemRow copyWith({
    String? operationId,
    String? mediaId,
    String? status,
    Value<String?> errorCode = const Value.absent(),
    Value<DateTime?> verifiedAt = const Value.absent(),
  }) => TrashItemRow(
    operationId: operationId ?? this.operationId,
    mediaId: mediaId ?? this.mediaId,
    status: status ?? this.status,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
    verifiedAt: verifiedAt.present ? verifiedAt.value : this.verifiedAt,
  );
  TrashItemRow copyWithCompanion(TrashItemsCompanion data) {
    return TrashItemRow(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      status: data.status.present ? data.status.value : this.status,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
      verifiedAt: data.verifiedAt.present
          ? data.verifiedAt.value
          : this.verifiedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrashItemRow(')
          ..write('operationId: $operationId, ')
          ..write('mediaId: $mediaId, ')
          ..write('status: $status, ')
          ..write('errorCode: $errorCode, ')
          ..write('verifiedAt: $verifiedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(operationId, mediaId, status, errorCode, verifiedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrashItemRow &&
          other.operationId == this.operationId &&
          other.mediaId == this.mediaId &&
          other.status == this.status &&
          other.errorCode == this.errorCode &&
          other.verifiedAt == this.verifiedAt);
}

class TrashItemsCompanion extends UpdateCompanion<TrashItemRow> {
  final Value<String> operationId;
  final Value<String> mediaId;
  final Value<String> status;
  final Value<String?> errorCode;
  final Value<DateTime?> verifiedAt;
  final Value<int> rowid;
  const TrashItemsCompanion({
    this.operationId = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.status = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrashItemsCompanion.insert({
    required String operationId,
    required String mediaId,
    required String status,
    this.errorCode = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       mediaId = Value(mediaId),
       status = Value(status);
  static Insertable<TrashItemRow> custom({
    Expression<String>? operationId,
    Expression<String>? mediaId,
    Expression<String>? status,
    Expression<String>? errorCode,
    Expression<int>? verifiedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (mediaId != null) 'media_id': mediaId,
      if (status != null) 'status': status,
      if (errorCode != null) 'error_code': errorCode,
      if (verifiedAt != null) 'verified_at': verifiedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrashItemsCompanion copyWith({
    Value<String>? operationId,
    Value<String>? mediaId,
    Value<String>? status,
    Value<String?>? errorCode,
    Value<DateTime?>? verifiedAt,
    Value<int>? rowid,
  }) {
    return TrashItemsCompanion(
      operationId: operationId ?? this.operationId,
      mediaId: mediaId ?? this.mediaId,
      status: status ?? this.status,
      errorCode: errorCode ?? this.errorCode,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (verifiedAt.present) {
      map['verified_at'] = Variable<int>(
        $TrashItemsTable.$converterverifiedAtn.toSql(verifiedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrashItemsCompanion(')
          ..write('operationId: $operationId, ')
          ..write('mediaId: $mediaId, ')
          ..write('status: $status, ')
          ..write('errorCode: $errorCode, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $MediaRefsTable mediaRefs = $MediaRefsTable(this);
  late final $CleaningSessionsTable cleaningSessions = $CleaningSessionsTable(
    this,
  );
  late final $SessionItemsTable sessionItems = $SessionItemsTable(this);
  late final $DecisionEventsTable decisionEvents = $DecisionEventsTable(this);
  late final $TrashOperationsTable trashOperations = $TrashOperationsTable(
    this,
  );
  late final $TrashItemsTable trashItems = $TrashItemsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final Index mediaRefCapturedAt = Index(
    'media_ref_captured_at',
    'CREATE INDEX media_ref_captured_at ON media_ref (captured_at)',
  );
  late final Index cleaningSessionStatus = Index(
    'cleaning_session_status',
    'CREATE INDEX cleaning_session_status ON cleaning_session (status)',
  );
  late final Index trashOperationState = Index(
    'trash_operation_state',
    'CREATE INDEX trash_operation_state ON trash_operation (state)',
  );
  late final Index trashOperationSessionState = Index(
    'trash_operation_session_state',
    'CREATE INDEX trash_operation_session_state ON trash_operation (session_id, state)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    mediaRefs,
    cleaningSessions,
    sessionItems,
    decisionEvents,
    trashOperations,
    trashItems,
    settings,
    mediaRefCapturedAt,
    cleaningSessionStatus,
    trashOperationState,
    trashOperationSessionState,
  ];
}
