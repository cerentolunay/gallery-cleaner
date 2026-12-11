// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'snapshot_staging_database.dart';

// ignore_for_file: type=lint
class $SnapshotStagingItemsTable extends SnapshotStagingItems
    with TableInfo<$SnapshotStagingItemsTable, SnapshotStagingItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SnapshotStagingItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  @override
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _volumeMeta = const VerificationMeta('volume');
  @override
  late final GeneratedColumn<String> volume = GeneratedColumn<String>(
    'volume',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<int> capturedAt = GeneratedColumn<int>(
    'captured_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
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
  static const VerificationMeta _cursorConsumedMeta = const VerificationMeta(
    'cursorConsumed',
  );
  @override
  late final GeneratedColumn<bool> cursorConsumed = GeneratedColumn<bool>(
    'cursor_consumed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("cursor_consumed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    ordinal,
    platform,
    nativeId,
    volume,
    capturedAt,
    width,
    height,
    bytes,
    favorite,
    cursorConsumed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'snapshot_staging_item';
  @override
  VerificationContext validateIntegrity(
    Insertable<SnapshotStagingItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
      );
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
    if (data.containsKey('volume')) {
      context.handle(
        _volumeMeta,
        volume.isAcceptableOrUnknown(data['volume']!, _volumeMeta),
      );
    } else if (isInserting) {
      context.missing(_volumeMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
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
    if (data.containsKey('cursor_consumed')) {
      context.handle(
        _cursorConsumedMeta,
        cursorConsumed.isAcceptableOrUnknown(
          data['cursor_consumed']!,
          _cursorConsumedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ordinal};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {platform, nativeId, volume},
  ];
  @override
  SnapshotStagingItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SnapshotStagingItem(
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      nativeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}native_id'],
      )!,
      volume: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}volume'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at'],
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
      cursorConsumed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}cursor_consumed'],
      )!,
    );
  }

  @override
  $SnapshotStagingItemsTable createAlias(String alias) {
    return $SnapshotStagingItemsTable(attachedDatabase, alias);
  }
}

class SnapshotStagingItem extends DataClass
    implements Insertable<SnapshotStagingItem> {
  final int ordinal;
  final String platform;
  final String nativeId;
  final String volume;
  final int? capturedAt;
  final int? width;
  final int? height;
  final int? bytes;
  final bool? favorite;
  final bool cursorConsumed;
  const SnapshotStagingItem({
    required this.ordinal,
    required this.platform,
    required this.nativeId,
    required this.volume,
    this.capturedAt,
    this.width,
    this.height,
    this.bytes,
    this.favorite,
    required this.cursorConsumed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ordinal'] = Variable<int>(ordinal);
    map['platform'] = Variable<String>(platform);
    map['native_id'] = Variable<String>(nativeId);
    map['volume'] = Variable<String>(volume);
    if (!nullToAbsent || capturedAt != null) {
      map['captured_at'] = Variable<int>(capturedAt);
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
    map['cursor_consumed'] = Variable<bool>(cursorConsumed);
    return map;
  }

  SnapshotStagingItemsCompanion toCompanion(bool nullToAbsent) {
    return SnapshotStagingItemsCompanion(
      ordinal: Value(ordinal),
      platform: Value(platform),
      nativeId: Value(nativeId),
      volume: Value(volume),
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
      cursorConsumed: Value(cursorConsumed),
    );
  }

  factory SnapshotStagingItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SnapshotStagingItem(
      ordinal: serializer.fromJson<int>(json['ordinal']),
      platform: serializer.fromJson<String>(json['platform']),
      nativeId: serializer.fromJson<String>(json['nativeId']),
      volume: serializer.fromJson<String>(json['volume']),
      capturedAt: serializer.fromJson<int?>(json['capturedAt']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      bytes: serializer.fromJson<int?>(json['bytes']),
      favorite: serializer.fromJson<bool?>(json['favorite']),
      cursorConsumed: serializer.fromJson<bool>(json['cursorConsumed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ordinal': serializer.toJson<int>(ordinal),
      'platform': serializer.toJson<String>(platform),
      'nativeId': serializer.toJson<String>(nativeId),
      'volume': serializer.toJson<String>(volume),
      'capturedAt': serializer.toJson<int?>(capturedAt),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'bytes': serializer.toJson<int?>(bytes),
      'favorite': serializer.toJson<bool?>(favorite),
      'cursorConsumed': serializer.toJson<bool>(cursorConsumed),
    };
  }

  SnapshotStagingItem copyWith({
    int? ordinal,
    String? platform,
    String? nativeId,
    String? volume,
    Value<int?> capturedAt = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> bytes = const Value.absent(),
    Value<bool?> favorite = const Value.absent(),
    bool? cursorConsumed,
  }) => SnapshotStagingItem(
    ordinal: ordinal ?? this.ordinal,
    platform: platform ?? this.platform,
    nativeId: nativeId ?? this.nativeId,
    volume: volume ?? this.volume,
    capturedAt: capturedAt.present ? capturedAt.value : this.capturedAt,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    bytes: bytes.present ? bytes.value : this.bytes,
    favorite: favorite.present ? favorite.value : this.favorite,
    cursorConsumed: cursorConsumed ?? this.cursorConsumed,
  );
  SnapshotStagingItem copyWithCompanion(SnapshotStagingItemsCompanion data) {
    return SnapshotStagingItem(
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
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
      cursorConsumed: data.cursorConsumed.present
          ? data.cursorConsumed.value
          : this.cursorConsumed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SnapshotStagingItem(')
          ..write('ordinal: $ordinal, ')
          ..write('platform: $platform, ')
          ..write('nativeId: $nativeId, ')
          ..write('volume: $volume, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('bytes: $bytes, ')
          ..write('favorite: $favorite, ')
          ..write('cursorConsumed: $cursorConsumed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ordinal,
    platform,
    nativeId,
    volume,
    capturedAt,
    width,
    height,
    bytes,
    favorite,
    cursorConsumed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SnapshotStagingItem &&
          other.ordinal == this.ordinal &&
          other.platform == this.platform &&
          other.nativeId == this.nativeId &&
          other.volume == this.volume &&
          other.capturedAt == this.capturedAt &&
          other.width == this.width &&
          other.height == this.height &&
          other.bytes == this.bytes &&
          other.favorite == this.favorite &&
          other.cursorConsumed == this.cursorConsumed);
}

class SnapshotStagingItemsCompanion
    extends UpdateCompanion<SnapshotStagingItem> {
  final Value<int> ordinal;
  final Value<String> platform;
  final Value<String> nativeId;
  final Value<String> volume;
  final Value<int?> capturedAt;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> bytes;
  final Value<bool?> favorite;
  final Value<bool> cursorConsumed;
  const SnapshotStagingItemsCompanion({
    this.ordinal = const Value.absent(),
    this.platform = const Value.absent(),
    this.nativeId = const Value.absent(),
    this.volume = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.bytes = const Value.absent(),
    this.favorite = const Value.absent(),
    this.cursorConsumed = const Value.absent(),
  });
  SnapshotStagingItemsCompanion.insert({
    this.ordinal = const Value.absent(),
    required String platform,
    required String nativeId,
    required String volume,
    this.capturedAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.bytes = const Value.absent(),
    this.favorite = const Value.absent(),
    this.cursorConsumed = const Value.absent(),
  }) : platform = Value(platform),
       nativeId = Value(nativeId),
       volume = Value(volume);
  static Insertable<SnapshotStagingItem> custom({
    Expression<int>? ordinal,
    Expression<String>? platform,
    Expression<String>? nativeId,
    Expression<String>? volume,
    Expression<int>? capturedAt,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? bytes,
    Expression<bool>? favorite,
    Expression<bool>? cursorConsumed,
  }) {
    return RawValuesInsertable({
      if (ordinal != null) 'ordinal': ordinal,
      if (platform != null) 'platform': platform,
      if (nativeId != null) 'native_id': nativeId,
      if (volume != null) 'volume': volume,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (bytes != null) 'bytes': bytes,
      if (favorite != null) 'favorite': favorite,
      if (cursorConsumed != null) 'cursor_consumed': cursorConsumed,
    });
  }

  SnapshotStagingItemsCompanion copyWith({
    Value<int>? ordinal,
    Value<String>? platform,
    Value<String>? nativeId,
    Value<String>? volume,
    Value<int?>? capturedAt,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? bytes,
    Value<bool?>? favorite,
    Value<bool>? cursorConsumed,
  }) {
    return SnapshotStagingItemsCompanion(
      ordinal: ordinal ?? this.ordinal,
      platform: platform ?? this.platform,
      nativeId: nativeId ?? this.nativeId,
      volume: volume ?? this.volume,
      capturedAt: capturedAt ?? this.capturedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      bytes: bytes ?? this.bytes,
      favorite: favorite ?? this.favorite,
      cursorConsumed: cursorConsumed ?? this.cursorConsumed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (nativeId.present) {
      map['native_id'] = Variable<String>(nativeId.value);
    }
    if (volume.present) {
      map['volume'] = Variable<String>(volume.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(capturedAt.value);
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
    if (cursorConsumed.present) {
      map['cursor_consumed'] = Variable<bool>(cursorConsumed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SnapshotStagingItemsCompanion(')
          ..write('ordinal: $ordinal, ')
          ..write('platform: $platform, ')
          ..write('nativeId: $nativeId, ')
          ..write('volume: $volume, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('bytes: $bytes, ')
          ..write('favorite: $favorite, ')
          ..write('cursorConsumed: $cursorConsumed')
          ..write(')'))
        .toString();
  }
}

abstract class _$SnapshotStagingDatabase extends GeneratedDatabase {
  _$SnapshotStagingDatabase(QueryExecutor e) : super(e);
  late final $SnapshotStagingItemsTable snapshotStagingItems =
      $SnapshotStagingItemsTable(this);
  late final Index snapshotStagingOrder = Index(
    'snapshot_staging_order',
    'CREATE INDEX snapshot_staging_order ON snapshot_staging_item (captured_at DESC, platform, volume, native_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    snapshotStagingItems,
    snapshotStagingOrder,
  ];
}
