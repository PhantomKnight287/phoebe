// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CreditLinesTable extends CreditLines
    with TableInfo<$CreditLinesTable, CreditLine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CreditLinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _institutionMeta = const VerificationMeta(
    'institution',
  );
  @override
  late final GeneratedColumn<String> institution = GeneratedColumn<String>(
    'institution',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _limitPaiseMeta = const VerificationMeta(
    'limitPaise',
  );
  @override
  late final GeneratedColumn<int> limitPaise = GeneratedColumn<int>(
    'limit_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _limitAtMeta = const VerificationMeta(
    'limitAt',
  );
  @override
  late final GeneratedColumn<int> limitAt = GeneratedColumn<int>(
    'limit_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statementDayMeta = const VerificationMeta(
    'statementDay',
  );
  @override
  late final GeneratedColumn<int> statementDay = GeneratedColumn<int>(
    'statement_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    institution,
    limitPaise,
    limitAt,
    statementDay,
    dueDay,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'credit_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<CreditLine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('institution')) {
      context.handle(
        _institutionMeta,
        institution.isAcceptableOrUnknown(
          data['institution']!,
          _institutionMeta,
        ),
      );
    }
    if (data.containsKey('limit_paise')) {
      context.handle(
        _limitPaiseMeta,
        limitPaise.isAcceptableOrUnknown(data['limit_paise']!, _limitPaiseMeta),
      );
    }
    if (data.containsKey('limit_at')) {
      context.handle(
        _limitAtMeta,
        limitAt.isAcceptableOrUnknown(data['limit_at']!, _limitAtMeta),
      );
    }
    if (data.containsKey('statement_day')) {
      context.handle(
        _statementDayMeta,
        statementDay.isAcceptableOrUnknown(
          data['statement_day']!,
          _statementDayMeta,
        ),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CreditLine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CreditLine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      institution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}institution'],
      )!,
      limitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_paise'],
      ),
      limitAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_at'],
      ),
      statementDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}statement_day'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CreditLinesTable createAlias(String alias) {
    return $CreditLinesTable(attachedDatabase, alias);
  }
}

class CreditLine extends DataClass implements Insertable<CreditLine> {
  final int id;
  final String name;
  final String institution;
  final int? limitPaise;

  /// When the limit was set or proven, see `Accounts.limitAt` (v11).
  final int? limitAt;
  final int? statementDay;
  final int? dueDay;
  final int createdAt;
  const CreditLine({
    required this.id,
    required this.name,
    required this.institution,
    this.limitPaise,
    this.limitAt,
    this.statementDay,
    this.dueDay,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['institution'] = Variable<String>(institution);
    if (!nullToAbsent || limitPaise != null) {
      map['limit_paise'] = Variable<int>(limitPaise);
    }
    if (!nullToAbsent || limitAt != null) {
      map['limit_at'] = Variable<int>(limitAt);
    }
    if (!nullToAbsent || statementDay != null) {
      map['statement_day'] = Variable<int>(statementDay);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  CreditLinesCompanion toCompanion(bool nullToAbsent) {
    return CreditLinesCompanion(
      id: Value(id),
      name: Value(name),
      institution: Value(institution),
      limitPaise: limitPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(limitPaise),
      limitAt: limitAt == null && nullToAbsent
          ? const Value.absent()
          : Value(limitAt),
      statementDay: statementDay == null && nullToAbsent
          ? const Value.absent()
          : Value(statementDay),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      createdAt: Value(createdAt),
    );
  }

  factory CreditLine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CreditLine(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      institution: serializer.fromJson<String>(json['institution']),
      limitPaise: serializer.fromJson<int?>(json['limitPaise']),
      limitAt: serializer.fromJson<int?>(json['limitAt']),
      statementDay: serializer.fromJson<int?>(json['statementDay']),
      dueDay: serializer.fromJson<int?>(json['dueDay']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'institution': serializer.toJson<String>(institution),
      'limitPaise': serializer.toJson<int?>(limitPaise),
      'limitAt': serializer.toJson<int?>(limitAt),
      'statementDay': serializer.toJson<int?>(statementDay),
      'dueDay': serializer.toJson<int?>(dueDay),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  CreditLine copyWith({
    int? id,
    String? name,
    String? institution,
    Value<int?> limitPaise = const Value.absent(),
    Value<int?> limitAt = const Value.absent(),
    Value<int?> statementDay = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    int? createdAt,
  }) => CreditLine(
    id: id ?? this.id,
    name: name ?? this.name,
    institution: institution ?? this.institution,
    limitPaise: limitPaise.present ? limitPaise.value : this.limitPaise,
    limitAt: limitAt.present ? limitAt.value : this.limitAt,
    statementDay: statementDay.present ? statementDay.value : this.statementDay,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    createdAt: createdAt ?? this.createdAt,
  );
  CreditLine copyWithCompanion(CreditLinesCompanion data) {
    return CreditLine(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      institution: data.institution.present
          ? data.institution.value
          : this.institution,
      limitPaise: data.limitPaise.present
          ? data.limitPaise.value
          : this.limitPaise,
      limitAt: data.limitAt.present ? data.limitAt.value : this.limitAt,
      statementDay: data.statementDay.present
          ? data.statementDay.value
          : this.statementDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CreditLine(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('institution: $institution, ')
          ..write('limitPaise: $limitPaise, ')
          ..write('limitAt: $limitAt, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    institution,
    limitPaise,
    limitAt,
    statementDay,
    dueDay,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CreditLine &&
          other.id == this.id &&
          other.name == this.name &&
          other.institution == this.institution &&
          other.limitPaise == this.limitPaise &&
          other.limitAt == this.limitAt &&
          other.statementDay == this.statementDay &&
          other.dueDay == this.dueDay &&
          other.createdAt == this.createdAt);
}

class CreditLinesCompanion extends UpdateCompanion<CreditLine> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> institution;
  final Value<int?> limitPaise;
  final Value<int?> limitAt;
  final Value<int?> statementDay;
  final Value<int?> dueDay;
  final Value<int> createdAt;
  const CreditLinesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.institution = const Value.absent(),
    this.limitPaise = const Value.absent(),
    this.limitAt = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CreditLinesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.institution = const Value.absent(),
    this.limitPaise = const Value.absent(),
    this.limitAt = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    required int createdAt,
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<CreditLine> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? institution,
    Expression<int>? limitPaise,
    Expression<int>? limitAt,
    Expression<int>? statementDay,
    Expression<int>? dueDay,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (institution != null) 'institution': institution,
      if (limitPaise != null) 'limit_paise': limitPaise,
      if (limitAt != null) 'limit_at': limitAt,
      if (statementDay != null) 'statement_day': statementDay,
      if (dueDay != null) 'due_day': dueDay,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CreditLinesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? institution,
    Value<int?>? limitPaise,
    Value<int?>? limitAt,
    Value<int?>? statementDay,
    Value<int?>? dueDay,
    Value<int>? createdAt,
  }) {
    return CreditLinesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      institution: institution ?? this.institution,
      limitPaise: limitPaise ?? this.limitPaise,
      limitAt: limitAt ?? this.limitAt,
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (institution.present) {
      map['institution'] = Variable<String>(institution.value);
    }
    if (limitPaise.present) {
      map['limit_paise'] = Variable<int>(limitPaise.value);
    }
    if (limitAt.present) {
      map['limit_at'] = Variable<int>(limitAt.value);
    }
    if (statementDay.present) {
      map['statement_day'] = Variable<int>(statementDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CreditLinesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('institution: $institution, ')
          ..write('limitPaise: $limitPaise, ')
          ..write('limitAt: $limitAt, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AccountType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountType>($AccountsTable.$convertertype);
  static const VerificationMeta _institutionMeta = const VerificationMeta(
    'institution',
  );
  @override
  late final GeneratedColumn<String> institution = GeneratedColumn<String>(
    'institution',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openingBalancePaiseMeta =
      const VerificationMeta('openingBalancePaise');
  @override
  late final GeneratedColumn<int> openingBalancePaise = GeneratedColumn<int>(
    'opening_balance_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _reservePaiseMeta = const VerificationMeta(
    'reservePaise',
  );
  @override
  late final GeneratedColumn<int> reservePaise = GeneratedColumn<int>(
    'reserve_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _creditLimitPaiseMeta = const VerificationMeta(
    'creditLimitPaise',
  );
  @override
  late final GeneratedColumn<int> creditLimitPaise = GeneratedColumn<int>(
    'credit_limit_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _limitAtMeta = const VerificationMeta(
    'limitAt',
  );
  @override
  late final GeneratedColumn<int> limitAt = GeneratedColumn<int>(
    'limit_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statementDayMeta = const VerificationMeta(
    'statementDay',
  );
  @override
  late final GeneratedColumn<int> statementDay = GeneratedColumn<int>(
    'statement_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creditLineIdMeta = const VerificationMeta(
    'creditLineId',
  );
  @override
  late final GeneratedColumn<int> creditLineId = GeneratedColumn<int>(
    'credit_line_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES credit_lines (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CardNetwork?, String> network =
      GeneratedColumn<String>(
        'network',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<CardNetwork?>($AccountsTable.$converternetworkn);
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    institution,
    last4,
    openingBalancePaise,
    reservePaise,
    creditLimitPaise,
    limitAt,
    statementDay,
    dueDay,
    creditLineId,
    network,
    isArchived,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Account> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('institution')) {
      context.handle(
        _institutionMeta,
        institution.isAcceptableOrUnknown(
          data['institution']!,
          _institutionMeta,
        ),
      );
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    }
    if (data.containsKey('opening_balance_paise')) {
      context.handle(
        _openingBalancePaiseMeta,
        openingBalancePaise.isAcceptableOrUnknown(
          data['opening_balance_paise']!,
          _openingBalancePaiseMeta,
        ),
      );
    }
    if (data.containsKey('reserve_paise')) {
      context.handle(
        _reservePaiseMeta,
        reservePaise.isAcceptableOrUnknown(
          data['reserve_paise']!,
          _reservePaiseMeta,
        ),
      );
    }
    if (data.containsKey('credit_limit_paise')) {
      context.handle(
        _creditLimitPaiseMeta,
        creditLimitPaise.isAcceptableOrUnknown(
          data['credit_limit_paise']!,
          _creditLimitPaiseMeta,
        ),
      );
    }
    if (data.containsKey('limit_at')) {
      context.handle(
        _limitAtMeta,
        limitAt.isAcceptableOrUnknown(data['limit_at']!, _limitAtMeta),
      );
    }
    if (data.containsKey('statement_day')) {
      context.handle(
        _statementDayMeta,
        statementDay.isAcceptableOrUnknown(
          data['statement_day']!,
          _statementDayMeta,
        ),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('credit_line_id')) {
      context.handle(
        _creditLineIdMeta,
        creditLineId.isAcceptableOrUnknown(
          data['credit_line_id']!,
          _creditLineIdMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: $AccountsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      institution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}institution'],
      )!,
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      ),
      openingBalancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance_paise'],
      )!,
      reservePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reserve_paise'],
      )!,
      creditLimitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_limit_paise'],
      ),
      limitAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_at'],
      ),
      statementDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}statement_day'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      ),
      creditLineId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_line_id'],
      ),
      network: $AccountsTable.$converternetworkn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}network'],
        ),
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AccountType, String, String> $convertertype =
      const EnumNameConverter<AccountType>(AccountType.values);
  static JsonTypeConverter2<CardNetwork, String, String> $converternetwork =
      const EnumNameConverter<CardNetwork>(CardNetwork.values);
  static JsonTypeConverter2<CardNetwork?, String?, String?> $converternetworkn =
      JsonTypeConverter2.asNullable($converternetwork);
}

class Account extends DataClass implements Insertable<Account> {
  final int id;
  final String name;
  final AccountType type;
  final String institution;
  final String? last4;
  final int openingBalancePaise;

  /// Kept in the account and never counted as usable, such as a bank's
  /// minimum balance. Never for cards (v14).
  final int reservePaise;
  final int? creditLimitPaise;

  /// When the user typed the limit or the bank's messages proved it; only
  /// newer proof replaces it. Null before v11.
  final int? limitAt;
  final int? statementDay;
  final int? dueDay;

  /// Cards only (v3).
  final int? creditLineId;

  /// Cards only, null when unknown (v9).
  final CardNetwork? network;
  final bool isArchived;
  final int sortOrder;
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.institution,
    this.last4,
    required this.openingBalancePaise,
    required this.reservePaise,
    this.creditLimitPaise,
    this.limitAt,
    this.statementDay,
    this.dueDay,
    this.creditLineId,
    this.network,
    required this.isArchived,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    {
      map['type'] = Variable<String>($AccountsTable.$convertertype.toSql(type));
    }
    map['institution'] = Variable<String>(institution);
    if (!nullToAbsent || last4 != null) {
      map['last4'] = Variable<String>(last4);
    }
    map['opening_balance_paise'] = Variable<int>(openingBalancePaise);
    map['reserve_paise'] = Variable<int>(reservePaise);
    if (!nullToAbsent || creditLimitPaise != null) {
      map['credit_limit_paise'] = Variable<int>(creditLimitPaise);
    }
    if (!nullToAbsent || limitAt != null) {
      map['limit_at'] = Variable<int>(limitAt);
    }
    if (!nullToAbsent || statementDay != null) {
      map['statement_day'] = Variable<int>(statementDay);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    if (!nullToAbsent || creditLineId != null) {
      map['credit_line_id'] = Variable<int>(creditLineId);
    }
    if (!nullToAbsent || network != null) {
      map['network'] = Variable<String>(
        $AccountsTable.$converternetworkn.toSql(network),
      );
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      institution: Value(institution),
      last4: last4 == null && nullToAbsent
          ? const Value.absent()
          : Value(last4),
      openingBalancePaise: Value(openingBalancePaise),
      reservePaise: Value(reservePaise),
      creditLimitPaise: creditLimitPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(creditLimitPaise),
      limitAt: limitAt == null && nullToAbsent
          ? const Value.absent()
          : Value(limitAt),
      statementDay: statementDay == null && nullToAbsent
          ? const Value.absent()
          : Value(statementDay),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      creditLineId: creditLineId == null && nullToAbsent
          ? const Value.absent()
          : Value(creditLineId),
      network: network == null && nullToAbsent
          ? const Value.absent()
          : Value(network),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
    );
  }

  factory Account.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: $AccountsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      institution: serializer.fromJson<String>(json['institution']),
      last4: serializer.fromJson<String?>(json['last4']),
      openingBalancePaise: serializer.fromJson<int>(
        json['openingBalancePaise'],
      ),
      reservePaise: serializer.fromJson<int>(json['reservePaise']),
      creditLimitPaise: serializer.fromJson<int?>(json['creditLimitPaise']),
      limitAt: serializer.fromJson<int?>(json['limitAt']),
      statementDay: serializer.fromJson<int?>(json['statementDay']),
      dueDay: serializer.fromJson<int?>(json['dueDay']),
      creditLineId: serializer.fromJson<int?>(json['creditLineId']),
      network: $AccountsTable.$converternetworkn.fromJson(
        serializer.fromJson<String?>(json['network']),
      ),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(
        $AccountsTable.$convertertype.toJson(type),
      ),
      'institution': serializer.toJson<String>(institution),
      'last4': serializer.toJson<String?>(last4),
      'openingBalancePaise': serializer.toJson<int>(openingBalancePaise),
      'reservePaise': serializer.toJson<int>(reservePaise),
      'creditLimitPaise': serializer.toJson<int?>(creditLimitPaise),
      'limitAt': serializer.toJson<int?>(limitAt),
      'statementDay': serializer.toJson<int?>(statementDay),
      'dueDay': serializer.toJson<int?>(dueDay),
      'creditLineId': serializer.toJson<int?>(creditLineId),
      'network': serializer.toJson<String?>(
        $AccountsTable.$converternetworkn.toJson(network),
      ),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Account copyWith({
    int? id,
    String? name,
    AccountType? type,
    String? institution,
    Value<String?> last4 = const Value.absent(),
    int? openingBalancePaise,
    int? reservePaise,
    Value<int?> creditLimitPaise = const Value.absent(),
    Value<int?> limitAt = const Value.absent(),
    Value<int?> statementDay = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    Value<int?> creditLineId = const Value.absent(),
    Value<CardNetwork?> network = const Value.absent(),
    bool? isArchived,
    int? sortOrder,
  }) => Account(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    institution: institution ?? this.institution,
    last4: last4.present ? last4.value : this.last4,
    openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
    reservePaise: reservePaise ?? this.reservePaise,
    creditLimitPaise: creditLimitPaise.present
        ? creditLimitPaise.value
        : this.creditLimitPaise,
    limitAt: limitAt.present ? limitAt.value : this.limitAt,
    statementDay: statementDay.present ? statementDay.value : this.statementDay,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    creditLineId: creditLineId.present ? creditLineId.value : this.creditLineId,
    network: network.present ? network.value : this.network,
    isArchived: isArchived ?? this.isArchived,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      institution: data.institution.present
          ? data.institution.value
          : this.institution,
      last4: data.last4.present ? data.last4.value : this.last4,
      openingBalancePaise: data.openingBalancePaise.present
          ? data.openingBalancePaise.value
          : this.openingBalancePaise,
      reservePaise: data.reservePaise.present
          ? data.reservePaise.value
          : this.reservePaise,
      creditLimitPaise: data.creditLimitPaise.present
          ? data.creditLimitPaise.value
          : this.creditLimitPaise,
      limitAt: data.limitAt.present ? data.limitAt.value : this.limitAt,
      statementDay: data.statementDay.present
          ? data.statementDay.value
          : this.statementDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      creditLineId: data.creditLineId.present
          ? data.creditLineId.value
          : this.creditLineId,
      network: data.network.present ? data.network.value : this.network,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('institution: $institution, ')
          ..write('last4: $last4, ')
          ..write('openingBalancePaise: $openingBalancePaise, ')
          ..write('reservePaise: $reservePaise, ')
          ..write('creditLimitPaise: $creditLimitPaise, ')
          ..write('limitAt: $limitAt, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('creditLineId: $creditLineId, ')
          ..write('network: $network, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    institution,
    last4,
    openingBalancePaise,
    reservePaise,
    creditLimitPaise,
    limitAt,
    statementDay,
    dueDay,
    creditLineId,
    network,
    isArchived,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.institution == this.institution &&
          other.last4 == this.last4 &&
          other.openingBalancePaise == this.openingBalancePaise &&
          other.reservePaise == this.reservePaise &&
          other.creditLimitPaise == this.creditLimitPaise &&
          other.limitAt == this.limitAt &&
          other.statementDay == this.statementDay &&
          other.dueDay == this.dueDay &&
          other.creditLineId == this.creditLineId &&
          other.network == this.network &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<int> id;
  final Value<String> name;
  final Value<AccountType> type;
  final Value<String> institution;
  final Value<String?> last4;
  final Value<int> openingBalancePaise;
  final Value<int> reservePaise;
  final Value<int?> creditLimitPaise;
  final Value<int?> limitAt;
  final Value<int?> statementDay;
  final Value<int?> dueDay;
  final Value<int?> creditLineId;
  final Value<CardNetwork?> network;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.institution = const Value.absent(),
    this.last4 = const Value.absent(),
    this.openingBalancePaise = const Value.absent(),
    this.reservePaise = const Value.absent(),
    this.creditLimitPaise = const Value.absent(),
    this.limitAt = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.creditLineId = const Value.absent(),
    this.network = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  AccountsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required AccountType type,
    this.institution = const Value.absent(),
    this.last4 = const Value.absent(),
    this.openingBalancePaise = const Value.absent(),
    this.reservePaise = const Value.absent(),
    this.creditLimitPaise = const Value.absent(),
    this.limitAt = const Value.absent(),
    this.statementDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.creditLineId = const Value.absent(),
    this.network = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : name = Value(name),
       type = Value(type);
  static Insertable<Account> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? institution,
    Expression<String>? last4,
    Expression<int>? openingBalancePaise,
    Expression<int>? reservePaise,
    Expression<int>? creditLimitPaise,
    Expression<int>? limitAt,
    Expression<int>? statementDay,
    Expression<int>? dueDay,
    Expression<int>? creditLineId,
    Expression<String>? network,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (institution != null) 'institution': institution,
      if (last4 != null) 'last4': last4,
      if (openingBalancePaise != null)
        'opening_balance_paise': openingBalancePaise,
      if (reservePaise != null) 'reserve_paise': reservePaise,
      if (creditLimitPaise != null) 'credit_limit_paise': creditLimitPaise,
      if (limitAt != null) 'limit_at': limitAt,
      if (statementDay != null) 'statement_day': statementDay,
      if (dueDay != null) 'due_day': dueDay,
      if (creditLineId != null) 'credit_line_id': creditLineId,
      if (network != null) 'network': network,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  AccountsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<AccountType>? type,
    Value<String>? institution,
    Value<String?>? last4,
    Value<int>? openingBalancePaise,
    Value<int>? reservePaise,
    Value<int?>? creditLimitPaise,
    Value<int?>? limitAt,
    Value<int?>? statementDay,
    Value<int?>? dueDay,
    Value<int?>? creditLineId,
    Value<CardNetwork?>? network,
    Value<bool>? isArchived,
    Value<int>? sortOrder,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      institution: institution ?? this.institution,
      last4: last4 ?? this.last4,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      reservePaise: reservePaise ?? this.reservePaise,
      creditLimitPaise: creditLimitPaise ?? this.creditLimitPaise,
      limitAt: limitAt ?? this.limitAt,
      statementDay: statementDay ?? this.statementDay,
      dueDay: dueDay ?? this.dueDay,
      creditLineId: creditLineId ?? this.creditLineId,
      network: network ?? this.network,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $AccountsTable.$convertertype.toSql(type.value),
      );
    }
    if (institution.present) {
      map['institution'] = Variable<String>(institution.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (openingBalancePaise.present) {
      map['opening_balance_paise'] = Variable<int>(openingBalancePaise.value);
    }
    if (reservePaise.present) {
      map['reserve_paise'] = Variable<int>(reservePaise.value);
    }
    if (creditLimitPaise.present) {
      map['credit_limit_paise'] = Variable<int>(creditLimitPaise.value);
    }
    if (limitAt.present) {
      map['limit_at'] = Variable<int>(limitAt.value);
    }
    if (statementDay.present) {
      map['statement_day'] = Variable<int>(statementDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (creditLineId.present) {
      map['credit_line_id'] = Variable<int>(creditLineId.value);
    }
    if (network.present) {
      map['network'] = Variable<String>(
        $AccountsTable.$converternetworkn.toSql(network.value),
      );
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('institution: $institution, ')
          ..write('last4: $last4, ')
          ..write('openingBalancePaise: $openingBalancePaise, ')
          ..write('reservePaise: $reservePaise, ')
          ..write('creditLimitPaise: $creditLimitPaise, ')
          ..write('limitAt: $limitAt, ')
          ..write('statementDay: $statementDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('creditLineId: $creditLineId, ')
          ..write('network: $network, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $AccountCardsTable extends AccountCards
    with TableInfo<$AccountCardsTable, LinkedCard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountCardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _last4Meta = const VerificationMeta('last4');
  @override
  late final GeneratedColumn<String> last4 = GeneratedColumn<String>(
    'last4',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, last4];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<LinkedCard> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('last4')) {
      context.handle(
        _last4Meta,
        last4.isAcceptableOrUnknown(data['last4']!, _last4Meta),
      );
    } else if (isInserting) {
      context.missing(_last4Meta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, last4};
  @override
  LinkedCard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LinkedCard(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      )!,
      last4: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last4'],
      )!,
    );
  }

  @override
  $AccountCardsTable createAlias(String alias) {
    return $AccountCardsTable(attachedDatabase, alias);
  }
}

class LinkedCard extends DataClass implements Insertable<LinkedCard> {
  final int accountId;
  final String last4;
  const LinkedCard({required this.accountId, required this.last4});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<int>(accountId);
    map['last4'] = Variable<String>(last4);
    return map;
  }

  AccountCardsCompanion toCompanion(bool nullToAbsent) {
    return AccountCardsCompanion(
      accountId: Value(accountId),
      last4: Value(last4),
    );
  }

  factory LinkedCard.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LinkedCard(
      accountId: serializer.fromJson<int>(json['accountId']),
      last4: serializer.fromJson<String>(json['last4']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<int>(accountId),
      'last4': serializer.toJson<String>(last4),
    };
  }

  LinkedCard copyWith({int? accountId, String? last4}) => LinkedCard(
    accountId: accountId ?? this.accountId,
    last4: last4 ?? this.last4,
  );
  LinkedCard copyWithCompanion(AccountCardsCompanion data) {
    return LinkedCard(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      last4: data.last4.present ? data.last4.value : this.last4,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LinkedCard(')
          ..write('accountId: $accountId, ')
          ..write('last4: $last4')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, last4);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LinkedCard &&
          other.accountId == this.accountId &&
          other.last4 == this.last4);
}

class AccountCardsCompanion extends UpdateCompanion<LinkedCard> {
  final Value<int> accountId;
  final Value<String> last4;
  final Value<int> rowid;
  const AccountCardsCompanion({
    this.accountId = const Value.absent(),
    this.last4 = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountCardsCompanion.insert({
    required int accountId,
    required String last4,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       last4 = Value(last4);
  static Insertable<LinkedCard> custom({
    Expression<int>? accountId,
    Expression<String>? last4,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (last4 != null) 'last4': last4,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountCardsCompanion copyWith({
    Value<int>? accountId,
    Value<String>? last4,
    Value<int>? rowid,
  }) {
    return AccountCardsCompanion(
      accountId: accountId ?? this.accountId,
      last4: last4 ?? this.last4,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (last4.present) {
      map['last4'] = Variable<String>(last4.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountCardsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('last4: $last4, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RawEventsTable extends RawEvents
    with TableInfo<$RawEventsTable, RawEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RawSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RawSource>($RawEventsTable.$convertersource);
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RawStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(RawStatus.pending.name),
      ).withConverter<RawStatus>($RawEventsTable.$converterstatus);
  static const VerificationMeta _parserIdMeta = const VerificationMeta(
    'parserId',
  );
  @override
  late final GeneratedColumn<String> parserId = GeneratedColumn<String>(
    'parser_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _processedAtMeta = const VerificationMeta(
    'processedAt',
  );
  @override
  late final GeneratedColumn<int> processedAt = GeneratedColumn<int>(
    'processed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    source,
    origin,
    receivedAt,
    title,
    body,
    contentHash,
    status,
    parserId,
    error,
    processedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('parser_id')) {
      context.handle(
        _parserIdMeta,
        parserId.isAcceptableOrUnknown(data['parser_id']!, _parserIdMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('processed_at')) {
      context.handle(
        _processedAtMeta,
        processedAt.isAcceptableOrUnknown(
          data['processed_at']!,
          _processedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      source: $RawEventsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      status: $RawEventsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      parserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parser_id'],
      ),
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      processedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}processed_at'],
      ),
    );
  }

  @override
  $RawEventsTable createAlias(String alias) {
    return $RawEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RawSource, String, String> $convertersource =
      const EnumNameConverter<RawSource>(RawSource.values);
  static JsonTypeConverter2<RawStatus, String, String> $converterstatus =
      const EnumNameConverter<RawStatus>(RawStatus.values);
}

class RawEvent extends DataClass implements Insertable<RawEvent> {
  final int id;
  final RawSource source;
  final String origin;
  final int receivedAt;
  final String title;
  final String body;
  final String contentHash;
  final RawStatus status;
  final String? parserId;
  final String? error;
  final int? processedAt;
  const RawEvent({
    required this.id,
    required this.source,
    required this.origin,
    required this.receivedAt,
    required this.title,
    required this.body,
    required this.contentHash,
    required this.status,
    this.parserId,
    this.error,
    this.processedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['source'] = Variable<String>(
        $RawEventsTable.$convertersource.toSql(source),
      );
    }
    map['origin'] = Variable<String>(origin);
    map['received_at'] = Variable<int>(receivedAt);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['content_hash'] = Variable<String>(contentHash);
    {
      map['status'] = Variable<String>(
        $RawEventsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || parserId != null) {
      map['parser_id'] = Variable<String>(parserId);
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    if (!nullToAbsent || processedAt != null) {
      map['processed_at'] = Variable<int>(processedAt);
    }
    return map;
  }

  RawEventsCompanion toCompanion(bool nullToAbsent) {
    return RawEventsCompanion(
      id: Value(id),
      source: Value(source),
      origin: Value(origin),
      receivedAt: Value(receivedAt),
      title: Value(title),
      body: Value(body),
      contentHash: Value(contentHash),
      status: Value(status),
      parserId: parserId == null && nullToAbsent
          ? const Value.absent()
          : Value(parserId),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      processedAt: processedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(processedAt),
    );
  }

  factory RawEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawEvent(
      id: serializer.fromJson<int>(json['id']),
      source: $RawEventsTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      origin: serializer.fromJson<String>(json['origin']),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      status: $RawEventsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      parserId: serializer.fromJson<String?>(json['parserId']),
      error: serializer.fromJson<String?>(json['error']),
      processedAt: serializer.fromJson<int?>(json['processedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source': serializer.toJson<String>(
        $RawEventsTable.$convertersource.toJson(source),
      ),
      'origin': serializer.toJson<String>(origin),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'contentHash': serializer.toJson<String>(contentHash),
      'status': serializer.toJson<String>(
        $RawEventsTable.$converterstatus.toJson(status),
      ),
      'parserId': serializer.toJson<String?>(parserId),
      'error': serializer.toJson<String?>(error),
      'processedAt': serializer.toJson<int?>(processedAt),
    };
  }

  RawEvent copyWith({
    int? id,
    RawSource? source,
    String? origin,
    int? receivedAt,
    String? title,
    String? body,
    String? contentHash,
    RawStatus? status,
    Value<String?> parserId = const Value.absent(),
    Value<String?> error = const Value.absent(),
    Value<int?> processedAt = const Value.absent(),
  }) => RawEvent(
    id: id ?? this.id,
    source: source ?? this.source,
    origin: origin ?? this.origin,
    receivedAt: receivedAt ?? this.receivedAt,
    title: title ?? this.title,
    body: body ?? this.body,
    contentHash: contentHash ?? this.contentHash,
    status: status ?? this.status,
    parserId: parserId.present ? parserId.value : this.parserId,
    error: error.present ? error.value : this.error,
    processedAt: processedAt.present ? processedAt.value : this.processedAt,
  );
  RawEvent copyWithCompanion(RawEventsCompanion data) {
    return RawEvent(
      id: data.id.present ? data.id.value : this.id,
      source: data.source.present ? data.source.value : this.source,
      origin: data.origin.present ? data.origin.value : this.origin,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      status: data.status.present ? data.status.value : this.status,
      parserId: data.parserId.present ? data.parserId.value : this.parserId,
      error: data.error.present ? data.error.value : this.error,
      processedAt: data.processedAt.present
          ? data.processedAt.value
          : this.processedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawEvent(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('origin: $origin, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('contentHash: $contentHash, ')
          ..write('status: $status, ')
          ..write('parserId: $parserId, ')
          ..write('error: $error, ')
          ..write('processedAt: $processedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    source,
    origin,
    receivedAt,
    title,
    body,
    contentHash,
    status,
    parserId,
    error,
    processedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawEvent &&
          other.id == this.id &&
          other.source == this.source &&
          other.origin == this.origin &&
          other.receivedAt == this.receivedAt &&
          other.title == this.title &&
          other.body == this.body &&
          other.contentHash == this.contentHash &&
          other.status == this.status &&
          other.parserId == this.parserId &&
          other.error == this.error &&
          other.processedAt == this.processedAt);
}

class RawEventsCompanion extends UpdateCompanion<RawEvent> {
  final Value<int> id;
  final Value<RawSource> source;
  final Value<String> origin;
  final Value<int> receivedAt;
  final Value<String> title;
  final Value<String> body;
  final Value<String> contentHash;
  final Value<RawStatus> status;
  final Value<String?> parserId;
  final Value<String?> error;
  final Value<int?> processedAt;
  const RawEventsCompanion({
    this.id = const Value.absent(),
    this.source = const Value.absent(),
    this.origin = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.status = const Value.absent(),
    this.parserId = const Value.absent(),
    this.error = const Value.absent(),
    this.processedAt = const Value.absent(),
  });
  RawEventsCompanion.insert({
    this.id = const Value.absent(),
    required RawSource source,
    this.origin = const Value.absent(),
    required int receivedAt,
    this.title = const Value.absent(),
    required String body,
    required String contentHash,
    this.status = const Value.absent(),
    this.parserId = const Value.absent(),
    this.error = const Value.absent(),
    this.processedAt = const Value.absent(),
  }) : source = Value(source),
       receivedAt = Value(receivedAt),
       body = Value(body),
       contentHash = Value(contentHash);
  static Insertable<RawEvent> custom({
    Expression<int>? id,
    Expression<String>? source,
    Expression<String>? origin,
    Expression<int>? receivedAt,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? contentHash,
    Expression<String>? status,
    Expression<String>? parserId,
    Expression<String>? error,
    Expression<int>? processedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (source != null) 'source': source,
      if (origin != null) 'origin': origin,
      if (receivedAt != null) 'received_at': receivedAt,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (contentHash != null) 'content_hash': contentHash,
      if (status != null) 'status': status,
      if (parserId != null) 'parser_id': parserId,
      if (error != null) 'error': error,
      if (processedAt != null) 'processed_at': processedAt,
    });
  }

  RawEventsCompanion copyWith({
    Value<int>? id,
    Value<RawSource>? source,
    Value<String>? origin,
    Value<int>? receivedAt,
    Value<String>? title,
    Value<String>? body,
    Value<String>? contentHash,
    Value<RawStatus>? status,
    Value<String?>? parserId,
    Value<String?>? error,
    Value<int?>? processedAt,
  }) {
    return RawEventsCompanion(
      id: id ?? this.id,
      source: source ?? this.source,
      origin: origin ?? this.origin,
      receivedAt: receivedAt ?? this.receivedAt,
      title: title ?? this.title,
      body: body ?? this.body,
      contentHash: contentHash ?? this.contentHash,
      status: status ?? this.status,
      parserId: parserId ?? this.parserId,
      error: error ?? this.error,
      processedAt: processedAt ?? this.processedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $RawEventsTable.$convertersource.toSql(source.value),
      );
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $RawEventsTable.$converterstatus.toSql(status.value),
      );
    }
    if (parserId.present) {
      map['parser_id'] = Variable<String>(parserId.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (processedAt.present) {
      map['processed_at'] = Variable<int>(processedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawEventsCompanion(')
          ..write('id: $id, ')
          ..write('source: $source, ')
          ..write('origin: $origin, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('contentHash: $contentHash, ')
          ..write('status: $status, ')
          ..write('parserId: $parserId, ')
          ..write('error: $error, ')
          ..write('processedAt: $processedAt')
          ..write(')'))
        .toString();
  }
}

class $OwedMarksTable extends OwedMarks
    with TableInfo<$OwedMarksTable, OwedMarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwedMarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _rawEventIdMeta = const VerificationMeta(
    'rawEventId',
  );
  @override
  late final GeneratedColumn<int> rawEventId = GeneratedColumn<int>(
    'raw_event_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES raw_events (id)',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _owedPaiseMeta = const VerificationMeta(
    'owedPaise',
  );
  @override
  late final GeneratedColumn<int> owedPaise = GeneratedColumn<int>(
    'owed_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<int> dueAt = GeneratedColumn<int>(
    'due_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    rawEventId,
    at,
    owedPaise,
    dueAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'owed_marks';
  @override
  VerificationContext validateIntegrity(
    Insertable<OwedMarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('raw_event_id')) {
      context.handle(
        _rawEventIdMeta,
        rawEventId.isAcceptableOrUnknown(
          data['raw_event_id']!,
          _rawEventIdMeta,
        ),
      );
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('owed_paise')) {
      context.handle(
        _owedPaiseMeta,
        owedPaise.isAcceptableOrUnknown(data['owed_paise']!, _owedPaiseMeta),
      );
    } else if (isInserting) {
      context.missing(_owedPaiseMeta);
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OwedMarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OwedMarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      )!,
      rawEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}raw_event_id'],
      ),
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
      owedPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}owed_paise'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_at'],
      ),
    );
  }

  @override
  $OwedMarksTable createAlias(String alias) {
    return $OwedMarksTable(attachedDatabase, alias);
  }
}

class OwedMarkRow extends DataClass implements Insertable<OwedMarkRow> {
  final int id;
  final int accountId;
  final int? rawEventId;
  final int at;
  final int owedPaise;
  final int? dueAt;
  const OwedMarkRow({
    required this.id,
    required this.accountId,
    this.rawEventId,
    required this.at,
    required this.owedPaise,
    this.dueAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<int>(accountId);
    if (!nullToAbsent || rawEventId != null) {
      map['raw_event_id'] = Variable<int>(rawEventId);
    }
    map['at'] = Variable<int>(at);
    map['owed_paise'] = Variable<int>(owedPaise);
    if (!nullToAbsent || dueAt != null) {
      map['due_at'] = Variable<int>(dueAt);
    }
    return map;
  }

  OwedMarksCompanion toCompanion(bool nullToAbsent) {
    return OwedMarksCompanion(
      id: Value(id),
      accountId: Value(accountId),
      rawEventId: rawEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(rawEventId),
      at: Value(at),
      owedPaise: Value(owedPaise),
      dueAt: dueAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dueAt),
    );
  }

  factory OwedMarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OwedMarkRow(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int>(json['accountId']),
      rawEventId: serializer.fromJson<int?>(json['rawEventId']),
      at: serializer.fromJson<int>(json['at']),
      owedPaise: serializer.fromJson<int>(json['owedPaise']),
      dueAt: serializer.fromJson<int?>(json['dueAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int>(accountId),
      'rawEventId': serializer.toJson<int?>(rawEventId),
      'at': serializer.toJson<int>(at),
      'owedPaise': serializer.toJson<int>(owedPaise),
      'dueAt': serializer.toJson<int?>(dueAt),
    };
  }

  OwedMarkRow copyWith({
    int? id,
    int? accountId,
    Value<int?> rawEventId = const Value.absent(),
    int? at,
    int? owedPaise,
    Value<int?> dueAt = const Value.absent(),
  }) => OwedMarkRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    rawEventId: rawEventId.present ? rawEventId.value : this.rawEventId,
    at: at ?? this.at,
    owedPaise: owedPaise ?? this.owedPaise,
    dueAt: dueAt.present ? dueAt.value : this.dueAt,
  );
  OwedMarkRow copyWithCompanion(OwedMarksCompanion data) {
    return OwedMarkRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      rawEventId: data.rawEventId.present
          ? data.rawEventId.value
          : this.rawEventId,
      at: data.at.present ? data.at.value : this.at,
      owedPaise: data.owedPaise.present ? data.owedPaise.value : this.owedPaise,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwedMarkRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('rawEventId: $rawEventId, ')
          ..write('at: $at, ')
          ..write('owedPaise: $owedPaise, ')
          ..write('dueAt: $dueAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, accountId, rawEventId, at, owedPaise, dueAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OwedMarkRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.rawEventId == this.rawEventId &&
          other.at == this.at &&
          other.owedPaise == this.owedPaise &&
          other.dueAt == this.dueAt);
}

class OwedMarksCompanion extends UpdateCompanion<OwedMarkRow> {
  final Value<int> id;
  final Value<int> accountId;
  final Value<int?> rawEventId;
  final Value<int> at;
  final Value<int> owedPaise;
  final Value<int?> dueAt;
  const OwedMarksCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.rawEventId = const Value.absent(),
    this.at = const Value.absent(),
    this.owedPaise = const Value.absent(),
    this.dueAt = const Value.absent(),
  });
  OwedMarksCompanion.insert({
    this.id = const Value.absent(),
    required int accountId,
    this.rawEventId = const Value.absent(),
    required int at,
    required int owedPaise,
    this.dueAt = const Value.absent(),
  }) : accountId = Value(accountId),
       at = Value(at),
       owedPaise = Value(owedPaise);
  static Insertable<OwedMarkRow> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<int>? rawEventId,
    Expression<int>? at,
    Expression<int>? owedPaise,
    Expression<int>? dueAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (rawEventId != null) 'raw_event_id': rawEventId,
      if (at != null) 'at': at,
      if (owedPaise != null) 'owed_paise': owedPaise,
      if (dueAt != null) 'due_at': dueAt,
    });
  }

  OwedMarksCompanion copyWith({
    Value<int>? id,
    Value<int>? accountId,
    Value<int?>? rawEventId,
    Value<int>? at,
    Value<int>? owedPaise,
    Value<int?>? dueAt,
  }) {
    return OwedMarksCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      rawEventId: rawEventId ?? this.rawEventId,
      at: at ?? this.at,
      owedPaise: owedPaise ?? this.owedPaise,
      dueAt: dueAt ?? this.dueAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (rawEventId.present) {
      map['raw_event_id'] = Variable<int>(rawEventId.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (owedPaise.present) {
      map['owed_paise'] = Variable<int>(owedPaise.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<int>(dueAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwedMarksCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('rawEventId: $rawEventId, ')
          ..write('at: $at, ')
          ..write('owedPaise: $owedPaise, ')
          ..write('dueAt: $dueAt')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _countsAsSpendMeta = const VerificationMeta(
    'countsAsSpend',
  );
  @override
  late final GeneratedColumn<bool> countsAsSpend = GeneratedColumn<bool>(
    'counts_as_spend',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("counts_as_spend" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<String> image = GeneratedColumn<String>(
    'image',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _seedKeyMeta = const VerificationMeta(
    'seedKey',
  );
  @override
  late final GeneratedColumn<String> seedKey = GeneratedColumn<String>(
    'seed_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    colorToken,
    parentId,
    countsAsSpend,
    description,
    image,
    seedKey,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('counts_as_spend')) {
      context.handle(
        _countsAsSpendMeta,
        countsAsSpend.isAcceptableOrUnknown(
          data['counts_as_spend']!,
          _countsAsSpendMeta,
        ),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('seed_key')) {
      context.handle(
        _seedKeyMeta,
        seedKey.isAcceptableOrUnknown(data['seed_key']!, _seedKeyMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
      countsAsSpend: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}counts_as_spend'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image'],
      )!,
      seedKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}seed_key'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final int id;
  final String name;
  final String icon;
  final String colorToken;
  final int? parentId;
  final bool countsAsSpend;

  /// What belongs here, in the user's words; may be empty (v12).
  final String description;

  /// A picture in place of the icon, see `VendorImage`; empty for the icon
  /// (v13).
  final String image;

  /// The built-in category this started as (its seed name), so merchant
  /// rules still find it after a rename. Null for the user's own (v3).
  final String? seedKey;
  final int sortOrder;
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorToken,
    this.parentId,
    required this.countsAsSpend,
    required this.description,
    required this.image,
    this.seedKey,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color_token'] = Variable<String>(colorToken);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    map['counts_as_spend'] = Variable<bool>(countsAsSpend);
    map['description'] = Variable<String>(description);
    map['image'] = Variable<String>(image);
    if (!nullToAbsent || seedKey != null) {
      map['seed_key'] = Variable<String>(seedKey);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      colorToken: Value(colorToken),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      countsAsSpend: Value(countsAsSpend),
      description: Value(description),
      image: Value(image),
      seedKey: seedKey == null && nullToAbsent
          ? const Value.absent()
          : Value(seedKey),
      sortOrder: Value(sortOrder),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      parentId: serializer.fromJson<int?>(json['parentId']),
      countsAsSpend: serializer.fromJson<bool>(json['countsAsSpend']),
      description: serializer.fromJson<String>(json['description']),
      image: serializer.fromJson<String>(json['image']),
      seedKey: serializer.fromJson<String?>(json['seedKey']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'colorToken': serializer.toJson<String>(colorToken),
      'parentId': serializer.toJson<int?>(parentId),
      'countsAsSpend': serializer.toJson<bool>(countsAsSpend),
      'description': serializer.toJson<String>(description),
      'image': serializer.toJson<String>(image),
      'seedKey': serializer.toJson<String?>(seedKey),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Category copyWith({
    int? id,
    String? name,
    String? icon,
    String? colorToken,
    Value<int?> parentId = const Value.absent(),
    bool? countsAsSpend,
    String? description,
    String? image,
    Value<String?> seedKey = const Value.absent(),
    int? sortOrder,
  }) => Category(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    colorToken: colorToken ?? this.colorToken,
    parentId: parentId.present ? parentId.value : this.parentId,
    countsAsSpend: countsAsSpend ?? this.countsAsSpend,
    description: description ?? this.description,
    image: image ?? this.image,
    seedKey: seedKey.present ? seedKey.value : this.seedKey,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      countsAsSpend: data.countsAsSpend.present
          ? data.countsAsSpend.value
          : this.countsAsSpend,
      description: data.description.present
          ? data.description.value
          : this.description,
      image: data.image.present ? data.image.value : this.image,
      seedKey: data.seedKey.present ? data.seedKey.value : this.seedKey,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('parentId: $parentId, ')
          ..write('countsAsSpend: $countsAsSpend, ')
          ..write('description: $description, ')
          ..write('image: $image, ')
          ..write('seedKey: $seedKey, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    colorToken,
    parentId,
    countsAsSpend,
    description,
    image,
    seedKey,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorToken == this.colorToken &&
          other.parentId == this.parentId &&
          other.countsAsSpend == this.countsAsSpend &&
          other.description == this.description &&
          other.image == this.image &&
          other.seedKey == this.seedKey &&
          other.sortOrder == this.sortOrder);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> colorToken;
  final Value<int?> parentId;
  final Value<bool> countsAsSpend;
  final Value<String> description;
  final Value<String> image;
  final Value<String?> seedKey;
  final Value<int> sortOrder;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.parentId = const Value.absent(),
    this.countsAsSpend = const Value.absent(),
    this.description = const Value.absent(),
    this.image = const Value.absent(),
    this.seedKey = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String icon,
    required String colorToken,
    this.parentId = const Value.absent(),
    this.countsAsSpend = const Value.absent(),
    this.description = const Value.absent(),
    this.image = const Value.absent(),
    this.seedKey = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : name = Value(name),
       icon = Value(icon),
       colorToken = Value(colorToken);
  static Insertable<Category> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? colorToken,
    Expression<int>? parentId,
    Expression<bool>? countsAsSpend,
    Expression<String>? description,
    Expression<String>? image,
    Expression<String>? seedKey,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorToken != null) 'color_token': colorToken,
      if (parentId != null) 'parent_id': parentId,
      if (countsAsSpend != null) 'counts_as_spend': countsAsSpend,
      if (description != null) 'description': description,
      if (image != null) 'image': image,
      if (seedKey != null) 'seed_key': seedKey,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? colorToken,
    Value<int?>? parentId,
    Value<bool>? countsAsSpend,
    Value<String>? description,
    Value<String>? image,
    Value<String?>? seedKey,
    Value<int>? sortOrder,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorToken: colorToken ?? this.colorToken,
      parentId: parentId ?? this.parentId,
      countsAsSpend: countsAsSpend ?? this.countsAsSpend,
      description: description ?? this.description,
      image: image ?? this.image,
      seedKey: seedKey ?? this.seedKey,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (countsAsSpend.present) {
      map['counts_as_spend'] = Variable<bool>(countsAsSpend.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (image.present) {
      map['image'] = Variable<String>(image.value);
    }
    if (seedKey.present) {
      map['seed_key'] = Variable<String>(seedKey.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('parentId: $parentId, ')
          ..write('countsAsSpend: $countsAsSpend, ')
          ..write('description: $description, ')
          ..write('image: $image, ')
          ..write('seedKey: $seedKey, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $MerchantsTable extends Merchants
    with TableInfo<$MerchantsTable, Merchant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _normalizedKeyMeta = const VerificationMeta(
    'normalizedKey',
  );
  @override
  late final GeneratedColumn<String> normalizedKey = GeneratedColumn<String>(
    'normalized_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _logoMeta = const VerificationMeta('logo');
  @override
  late final GeneratedColumn<String> logo = GeneratedColumn<String>(
    'logo',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _defaultCategoryIdMeta = const VerificationMeta(
    'defaultCategoryId',
  );
  @override
  late final GeneratedColumn<int> defaultCategoryId = GeneratedColumn<int>(
    'default_category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    normalizedKey,
    displayName,
    logo,
    defaultCategoryId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchants';
  @override
  VerificationContext validateIntegrity(
    Insertable<Merchant> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('normalized_key')) {
      context.handle(
        _normalizedKeyMeta,
        normalizedKey.isAcceptableOrUnknown(
          data['normalized_key']!,
          _normalizedKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedKeyMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('logo')) {
      context.handle(
        _logoMeta,
        logo.isAcceptableOrUnknown(data['logo']!, _logoMeta),
      );
    }
    if (data.containsKey('default_category_id')) {
      context.handle(
        _defaultCategoryIdMeta,
        defaultCategoryId.isAcceptableOrUnknown(
          data['default_category_id']!,
          _defaultCategoryIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Merchant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Merchant(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      normalizedKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_key'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      logo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logo'],
      )!,
      defaultCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_category_id'],
      ),
    );
  }

  @override
  $MerchantsTable createAlias(String alias) {
    return $MerchantsTable(attachedDatabase, alias);
  }
}

class Merchant extends DataClass implements Insertable<Merchant> {
  final int id;
  final String normalizedKey;
  final String displayName;

  /// The image the user chose, see `VendorImage`; empty is automatic (v10).
  final String logo;
  final int? defaultCategoryId;
  const Merchant({
    required this.id,
    required this.normalizedKey,
    required this.displayName,
    required this.logo,
    this.defaultCategoryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['normalized_key'] = Variable<String>(normalizedKey);
    map['display_name'] = Variable<String>(displayName);
    map['logo'] = Variable<String>(logo);
    if (!nullToAbsent || defaultCategoryId != null) {
      map['default_category_id'] = Variable<int>(defaultCategoryId);
    }
    return map;
  }

  MerchantsCompanion toCompanion(bool nullToAbsent) {
    return MerchantsCompanion(
      id: Value(id),
      normalizedKey: Value(normalizedKey),
      displayName: Value(displayName),
      logo: Value(logo),
      defaultCategoryId: defaultCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultCategoryId),
    );
  }

  factory Merchant.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Merchant(
      id: serializer.fromJson<int>(json['id']),
      normalizedKey: serializer.fromJson<String>(json['normalizedKey']),
      displayName: serializer.fromJson<String>(json['displayName']),
      logo: serializer.fromJson<String>(json['logo']),
      defaultCategoryId: serializer.fromJson<int?>(json['defaultCategoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'normalizedKey': serializer.toJson<String>(normalizedKey),
      'displayName': serializer.toJson<String>(displayName),
      'logo': serializer.toJson<String>(logo),
      'defaultCategoryId': serializer.toJson<int?>(defaultCategoryId),
    };
  }

  Merchant copyWith({
    int? id,
    String? normalizedKey,
    String? displayName,
    String? logo,
    Value<int?> defaultCategoryId = const Value.absent(),
  }) => Merchant(
    id: id ?? this.id,
    normalizedKey: normalizedKey ?? this.normalizedKey,
    displayName: displayName ?? this.displayName,
    logo: logo ?? this.logo,
    defaultCategoryId: defaultCategoryId.present
        ? defaultCategoryId.value
        : this.defaultCategoryId,
  );
  Merchant copyWithCompanion(MerchantsCompanion data) {
    return Merchant(
      id: data.id.present ? data.id.value : this.id,
      normalizedKey: data.normalizedKey.present
          ? data.normalizedKey.value
          : this.normalizedKey,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      logo: data.logo.present ? data.logo.value : this.logo,
      defaultCategoryId: data.defaultCategoryId.present
          ? data.defaultCategoryId.value
          : this.defaultCategoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Merchant(')
          ..write('id: $id, ')
          ..write('normalizedKey: $normalizedKey, ')
          ..write('displayName: $displayName, ')
          ..write('logo: $logo, ')
          ..write('defaultCategoryId: $defaultCategoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, normalizedKey, displayName, logo, defaultCategoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Merchant &&
          other.id == this.id &&
          other.normalizedKey == this.normalizedKey &&
          other.displayName == this.displayName &&
          other.logo == this.logo &&
          other.defaultCategoryId == this.defaultCategoryId);
}

class MerchantsCompanion extends UpdateCompanion<Merchant> {
  final Value<int> id;
  final Value<String> normalizedKey;
  final Value<String> displayName;
  final Value<String> logo;
  final Value<int?> defaultCategoryId;
  const MerchantsCompanion({
    this.id = const Value.absent(),
    this.normalizedKey = const Value.absent(),
    this.displayName = const Value.absent(),
    this.logo = const Value.absent(),
    this.defaultCategoryId = const Value.absent(),
  });
  MerchantsCompanion.insert({
    this.id = const Value.absent(),
    required String normalizedKey,
    required String displayName,
    this.logo = const Value.absent(),
    this.defaultCategoryId = const Value.absent(),
  }) : normalizedKey = Value(normalizedKey),
       displayName = Value(displayName);
  static Insertable<Merchant> custom({
    Expression<int>? id,
    Expression<String>? normalizedKey,
    Expression<String>? displayName,
    Expression<String>? logo,
    Expression<int>? defaultCategoryId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (normalizedKey != null) 'normalized_key': normalizedKey,
      if (displayName != null) 'display_name': displayName,
      if (logo != null) 'logo': logo,
      if (defaultCategoryId != null) 'default_category_id': defaultCategoryId,
    });
  }

  MerchantsCompanion copyWith({
    Value<int>? id,
    Value<String>? normalizedKey,
    Value<String>? displayName,
    Value<String>? logo,
    Value<int?>? defaultCategoryId,
  }) {
    return MerchantsCompanion(
      id: id ?? this.id,
      normalizedKey: normalizedKey ?? this.normalizedKey,
      displayName: displayName ?? this.displayName,
      logo: logo ?? this.logo,
      defaultCategoryId: defaultCategoryId ?? this.defaultCategoryId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (normalizedKey.present) {
      map['normalized_key'] = Variable<String>(normalizedKey.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (logo.present) {
      map['logo'] = Variable<String>(logo.value);
    }
    if (defaultCategoryId.present) {
      map['default_category_id'] = Variable<int>(defaultCategoryId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantsCompanion(')
          ..write('id: $id, ')
          ..write('normalizedKey: $normalizedKey, ')
          ..write('displayName: $displayName, ')
          ..write('logo: $logo, ')
          ..write('defaultCategoryId: $defaultCategoryId')
          ..write(')'))
        .toString();
  }
}

class $MerchantRulesTable extends MerchantRules
    with TableInfo<$MerchantRulesTable, MerchantRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RuleMatchType, String> matchType =
      GeneratedColumn<String>(
        'match_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RuleMatchType>($MerchantRulesTable.$convertermatchType);
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _merchantDisplayNameMeta =
      const VerificationMeta('merchantDisplayName');
  @override
  late final GeneratedColumn<String> merchantDisplayName =
      GeneratedColumn<String>(
        'merchant_display_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<RuleOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RuleOrigin>($MerchantRulesTable.$converterorigin);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    matchType,
    pattern,
    categoryId,
    merchantDisplayName,
    priority,
    origin,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('merchant_display_name')) {
      context.handle(
        _merchantDisplayNameMeta,
        merchantDisplayName.isAcceptableOrUnknown(
          data['merchant_display_name']!,
          _merchantDisplayNameMeta,
        ),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MerchantRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantRule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      matchType: $MerchantRulesTable.$convertermatchType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}match_type'],
        )!,
      ),
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      merchantDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_display_name'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      origin: $MerchantRulesTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MerchantRulesTable createAlias(String alias) {
    return $MerchantRulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<RuleMatchType, String, String> $convertermatchType =
      const EnumNameConverter<RuleMatchType>(RuleMatchType.values);
  static JsonTypeConverter2<RuleOrigin, String, String> $converterorigin =
      const EnumNameConverter<RuleOrigin>(RuleOrigin.values);
}

class MerchantRule extends DataClass implements Insertable<MerchantRule> {
  final int id;
  final RuleMatchType matchType;
  final String pattern;
  final int categoryId;
  final String? merchantDisplayName;
  final int priority;
  final RuleOrigin origin;
  final int createdAt;
  const MerchantRule({
    required this.id,
    required this.matchType,
    required this.pattern,
    required this.categoryId,
    this.merchantDisplayName,
    required this.priority,
    required this.origin,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['match_type'] = Variable<String>(
        $MerchantRulesTable.$convertermatchType.toSql(matchType),
      );
    }
    map['pattern'] = Variable<String>(pattern);
    map['category_id'] = Variable<int>(categoryId);
    if (!nullToAbsent || merchantDisplayName != null) {
      map['merchant_display_name'] = Variable<String>(merchantDisplayName);
    }
    map['priority'] = Variable<int>(priority);
    {
      map['origin'] = Variable<String>(
        $MerchantRulesTable.$converterorigin.toSql(origin),
      );
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  MerchantRulesCompanion toCompanion(bool nullToAbsent) {
    return MerchantRulesCompanion(
      id: Value(id),
      matchType: Value(matchType),
      pattern: Value(pattern),
      categoryId: Value(categoryId),
      merchantDisplayName: merchantDisplayName == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantDisplayName),
      priority: Value(priority),
      origin: Value(origin),
      createdAt: Value(createdAt),
    );
  }

  factory MerchantRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantRule(
      id: serializer.fromJson<int>(json['id']),
      matchType: $MerchantRulesTable.$convertermatchType.fromJson(
        serializer.fromJson<String>(json['matchType']),
      ),
      pattern: serializer.fromJson<String>(json['pattern']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      merchantDisplayName: serializer.fromJson<String?>(
        json['merchantDisplayName'],
      ),
      priority: serializer.fromJson<int>(json['priority']),
      origin: $MerchantRulesTable.$converterorigin.fromJson(
        serializer.fromJson<String>(json['origin']),
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'matchType': serializer.toJson<String>(
        $MerchantRulesTable.$convertermatchType.toJson(matchType),
      ),
      'pattern': serializer.toJson<String>(pattern),
      'categoryId': serializer.toJson<int>(categoryId),
      'merchantDisplayName': serializer.toJson<String?>(merchantDisplayName),
      'priority': serializer.toJson<int>(priority),
      'origin': serializer.toJson<String>(
        $MerchantRulesTable.$converterorigin.toJson(origin),
      ),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  MerchantRule copyWith({
    int? id,
    RuleMatchType? matchType,
    String? pattern,
    int? categoryId,
    Value<String?> merchantDisplayName = const Value.absent(),
    int? priority,
    RuleOrigin? origin,
    int? createdAt,
  }) => MerchantRule(
    id: id ?? this.id,
    matchType: matchType ?? this.matchType,
    pattern: pattern ?? this.pattern,
    categoryId: categoryId ?? this.categoryId,
    merchantDisplayName: merchantDisplayName.present
        ? merchantDisplayName.value
        : this.merchantDisplayName,
    priority: priority ?? this.priority,
    origin: origin ?? this.origin,
    createdAt: createdAt ?? this.createdAt,
  );
  MerchantRule copyWithCompanion(MerchantRulesCompanion data) {
    return MerchantRule(
      id: data.id.present ? data.id.value : this.id,
      matchType: data.matchType.present ? data.matchType.value : this.matchType,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      merchantDisplayName: data.merchantDisplayName.present
          ? data.merchantDisplayName.value
          : this.merchantDisplayName,
      priority: data.priority.present ? data.priority.value : this.priority,
      origin: data.origin.present ? data.origin.value : this.origin,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRule(')
          ..write('id: $id, ')
          ..write('matchType: $matchType, ')
          ..write('pattern: $pattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantDisplayName: $merchantDisplayName, ')
          ..write('priority: $priority, ')
          ..write('origin: $origin, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    matchType,
    pattern,
    categoryId,
    merchantDisplayName,
    priority,
    origin,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantRule &&
          other.id == this.id &&
          other.matchType == this.matchType &&
          other.pattern == this.pattern &&
          other.categoryId == this.categoryId &&
          other.merchantDisplayName == this.merchantDisplayName &&
          other.priority == this.priority &&
          other.origin == this.origin &&
          other.createdAt == this.createdAt);
}

class MerchantRulesCompanion extends UpdateCompanion<MerchantRule> {
  final Value<int> id;
  final Value<RuleMatchType> matchType;
  final Value<String> pattern;
  final Value<int> categoryId;
  final Value<String?> merchantDisplayName;
  final Value<int> priority;
  final Value<RuleOrigin> origin;
  final Value<int> createdAt;
  const MerchantRulesCompanion({
    this.id = const Value.absent(),
    this.matchType = const Value.absent(),
    this.pattern = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.merchantDisplayName = const Value.absent(),
    this.priority = const Value.absent(),
    this.origin = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MerchantRulesCompanion.insert({
    this.id = const Value.absent(),
    required RuleMatchType matchType,
    required String pattern,
    required int categoryId,
    this.merchantDisplayName = const Value.absent(),
    this.priority = const Value.absent(),
    required RuleOrigin origin,
    required int createdAt,
  }) : matchType = Value(matchType),
       pattern = Value(pattern),
       categoryId = Value(categoryId),
       origin = Value(origin),
       createdAt = Value(createdAt);
  static Insertable<MerchantRule> custom({
    Expression<int>? id,
    Expression<String>? matchType,
    Expression<String>? pattern,
    Expression<int>? categoryId,
    Expression<String>? merchantDisplayName,
    Expression<int>? priority,
    Expression<String>? origin,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (matchType != null) 'match_type': matchType,
      if (pattern != null) 'pattern': pattern,
      if (categoryId != null) 'category_id': categoryId,
      if (merchantDisplayName != null)
        'merchant_display_name': merchantDisplayName,
      if (priority != null) 'priority': priority,
      if (origin != null) 'origin': origin,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MerchantRulesCompanion copyWith({
    Value<int>? id,
    Value<RuleMatchType>? matchType,
    Value<String>? pattern,
    Value<int>? categoryId,
    Value<String?>? merchantDisplayName,
    Value<int>? priority,
    Value<RuleOrigin>? origin,
    Value<int>? createdAt,
  }) {
    return MerchantRulesCompanion(
      id: id ?? this.id,
      matchType: matchType ?? this.matchType,
      pattern: pattern ?? this.pattern,
      categoryId: categoryId ?? this.categoryId,
      merchantDisplayName: merchantDisplayName ?? this.merchantDisplayName,
      priority: priority ?? this.priority,
      origin: origin ?? this.origin,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (matchType.present) {
      map['match_type'] = Variable<String>(
        $MerchantRulesTable.$convertermatchType.toSql(matchType.value),
      );
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (merchantDisplayName.present) {
      map['merchant_display_name'] = Variable<String>(
        merchantDisplayName.value,
      );
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $MerchantRulesTable.$converterorigin.toSql(origin.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRulesCompanion(')
          ..write('id: $id, ')
          ..write('matchType: $matchType, ')
          ..write('pattern: $pattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchantDisplayName: $merchantDisplayName, ')
          ..write('priority: $priority, ')
          ..write('origin: $origin, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, Txn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<int> accountId = GeneratedColumn<int>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TxnDirection, String> direction =
      GeneratedColumn<String>(
        'direction',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnDirection>($TransactionsTable.$converterdirection);
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TxnKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnKind>($TransactionsTable.$converterkind);
  static const VerificationMeta _merchantRawMeta = const VerificationMeta(
    'merchantRaw',
  );
  @override
  late final GeneratedColumn<String> merchantRaw = GeneratedColumn<String>(
    'merchant_raw',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _merchantIdMeta = const VerificationMeta(
    'merchantId',
  );
  @override
  late final GeneratedColumn<int> merchantId = GeneratedColumn<int>(
    'merchant_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES merchants (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _refNoMeta = const VerificationMeta('refNo');
  @override
  late final GeneratedColumn<String> refNo = GeneratedColumn<String>(
    'ref_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _counterpartyVpaMeta = const VerificationMeta(
    'counterpartyVpa',
  );
  @override
  late final GeneratedColumn<String> counterpartyVpa = GeneratedColumn<String>(
    'counterparty_vpa',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<int> confidence = GeneratedColumn<int>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(100),
  );
  static const VerificationMeta _availableLimitPaiseMeta =
      const VerificationMeta('availableLimitPaise');
  @override
  late final GeneratedColumn<int> availableLimitPaise = GeneratedColumn<int>(
    'available_limit_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _availableBalancePaiseMeta =
      const VerificationMeta('availableBalancePaise');
  @override
  late final GeneratedColumn<int> availableBalancePaise = GeneratedColumn<int>(
    'available_balance_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countsFromMeta = const VerificationMeta(
    'countsFrom',
  );
  @override
  late final GeneratedColumn<int> countsFrom = GeneratedColumn<int>(
    'counts_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countsMonthsMeta = const VerificationMeta(
    'countsMonths',
  );
  @override
  late final GeneratedColumn<int> countsMonths = GeneratedColumn<int>(
    'counts_months',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _userEditedMeta = const VerificationMeta(
    'userEdited',
  );
  @override
  late final GeneratedColumn<bool> userEdited = GeneratedColumn<bool>(
    'user_edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("user_edited" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    direction,
    amountPaise,
    occurredAt,
    kind,
    merchantRaw,
    merchantId,
    categoryId,
    refNo,
    counterpartyVpa,
    note,
    confidence,
    availableLimitPaise,
    availableBalancePaise,
    countsFrom,
    countsMonths,
    userEdited,
    isHidden,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Txn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('merchant_raw')) {
      context.handle(
        _merchantRawMeta,
        merchantRaw.isAcceptableOrUnknown(
          data['merchant_raw']!,
          _merchantRawMeta,
        ),
      );
    }
    if (data.containsKey('merchant_id')) {
      context.handle(
        _merchantIdMeta,
        merchantId.isAcceptableOrUnknown(data['merchant_id']!, _merchantIdMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('ref_no')) {
      context.handle(
        _refNoMeta,
        refNo.isAcceptableOrUnknown(data['ref_no']!, _refNoMeta),
      );
    }
    if (data.containsKey('counterparty_vpa')) {
      context.handle(
        _counterpartyVpaMeta,
        counterpartyVpa.isAcceptableOrUnknown(
          data['counterparty_vpa']!,
          _counterpartyVpaMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('available_limit_paise')) {
      context.handle(
        _availableLimitPaiseMeta,
        availableLimitPaise.isAcceptableOrUnknown(
          data['available_limit_paise']!,
          _availableLimitPaiseMeta,
        ),
      );
    }
    if (data.containsKey('available_balance_paise')) {
      context.handle(
        _availableBalancePaiseMeta,
        availableBalancePaise.isAcceptableOrUnknown(
          data['available_balance_paise']!,
          _availableBalancePaiseMeta,
        ),
      );
    }
    if (data.containsKey('counts_from')) {
      context.handle(
        _countsFromMeta,
        countsFrom.isAcceptableOrUnknown(data['counts_from']!, _countsFromMeta),
      );
    }
    if (data.containsKey('counts_months')) {
      context.handle(
        _countsMonthsMeta,
        countsMonths.isAcceptableOrUnknown(
          data['counts_months']!,
          _countsMonthsMeta,
        ),
      );
    }
    if (data.containsKey('user_edited')) {
      context.handle(
        _userEditedMeta,
        userEdited.isAcceptableOrUnknown(data['user_edited']!, _userEditedMeta),
      );
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Txn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Txn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}account_id'],
      )!,
      direction: $TransactionsTable.$converterdirection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}direction'],
        )!,
      ),
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at'],
      )!,
      kind: $TransactionsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      merchantRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant_raw'],
      )!,
      merchantId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}merchant_id'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      refNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ref_no'],
      ),
      counterpartyVpa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty_vpa'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confidence'],
      )!,
      availableLimitPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}available_limit_paise'],
      ),
      availableBalancePaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}available_balance_paise'],
      ),
      countsFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counts_from'],
      ),
      countsMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counts_months'],
      )!,
      userEdited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}user_edited'],
      )!,
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TxnDirection, String, String> $converterdirection =
      const EnumNameConverter<TxnDirection>(TxnDirection.values);
  static JsonTypeConverter2<TxnKind, String, String> $converterkind =
      const EnumNameConverter<TxnKind>(TxnKind.values);
}

class Txn extends DataClass implements Insertable<Txn> {
  final int id;
  final int accountId;
  final TxnDirection direction;
  final int amountPaise;
  final int occurredAt;
  final TxnKind kind;
  final String merchantRaw;
  final int? merchantId;
  final int? categoryId;
  final String? refNo;
  final String? counterpartyVpa;
  final String note;
  final int confidence;

  /// The card's available limit right after this, when the message said (v3).
  final int? availableLimitPaise;

  /// The bank account's balance right after this, when the message said (v8).
  final int? availableBalancePaise;

  /// The first month it counts in as spending, by its start, when that is
  /// not the month it was paid in; and over how many months (v10, `CountsIn`).
  final int? countsFrom;
  final int countsMonths;
  final bool userEdited;
  final bool isHidden;
  final int createdAt;
  final int updatedAt;
  const Txn({
    required this.id,
    required this.accountId,
    required this.direction,
    required this.amountPaise,
    required this.occurredAt,
    required this.kind,
    required this.merchantRaw,
    this.merchantId,
    this.categoryId,
    this.refNo,
    this.counterpartyVpa,
    required this.note,
    required this.confidence,
    this.availableLimitPaise,
    this.availableBalancePaise,
    this.countsFrom,
    required this.countsMonths,
    required this.userEdited,
    required this.isHidden,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['account_id'] = Variable<int>(accountId);
    {
      map['direction'] = Variable<String>(
        $TransactionsTable.$converterdirection.toSql(direction),
      );
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['occurred_at'] = Variable<int>(occurredAt);
    {
      map['kind'] = Variable<String>(
        $TransactionsTable.$converterkind.toSql(kind),
      );
    }
    map['merchant_raw'] = Variable<String>(merchantRaw);
    if (!nullToAbsent || merchantId != null) {
      map['merchant_id'] = Variable<int>(merchantId);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || refNo != null) {
      map['ref_no'] = Variable<String>(refNo);
    }
    if (!nullToAbsent || counterpartyVpa != null) {
      map['counterparty_vpa'] = Variable<String>(counterpartyVpa);
    }
    map['note'] = Variable<String>(note);
    map['confidence'] = Variable<int>(confidence);
    if (!nullToAbsent || availableLimitPaise != null) {
      map['available_limit_paise'] = Variable<int>(availableLimitPaise);
    }
    if (!nullToAbsent || availableBalancePaise != null) {
      map['available_balance_paise'] = Variable<int>(availableBalancePaise);
    }
    if (!nullToAbsent || countsFrom != null) {
      map['counts_from'] = Variable<int>(countsFrom);
    }
    map['counts_months'] = Variable<int>(countsMonths);
    map['user_edited'] = Variable<bool>(userEdited);
    map['is_hidden'] = Variable<bool>(isHidden);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      direction: Value(direction),
      amountPaise: Value(amountPaise),
      occurredAt: Value(occurredAt),
      kind: Value(kind),
      merchantRaw: Value(merchantRaw),
      merchantId: merchantId == null && nullToAbsent
          ? const Value.absent()
          : Value(merchantId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      refNo: refNo == null && nullToAbsent
          ? const Value.absent()
          : Value(refNo),
      counterpartyVpa: counterpartyVpa == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyVpa),
      note: Value(note),
      confidence: Value(confidence),
      availableLimitPaise: availableLimitPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(availableLimitPaise),
      availableBalancePaise: availableBalancePaise == null && nullToAbsent
          ? const Value.absent()
          : Value(availableBalancePaise),
      countsFrom: countsFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(countsFrom),
      countsMonths: Value(countsMonths),
      userEdited: Value(userEdited),
      isHidden: Value(isHidden),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Txn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Txn(
      id: serializer.fromJson<int>(json['id']),
      accountId: serializer.fromJson<int>(json['accountId']),
      direction: $TransactionsTable.$converterdirection.fromJson(
        serializer.fromJson<String>(json['direction']),
      ),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      kind: $TransactionsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      merchantRaw: serializer.fromJson<String>(json['merchantRaw']),
      merchantId: serializer.fromJson<int?>(json['merchantId']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      refNo: serializer.fromJson<String?>(json['refNo']),
      counterpartyVpa: serializer.fromJson<String?>(json['counterpartyVpa']),
      note: serializer.fromJson<String>(json['note']),
      confidence: serializer.fromJson<int>(json['confidence']),
      availableLimitPaise: serializer.fromJson<int?>(
        json['availableLimitPaise'],
      ),
      availableBalancePaise: serializer.fromJson<int?>(
        json['availableBalancePaise'],
      ),
      countsFrom: serializer.fromJson<int?>(json['countsFrom']),
      countsMonths: serializer.fromJson<int>(json['countsMonths']),
      userEdited: serializer.fromJson<bool>(json['userEdited']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'accountId': serializer.toJson<int>(accountId),
      'direction': serializer.toJson<String>(
        $TransactionsTable.$converterdirection.toJson(direction),
      ),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'kind': serializer.toJson<String>(
        $TransactionsTable.$converterkind.toJson(kind),
      ),
      'merchantRaw': serializer.toJson<String>(merchantRaw),
      'merchantId': serializer.toJson<int?>(merchantId),
      'categoryId': serializer.toJson<int?>(categoryId),
      'refNo': serializer.toJson<String?>(refNo),
      'counterpartyVpa': serializer.toJson<String?>(counterpartyVpa),
      'note': serializer.toJson<String>(note),
      'confidence': serializer.toJson<int>(confidence),
      'availableLimitPaise': serializer.toJson<int?>(availableLimitPaise),
      'availableBalancePaise': serializer.toJson<int?>(availableBalancePaise),
      'countsFrom': serializer.toJson<int?>(countsFrom),
      'countsMonths': serializer.toJson<int>(countsMonths),
      'userEdited': serializer.toJson<bool>(userEdited),
      'isHidden': serializer.toJson<bool>(isHidden),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Txn copyWith({
    int? id,
    int? accountId,
    TxnDirection? direction,
    int? amountPaise,
    int? occurredAt,
    TxnKind? kind,
    String? merchantRaw,
    Value<int?> merchantId = const Value.absent(),
    Value<int?> categoryId = const Value.absent(),
    Value<String?> refNo = const Value.absent(),
    Value<String?> counterpartyVpa = const Value.absent(),
    String? note,
    int? confidence,
    Value<int?> availableLimitPaise = const Value.absent(),
    Value<int?> availableBalancePaise = const Value.absent(),
    Value<int?> countsFrom = const Value.absent(),
    int? countsMonths,
    bool? userEdited,
    bool? isHidden,
    int? createdAt,
    int? updatedAt,
  }) => Txn(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    direction: direction ?? this.direction,
    amountPaise: amountPaise ?? this.amountPaise,
    occurredAt: occurredAt ?? this.occurredAt,
    kind: kind ?? this.kind,
    merchantRaw: merchantRaw ?? this.merchantRaw,
    merchantId: merchantId.present ? merchantId.value : this.merchantId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    refNo: refNo.present ? refNo.value : this.refNo,
    counterpartyVpa: counterpartyVpa.present
        ? counterpartyVpa.value
        : this.counterpartyVpa,
    note: note ?? this.note,
    confidence: confidence ?? this.confidence,
    availableLimitPaise: availableLimitPaise.present
        ? availableLimitPaise.value
        : this.availableLimitPaise,
    availableBalancePaise: availableBalancePaise.present
        ? availableBalancePaise.value
        : this.availableBalancePaise,
    countsFrom: countsFrom.present ? countsFrom.value : this.countsFrom,
    countsMonths: countsMonths ?? this.countsMonths,
    userEdited: userEdited ?? this.userEdited,
    isHidden: isHidden ?? this.isHidden,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Txn copyWithCompanion(TransactionsCompanion data) {
    return Txn(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      direction: data.direction.present ? data.direction.value : this.direction,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      merchantRaw: data.merchantRaw.present
          ? data.merchantRaw.value
          : this.merchantRaw,
      merchantId: data.merchantId.present
          ? data.merchantId.value
          : this.merchantId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      refNo: data.refNo.present ? data.refNo.value : this.refNo,
      counterpartyVpa: data.counterpartyVpa.present
          ? data.counterpartyVpa.value
          : this.counterpartyVpa,
      note: data.note.present ? data.note.value : this.note,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      availableLimitPaise: data.availableLimitPaise.present
          ? data.availableLimitPaise.value
          : this.availableLimitPaise,
      availableBalancePaise: data.availableBalancePaise.present
          ? data.availableBalancePaise.value
          : this.availableBalancePaise,
      countsFrom: data.countsFrom.present
          ? data.countsFrom.value
          : this.countsFrom,
      countsMonths: data.countsMonths.present
          ? data.countsMonths.value
          : this.countsMonths,
      userEdited: data.userEdited.present
          ? data.userEdited.value
          : this.userEdited,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Txn(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('direction: $direction, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('kind: $kind, ')
          ..write('merchantRaw: $merchantRaw, ')
          ..write('merchantId: $merchantId, ')
          ..write('categoryId: $categoryId, ')
          ..write('refNo: $refNo, ')
          ..write('counterpartyVpa: $counterpartyVpa, ')
          ..write('note: $note, ')
          ..write('confidence: $confidence, ')
          ..write('availableLimitPaise: $availableLimitPaise, ')
          ..write('availableBalancePaise: $availableBalancePaise, ')
          ..write('countsFrom: $countsFrom, ')
          ..write('countsMonths: $countsMonths, ')
          ..write('userEdited: $userEdited, ')
          ..write('isHidden: $isHidden, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    accountId,
    direction,
    amountPaise,
    occurredAt,
    kind,
    merchantRaw,
    merchantId,
    categoryId,
    refNo,
    counterpartyVpa,
    note,
    confidence,
    availableLimitPaise,
    availableBalancePaise,
    countsFrom,
    countsMonths,
    userEdited,
    isHidden,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Txn &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.direction == this.direction &&
          other.amountPaise == this.amountPaise &&
          other.occurredAt == this.occurredAt &&
          other.kind == this.kind &&
          other.merchantRaw == this.merchantRaw &&
          other.merchantId == this.merchantId &&
          other.categoryId == this.categoryId &&
          other.refNo == this.refNo &&
          other.counterpartyVpa == this.counterpartyVpa &&
          other.note == this.note &&
          other.confidence == this.confidence &&
          other.availableLimitPaise == this.availableLimitPaise &&
          other.availableBalancePaise == this.availableBalancePaise &&
          other.countsFrom == this.countsFrom &&
          other.countsMonths == this.countsMonths &&
          other.userEdited == this.userEdited &&
          other.isHidden == this.isHidden &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TransactionsCompanion extends UpdateCompanion<Txn> {
  final Value<int> id;
  final Value<int> accountId;
  final Value<TxnDirection> direction;
  final Value<int> amountPaise;
  final Value<int> occurredAt;
  final Value<TxnKind> kind;
  final Value<String> merchantRaw;
  final Value<int?> merchantId;
  final Value<int?> categoryId;
  final Value<String?> refNo;
  final Value<String?> counterpartyVpa;
  final Value<String> note;
  final Value<int> confidence;
  final Value<int?> availableLimitPaise;
  final Value<int?> availableBalancePaise;
  final Value<int?> countsFrom;
  final Value<int> countsMonths;
  final Value<bool> userEdited;
  final Value<bool> isHidden;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.direction = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.merchantRaw = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.refNo = const Value.absent(),
    this.counterpartyVpa = const Value.absent(),
    this.note = const Value.absent(),
    this.confidence = const Value.absent(),
    this.availableLimitPaise = const Value.absent(),
    this.availableBalancePaise = const Value.absent(),
    this.countsFrom = const Value.absent(),
    this.countsMonths = const Value.absent(),
    this.userEdited = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TransactionsCompanion.insert({
    this.id = const Value.absent(),
    required int accountId,
    required TxnDirection direction,
    required int amountPaise,
    required int occurredAt,
    required TxnKind kind,
    this.merchantRaw = const Value.absent(),
    this.merchantId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.refNo = const Value.absent(),
    this.counterpartyVpa = const Value.absent(),
    this.note = const Value.absent(),
    this.confidence = const Value.absent(),
    this.availableLimitPaise = const Value.absent(),
    this.availableBalancePaise = const Value.absent(),
    this.countsFrom = const Value.absent(),
    this.countsMonths = const Value.absent(),
    this.userEdited = const Value.absent(),
    this.isHidden = const Value.absent(),
    required int createdAt,
    required int updatedAt,
  }) : accountId = Value(accountId),
       direction = Value(direction),
       amountPaise = Value(amountPaise),
       occurredAt = Value(occurredAt),
       kind = Value(kind),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Txn> custom({
    Expression<int>? id,
    Expression<int>? accountId,
    Expression<String>? direction,
    Expression<int>? amountPaise,
    Expression<int>? occurredAt,
    Expression<String>? kind,
    Expression<String>? merchantRaw,
    Expression<int>? merchantId,
    Expression<int>? categoryId,
    Expression<String>? refNo,
    Expression<String>? counterpartyVpa,
    Expression<String>? note,
    Expression<int>? confidence,
    Expression<int>? availableLimitPaise,
    Expression<int>? availableBalancePaise,
    Expression<int>? countsFrom,
    Expression<int>? countsMonths,
    Expression<bool>? userEdited,
    Expression<bool>? isHidden,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (direction != null) 'direction': direction,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (kind != null) 'kind': kind,
      if (merchantRaw != null) 'merchant_raw': merchantRaw,
      if (merchantId != null) 'merchant_id': merchantId,
      if (categoryId != null) 'category_id': categoryId,
      if (refNo != null) 'ref_no': refNo,
      if (counterpartyVpa != null) 'counterparty_vpa': counterpartyVpa,
      if (note != null) 'note': note,
      if (confidence != null) 'confidence': confidence,
      if (availableLimitPaise != null)
        'available_limit_paise': availableLimitPaise,
      if (availableBalancePaise != null)
        'available_balance_paise': availableBalancePaise,
      if (countsFrom != null) 'counts_from': countsFrom,
      if (countsMonths != null) 'counts_months': countsMonths,
      if (userEdited != null) 'user_edited': userEdited,
      if (isHidden != null) 'is_hidden': isHidden,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TransactionsCompanion copyWith({
    Value<int>? id,
    Value<int>? accountId,
    Value<TxnDirection>? direction,
    Value<int>? amountPaise,
    Value<int>? occurredAt,
    Value<TxnKind>? kind,
    Value<String>? merchantRaw,
    Value<int?>? merchantId,
    Value<int?>? categoryId,
    Value<String?>? refNo,
    Value<String?>? counterpartyVpa,
    Value<String>? note,
    Value<int>? confidence,
    Value<int?>? availableLimitPaise,
    Value<int?>? availableBalancePaise,
    Value<int?>? countsFrom,
    Value<int>? countsMonths,
    Value<bool>? userEdited,
    Value<bool>? isHidden,
    Value<int>? createdAt,
    Value<int>? updatedAt,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      direction: direction ?? this.direction,
      amountPaise: amountPaise ?? this.amountPaise,
      occurredAt: occurredAt ?? this.occurredAt,
      kind: kind ?? this.kind,
      merchantRaw: merchantRaw ?? this.merchantRaw,
      merchantId: merchantId ?? this.merchantId,
      categoryId: categoryId ?? this.categoryId,
      refNo: refNo ?? this.refNo,
      counterpartyVpa: counterpartyVpa ?? this.counterpartyVpa,
      note: note ?? this.note,
      confidence: confidence ?? this.confidence,
      availableLimitPaise: availableLimitPaise ?? this.availableLimitPaise,
      availableBalancePaise:
          availableBalancePaise ?? this.availableBalancePaise,
      countsFrom: countsFrom ?? this.countsFrom,
      countsMonths: countsMonths ?? this.countsMonths,
      userEdited: userEdited ?? this.userEdited,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<int>(accountId.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(
        $TransactionsTable.$converterdirection.toSql(direction.value),
      );
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $TransactionsTable.$converterkind.toSql(kind.value),
      );
    }
    if (merchantRaw.present) {
      map['merchant_raw'] = Variable<String>(merchantRaw.value);
    }
    if (merchantId.present) {
      map['merchant_id'] = Variable<int>(merchantId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (refNo.present) {
      map['ref_no'] = Variable<String>(refNo.value);
    }
    if (counterpartyVpa.present) {
      map['counterparty_vpa'] = Variable<String>(counterpartyVpa.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<int>(confidence.value);
    }
    if (availableLimitPaise.present) {
      map['available_limit_paise'] = Variable<int>(availableLimitPaise.value);
    }
    if (availableBalancePaise.present) {
      map['available_balance_paise'] = Variable<int>(
        availableBalancePaise.value,
      );
    }
    if (countsFrom.present) {
      map['counts_from'] = Variable<int>(countsFrom.value);
    }
    if (countsMonths.present) {
      map['counts_months'] = Variable<int>(countsMonths.value);
    }
    if (userEdited.present) {
      map['user_edited'] = Variable<bool>(userEdited.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('direction: $direction, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('kind: $kind, ')
          ..write('merchantRaw: $merchantRaw, ')
          ..write('merchantId: $merchantId, ')
          ..write('categoryId: $categoryId, ')
          ..write('refNo: $refNo, ')
          ..write('counterpartyVpa: $counterpartyVpa, ')
          ..write('note: $note, ')
          ..write('confidence: $confidence, ')
          ..write('availableLimitPaise: $availableLimitPaise, ')
          ..write('availableBalancePaise: $availableBalancePaise, ')
          ..write('countsFrom: $countsFrom, ')
          ..write('countsMonths: $countsMonths, ')
          ..write('userEdited: $userEdited, ')
          ..write('isHidden: $isHidden, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $TransactionSourcesTable extends TransactionSources
    with TableInfo<$TransactionSourcesTable, TransactionSource> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSourcesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _rawEventIdMeta = const VerificationMeta(
    'rawEventId',
  );
  @override
  late final GeneratedColumn<int> rawEventId = GeneratedColumn<int>(
    'raw_event_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES raw_events (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [transactionId, rawEventId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_sources';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionSource> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('raw_event_id')) {
      context.handle(
        _rawEventIdMeta,
        rawEventId.isAcceptableOrUnknown(
          data['raw_event_id']!,
          _rawEventIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rawEventIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {transactionId, rawEventId};
  @override
  TransactionSource map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionSource(
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      )!,
      rawEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}raw_event_id'],
      )!,
    );
  }

  @override
  $TransactionSourcesTable createAlias(String alias) {
    return $TransactionSourcesTable(attachedDatabase, alias);
  }
}

class TransactionSource extends DataClass
    implements Insertable<TransactionSource> {
  final int transactionId;
  final int rawEventId;
  const TransactionSource({
    required this.transactionId,
    required this.rawEventId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['transaction_id'] = Variable<int>(transactionId);
    map['raw_event_id'] = Variable<int>(rawEventId);
    return map;
  }

  TransactionSourcesCompanion toCompanion(bool nullToAbsent) {
    return TransactionSourcesCompanion(
      transactionId: Value(transactionId),
      rawEventId: Value(rawEventId),
    );
  }

  factory TransactionSource.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionSource(
      transactionId: serializer.fromJson<int>(json['transactionId']),
      rawEventId: serializer.fromJson<int>(json['rawEventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'transactionId': serializer.toJson<int>(transactionId),
      'rawEventId': serializer.toJson<int>(rawEventId),
    };
  }

  TransactionSource copyWith({int? transactionId, int? rawEventId}) =>
      TransactionSource(
        transactionId: transactionId ?? this.transactionId,
        rawEventId: rawEventId ?? this.rawEventId,
      );
  TransactionSource copyWithCompanion(TransactionSourcesCompanion data) {
    return TransactionSource(
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      rawEventId: data.rawEventId.present
          ? data.rawEventId.value
          : this.rawEventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSource(')
          ..write('transactionId: $transactionId, ')
          ..write('rawEventId: $rawEventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(transactionId, rawEventId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionSource &&
          other.transactionId == this.transactionId &&
          other.rawEventId == this.rawEventId);
}

class TransactionSourcesCompanion extends UpdateCompanion<TransactionSource> {
  final Value<int> transactionId;
  final Value<int> rawEventId;
  final Value<int> rowid;
  const TransactionSourcesCompanion({
    this.transactionId = const Value.absent(),
    this.rawEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionSourcesCompanion.insert({
    required int transactionId,
    required int rawEventId,
    this.rowid = const Value.absent(),
  }) : transactionId = Value(transactionId),
       rawEventId = Value(rawEventId);
  static Insertable<TransactionSource> custom({
    Expression<int>? transactionId,
    Expression<int>? rawEventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (transactionId != null) 'transaction_id': transactionId,
      if (rawEventId != null) 'raw_event_id': rawEventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionSourcesCompanion copyWith({
    Value<int>? transactionId,
    Value<int>? rawEventId,
    Value<int>? rowid,
  }) {
    return TransactionSourcesCompanion(
      transactionId: transactionId ?? this.transactionId,
      rawEventId: rawEventId ?? this.rawEventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (rawEventId.present) {
      map['raw_event_id'] = Variable<int>(rawEventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSourcesCompanion(')
          ..write('transactionId: $transactionId, ')
          ..write('rawEventId: $rawEventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransferLinksTable extends TransferLinks
    with TableInfo<$TransferLinksTable, TransferLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransferLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _outTxnIdMeta = const VerificationMeta(
    'outTxnId',
  );
  @override
  late final GeneratedColumn<int> outTxnId = GeneratedColumn<int>(
    'out_txn_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _inTxnIdMeta = const VerificationMeta(
    'inTxnId',
  );
  @override
  late final GeneratedColumn<int> inTxnId = GeneratedColumn<int>(
    'in_txn_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TransferType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TransferType>($TransferLinksTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<MatchedBy, String> matchedBy =
      GeneratedColumn<String>(
        'matched_by',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MatchedBy>($TransferLinksTable.$convertermatchedBy);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    outTxnId,
    inTxnId,
    type,
    matchedBy,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transfer_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransferLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('out_txn_id')) {
      context.handle(
        _outTxnIdMeta,
        outTxnId.isAcceptableOrUnknown(data['out_txn_id']!, _outTxnIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outTxnIdMeta);
    }
    if (data.containsKey('in_txn_id')) {
      context.handle(
        _inTxnIdMeta,
        inTxnId.isAcceptableOrUnknown(data['in_txn_id']!, _inTxnIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransferLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransferLink(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      outTxnId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}out_txn_id'],
      )!,
      inTxnId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}in_txn_id'],
      ),
      type: $TransferLinksTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      matchedBy: $TransferLinksTable.$convertermatchedBy.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}matched_by'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransferLinksTable createAlias(String alias) {
    return $TransferLinksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TransferType, String, String> $convertertype =
      const EnumNameConverter<TransferType>(TransferType.values);
  static JsonTypeConverter2<MatchedBy, String, String> $convertermatchedBy =
      const EnumNameConverter<MatchedBy>(MatchedBy.values);
}

class TransferLink extends DataClass implements Insertable<TransferLink> {
  final int id;
  final int outTxnId;
  final int? inTxnId;
  final TransferType type;
  final MatchedBy matchedBy;
  final int createdAt;
  const TransferLink({
    required this.id,
    required this.outTxnId,
    this.inTxnId,
    required this.type,
    required this.matchedBy,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['out_txn_id'] = Variable<int>(outTxnId);
    if (!nullToAbsent || inTxnId != null) {
      map['in_txn_id'] = Variable<int>(inTxnId);
    }
    {
      map['type'] = Variable<String>(
        $TransferLinksTable.$convertertype.toSql(type),
      );
    }
    {
      map['matched_by'] = Variable<String>(
        $TransferLinksTable.$convertermatchedBy.toSql(matchedBy),
      );
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  TransferLinksCompanion toCompanion(bool nullToAbsent) {
    return TransferLinksCompanion(
      id: Value(id),
      outTxnId: Value(outTxnId),
      inTxnId: inTxnId == null && nullToAbsent
          ? const Value.absent()
          : Value(inTxnId),
      type: Value(type),
      matchedBy: Value(matchedBy),
      createdAt: Value(createdAt),
    );
  }

  factory TransferLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransferLink(
      id: serializer.fromJson<int>(json['id']),
      outTxnId: serializer.fromJson<int>(json['outTxnId']),
      inTxnId: serializer.fromJson<int?>(json['inTxnId']),
      type: $TransferLinksTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      matchedBy: $TransferLinksTable.$convertermatchedBy.fromJson(
        serializer.fromJson<String>(json['matchedBy']),
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'outTxnId': serializer.toJson<int>(outTxnId),
      'inTxnId': serializer.toJson<int?>(inTxnId),
      'type': serializer.toJson<String>(
        $TransferLinksTable.$convertertype.toJson(type),
      ),
      'matchedBy': serializer.toJson<String>(
        $TransferLinksTable.$convertermatchedBy.toJson(matchedBy),
      ),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  TransferLink copyWith({
    int? id,
    int? outTxnId,
    Value<int?> inTxnId = const Value.absent(),
    TransferType? type,
    MatchedBy? matchedBy,
    int? createdAt,
  }) => TransferLink(
    id: id ?? this.id,
    outTxnId: outTxnId ?? this.outTxnId,
    inTxnId: inTxnId.present ? inTxnId.value : this.inTxnId,
    type: type ?? this.type,
    matchedBy: matchedBy ?? this.matchedBy,
    createdAt: createdAt ?? this.createdAt,
  );
  TransferLink copyWithCompanion(TransferLinksCompanion data) {
    return TransferLink(
      id: data.id.present ? data.id.value : this.id,
      outTxnId: data.outTxnId.present ? data.outTxnId.value : this.outTxnId,
      inTxnId: data.inTxnId.present ? data.inTxnId.value : this.inTxnId,
      type: data.type.present ? data.type.value : this.type,
      matchedBy: data.matchedBy.present ? data.matchedBy.value : this.matchedBy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransferLink(')
          ..write('id: $id, ')
          ..write('outTxnId: $outTxnId, ')
          ..write('inTxnId: $inTxnId, ')
          ..write('type: $type, ')
          ..write('matchedBy: $matchedBy, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, outTxnId, inTxnId, type, matchedBy, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransferLink &&
          other.id == this.id &&
          other.outTxnId == this.outTxnId &&
          other.inTxnId == this.inTxnId &&
          other.type == this.type &&
          other.matchedBy == this.matchedBy &&
          other.createdAt == this.createdAt);
}

class TransferLinksCompanion extends UpdateCompanion<TransferLink> {
  final Value<int> id;
  final Value<int> outTxnId;
  final Value<int?> inTxnId;
  final Value<TransferType> type;
  final Value<MatchedBy> matchedBy;
  final Value<int> createdAt;
  const TransferLinksCompanion({
    this.id = const Value.absent(),
    this.outTxnId = const Value.absent(),
    this.inTxnId = const Value.absent(),
    this.type = const Value.absent(),
    this.matchedBy = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  TransferLinksCompanion.insert({
    this.id = const Value.absent(),
    required int outTxnId,
    this.inTxnId = const Value.absent(),
    required TransferType type,
    required MatchedBy matchedBy,
    required int createdAt,
  }) : outTxnId = Value(outTxnId),
       type = Value(type),
       matchedBy = Value(matchedBy),
       createdAt = Value(createdAt);
  static Insertable<TransferLink> custom({
    Expression<int>? id,
    Expression<int>? outTxnId,
    Expression<int>? inTxnId,
    Expression<String>? type,
    Expression<String>? matchedBy,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (outTxnId != null) 'out_txn_id': outTxnId,
      if (inTxnId != null) 'in_txn_id': inTxnId,
      if (type != null) 'type': type,
      if (matchedBy != null) 'matched_by': matchedBy,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  TransferLinksCompanion copyWith({
    Value<int>? id,
    Value<int>? outTxnId,
    Value<int?>? inTxnId,
    Value<TransferType>? type,
    Value<MatchedBy>? matchedBy,
    Value<int>? createdAt,
  }) {
    return TransferLinksCompanion(
      id: id ?? this.id,
      outTxnId: outTxnId ?? this.outTxnId,
      inTxnId: inTxnId ?? this.inTxnId,
      type: type ?? this.type,
      matchedBy: matchedBy ?? this.matchedBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (outTxnId.present) {
      map['out_txn_id'] = Variable<int>(outTxnId.value);
    }
    if (inTxnId.present) {
      map['in_txn_id'] = Variable<int>(inTxnId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $TransferLinksTable.$convertertype.toSql(type.value),
      );
    }
    if (matchedBy.present) {
      map['matched_by'] = Variable<String>(
        $TransferLinksTable.$convertermatchedBy.toSql(matchedBy.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransferLinksCompanion(')
          ..write('id: $id, ')
          ..write('outTxnId: $outTxnId, ')
          ..write('inTxnId: $inTxnId, ')
          ..write('type: $type, ')
          ..write('matchedBy: $matchedBy, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, Budget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<BudgetScope, String> scope =
      GeneratedColumn<String>(
        'scope',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BudgetScope>($BudgetsTable.$converterscope);
  static const VerificationMeta _scopeIdMeta = const VerificationMeta(
    'scopeId',
  );
  @override
  late final GeneratedColumn<int> scopeId = GeneratedColumn<int>(
    'scope_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<String> month = GeneratedColumn<String>(
    'month',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scope,
    scopeId,
    month,
    amountPaise,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<Budget> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('scope_id')) {
      context.handle(
        _scopeIdMeta,
        scopeId.isAcceptableOrUnknown(data['scope_id']!, _scopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeIdMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Budget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Budget(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      scope: $BudgetsTable.$converterscope.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}scope'],
        )!,
      ),
      scopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scope_id'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month'],
      ),
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BudgetScope, String, String> $converterscope =
      const EnumNameConverter<BudgetScope>(BudgetScope.values);
}

class Budget extends DataClass implements Insertable<Budget> {
  final int id;
  final BudgetScope scope;
  final int scopeId;

  /// `YYYY-MM`, or null for "every month".
  final String? month;
  final int amountPaise;
  const Budget({
    required this.id,
    required this.scope,
    required this.scopeId,
    this.month,
    required this.amountPaise,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['scope'] = Variable<String>(
        $BudgetsTable.$converterscope.toSql(scope),
      );
    }
    map['scope_id'] = Variable<int>(scopeId);
    if (!nullToAbsent || month != null) {
      map['month'] = Variable<String>(month);
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      scope: Value(scope),
      scopeId: Value(scopeId),
      month: month == null && nullToAbsent
          ? const Value.absent()
          : Value(month),
      amountPaise: Value(amountPaise),
    );
  }

  factory Budget.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Budget(
      id: serializer.fromJson<int>(json['id']),
      scope: $BudgetsTable.$converterscope.fromJson(
        serializer.fromJson<String>(json['scope']),
      ),
      scopeId: serializer.fromJson<int>(json['scopeId']),
      month: serializer.fromJson<String?>(json['month']),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'scope': serializer.toJson<String>(
        $BudgetsTable.$converterscope.toJson(scope),
      ),
      'scopeId': serializer.toJson<int>(scopeId),
      'month': serializer.toJson<String?>(month),
      'amountPaise': serializer.toJson<int>(amountPaise),
    };
  }

  Budget copyWith({
    int? id,
    BudgetScope? scope,
    int? scopeId,
    Value<String?> month = const Value.absent(),
    int? amountPaise,
  }) => Budget(
    id: id ?? this.id,
    scope: scope ?? this.scope,
    scopeId: scopeId ?? this.scopeId,
    month: month.present ? month.value : this.month,
    amountPaise: amountPaise ?? this.amountPaise,
  );
  Budget copyWithCompanion(BudgetsCompanion data) {
    return Budget(
      id: data.id.present ? data.id.value : this.id,
      scope: data.scope.present ? data.scope.value : this.scope,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      month: data.month.present ? data.month.value : this.month,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Budget(')
          ..write('id: $id, ')
          ..write('scope: $scope, ')
          ..write('scopeId: $scopeId, ')
          ..write('month: $month, ')
          ..write('amountPaise: $amountPaise')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, scope, scopeId, month, amountPaise);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Budget &&
          other.id == this.id &&
          other.scope == this.scope &&
          other.scopeId == this.scopeId &&
          other.month == this.month &&
          other.amountPaise == this.amountPaise);
}

class BudgetsCompanion extends UpdateCompanion<Budget> {
  final Value<int> id;
  final Value<BudgetScope> scope;
  final Value<int> scopeId;
  final Value<String?> month;
  final Value<int> amountPaise;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.scope = const Value.absent(),
    this.scopeId = const Value.absent(),
    this.month = const Value.absent(),
    this.amountPaise = const Value.absent(),
  });
  BudgetsCompanion.insert({
    this.id = const Value.absent(),
    required BudgetScope scope,
    required int scopeId,
    this.month = const Value.absent(),
    required int amountPaise,
  }) : scope = Value(scope),
       scopeId = Value(scopeId),
       amountPaise = Value(amountPaise);
  static Insertable<Budget> custom({
    Expression<int>? id,
    Expression<String>? scope,
    Expression<int>? scopeId,
    Expression<String>? month,
    Expression<int>? amountPaise,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scope != null) 'scope': scope,
      if (scopeId != null) 'scope_id': scopeId,
      if (month != null) 'month': month,
      if (amountPaise != null) 'amount_paise': amountPaise,
    });
  }

  BudgetsCompanion copyWith({
    Value<int>? id,
    Value<BudgetScope>? scope,
    Value<int>? scopeId,
    Value<String?>? month,
    Value<int>? amountPaise,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      scope: scope ?? this.scope,
      scopeId: scopeId ?? this.scopeId,
      month: month ?? this.month,
      amountPaise: amountPaise ?? this.amountPaise,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(
        $BudgetsTable.$converterscope.toSql(scope.value),
      );
    }
    if (scopeId.present) {
      map['scope_id'] = Variable<int>(scopeId.value);
    }
    if (month.present) {
      map['month'] = Variable<String>(month.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('scope: $scope, ')
          ..write('scopeId: $scopeId, ')
          ..write('month: $month, ')
          ..write('amountPaise: $amountPaise')
          ..write(')'))
        .toString();
  }
}

class $GroupsTable extends Groups with TableInfo<$GroupsTable, Group> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GroupKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GroupKind>($GroupsTable.$converterkind);
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  @override
  late final GeneratedColumn<int> startsAt = GeneratedColumn<int>(
    'starts_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  @override
  late final GeneratedColumn<int> endsAt = GeneratedColumn<int>(
    'ends_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _autoTagActiveMeta = const VerificationMeta(
    'autoTagActive',
  );
  @override
  late final GeneratedColumn<bool> autoTagActive = GeneratedColumn<bool>(
    'auto_tag_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_tag_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    colorToken,
    kind,
    startsAt,
    endsAt,
    autoTagActive,
    isArchived,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<Group> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    }
    if (data.containsKey('auto_tag_active')) {
      context.handle(
        _autoTagActiveMeta,
        autoTagActive.isAcceptableOrUnknown(
          data['auto_tag_active']!,
          _autoTagActiveMeta,
        ),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Group map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Group(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      kind: $GroupsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starts_at'],
      ),
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ends_at'],
      ),
      autoTagActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_tag_active'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $GroupsTable createAlias(String alias) {
    return $GroupsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GroupKind, String, String> $converterkind =
      const EnumNameConverter<GroupKind>(GroupKind.values);
}

class Group extends DataClass implements Insertable<Group> {
  final int id;
  final String name;
  final String icon;
  final String colorToken;
  final GroupKind kind;
  final int? startsAt;
  final int? endsAt;
  final bool autoTagActive;
  final bool isArchived;
  final int sortOrder;
  const Group({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorToken,
    required this.kind,
    this.startsAt,
    this.endsAt,
    required this.autoTagActive,
    required this.isArchived,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color_token'] = Variable<String>(colorToken);
    {
      map['kind'] = Variable<String>($GroupsTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || startsAt != null) {
      map['starts_at'] = Variable<int>(startsAt);
    }
    if (!nullToAbsent || endsAt != null) {
      map['ends_at'] = Variable<int>(endsAt);
    }
    map['auto_tag_active'] = Variable<bool>(autoTagActive);
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  GroupsCompanion toCompanion(bool nullToAbsent) {
    return GroupsCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      colorToken: Value(colorToken),
      kind: Value(kind),
      startsAt: startsAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startsAt),
      endsAt: endsAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endsAt),
      autoTagActive: Value(autoTagActive),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
    );
  }

  factory Group.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Group(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      kind: $GroupsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      startsAt: serializer.fromJson<int?>(json['startsAt']),
      endsAt: serializer.fromJson<int?>(json['endsAt']),
      autoTagActive: serializer.fromJson<bool>(json['autoTagActive']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'colorToken': serializer.toJson<String>(colorToken),
      'kind': serializer.toJson<String>(
        $GroupsTable.$converterkind.toJson(kind),
      ),
      'startsAt': serializer.toJson<int?>(startsAt),
      'endsAt': serializer.toJson<int?>(endsAt),
      'autoTagActive': serializer.toJson<bool>(autoTagActive),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Group copyWith({
    int? id,
    String? name,
    String? icon,
    String? colorToken,
    GroupKind? kind,
    Value<int?> startsAt = const Value.absent(),
    Value<int?> endsAt = const Value.absent(),
    bool? autoTagActive,
    bool? isArchived,
    int? sortOrder,
  }) => Group(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    colorToken: colorToken ?? this.colorToken,
    kind: kind ?? this.kind,
    startsAt: startsAt.present ? startsAt.value : this.startsAt,
    endsAt: endsAt.present ? endsAt.value : this.endsAt,
    autoTagActive: autoTagActive ?? this.autoTagActive,
    isArchived: isArchived ?? this.isArchived,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Group copyWithCompanion(GroupsCompanion data) {
    return Group(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      kind: data.kind.present ? data.kind.value : this.kind,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
      autoTagActive: data.autoTagActive.present
          ? data.autoTagActive.value
          : this.autoTagActive,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Group(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('kind: $kind, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('autoTagActive: $autoTagActive, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    colorToken,
    kind,
    startsAt,
    endsAt,
    autoTagActive,
    isArchived,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Group &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorToken == this.colorToken &&
          other.kind == this.kind &&
          other.startsAt == this.startsAt &&
          other.endsAt == this.endsAt &&
          other.autoTagActive == this.autoTagActive &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder);
}

class GroupsCompanion extends UpdateCompanion<Group> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> colorToken;
  final Value<GroupKind> kind;
  final Value<int?> startsAt;
  final Value<int?> endsAt;
  final Value<bool> autoTagActive;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  const GroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.kind = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.autoTagActive = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  GroupsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String icon,
    required String colorToken,
    required GroupKind kind,
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.autoTagActive = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : name = Value(name),
       icon = Value(icon),
       colorToken = Value(colorToken),
       kind = Value(kind);
  static Insertable<Group> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? colorToken,
    Expression<String>? kind,
    Expression<int>? startsAt,
    Expression<int>? endsAt,
    Expression<bool>? autoTagActive,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorToken != null) 'color_token': colorToken,
      if (kind != null) 'kind': kind,
      if (startsAt != null) 'starts_at': startsAt,
      if (endsAt != null) 'ends_at': endsAt,
      if (autoTagActive != null) 'auto_tag_active': autoTagActive,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  GroupsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? colorToken,
    Value<GroupKind>? kind,
    Value<int?>? startsAt,
    Value<int?>? endsAt,
    Value<bool>? autoTagActive,
    Value<bool>? isArchived,
    Value<int>? sortOrder,
  }) {
    return GroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorToken: colorToken ?? this.colorToken,
      kind: kind ?? this.kind,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      autoTagActive: autoTagActive ?? this.autoTagActive,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $GroupsTable.$converterkind.toSql(kind.value),
      );
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<int>(startsAt.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<int>(endsAt.value);
    }
    if (autoTagActive.present) {
      map['auto_tag_active'] = Variable<bool>(autoTagActive.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('kind: $kind, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('autoTagActive: $autoTagActive, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $GroupCategoriesTable extends GroupCategories
    with TableInfo<$GroupCategoriesTable, GroupCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<int> groupId = GeneratedColumn<int>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [groupId, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'group_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {groupId, categoryId};
  @override
  GroupCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupCategory(
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}group_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
    );
  }

  @override
  $GroupCategoriesTable createAlias(String alias) {
    return $GroupCategoriesTable(attachedDatabase, alias);
  }
}

class GroupCategory extends DataClass implements Insertable<GroupCategory> {
  final int groupId;
  final int categoryId;
  const GroupCategory({required this.groupId, required this.categoryId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_id'] = Variable<int>(groupId);
    map['category_id'] = Variable<int>(categoryId);
    return map;
  }

  GroupCategoriesCompanion toCompanion(bool nullToAbsent) {
    return GroupCategoriesCompanion(
      groupId: Value(groupId),
      categoryId: Value(categoryId),
    );
  }

  factory GroupCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupCategory(
      groupId: serializer.fromJson<int>(json['groupId']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupId': serializer.toJson<int>(groupId),
      'categoryId': serializer.toJson<int>(categoryId),
    };
  }

  GroupCategory copyWith({int? groupId, int? categoryId}) => GroupCategory(
    groupId: groupId ?? this.groupId,
    categoryId: categoryId ?? this.categoryId,
  );
  GroupCategory copyWithCompanion(GroupCategoriesCompanion data) {
    return GroupCategory(
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupCategory(')
          ..write('groupId: $groupId, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupId, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupCategory &&
          other.groupId == this.groupId &&
          other.categoryId == this.categoryId);
}

class GroupCategoriesCompanion extends UpdateCompanion<GroupCategory> {
  final Value<int> groupId;
  final Value<int> categoryId;
  final Value<int> rowid;
  const GroupCategoriesCompanion({
    this.groupId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupCategoriesCompanion.insert({
    required int groupId,
    required int categoryId,
    this.rowid = const Value.absent(),
  }) : groupId = Value(groupId),
       categoryId = Value(categoryId);
  static Insertable<GroupCategory> custom({
    Expression<int>? groupId,
    Expression<int>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (groupId != null) 'group_id': groupId,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupCategoriesCompanion copyWith({
    Value<int>? groupId,
    Value<int>? categoryId,
    Value<int>? rowid,
  }) {
    return GroupCategoriesCompanion(
      groupId: groupId ?? this.groupId,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupId.present) {
      map['group_id'] = Variable<int>(groupId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupCategoriesCompanion(')
          ..write('groupId: $groupId, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroupOverridesTable extends GroupOverrides
    with TableInfo<$GroupOverridesTable, GroupOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<int> groupId = GeneratedColumn<int>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id)',
    ),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<GroupOverrideMode, String> mode =
      GeneratedColumn<String>(
        'mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GroupOverrideMode>($GroupOverridesTable.$convertermode);
  @override
  List<GeneratedColumn> get $columns => [groupId, transactionId, mode];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'group_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupOverride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {groupId, transactionId};
  @override
  GroupOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupOverride(
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}group_id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      )!,
      mode: $GroupOverridesTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}mode'],
        )!,
      ),
    );
  }

  @override
  $GroupOverridesTable createAlias(String alias) {
    return $GroupOverridesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GroupOverrideMode, String, String> $convertermode =
      const EnumNameConverter<GroupOverrideMode>(GroupOverrideMode.values);
}

class GroupOverride extends DataClass implements Insertable<GroupOverride> {
  final int groupId;
  final int transactionId;
  final GroupOverrideMode mode;
  const GroupOverride({
    required this.groupId,
    required this.transactionId,
    required this.mode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_id'] = Variable<int>(groupId);
    map['transaction_id'] = Variable<int>(transactionId);
    {
      map['mode'] = Variable<String>(
        $GroupOverridesTable.$convertermode.toSql(mode),
      );
    }
    return map;
  }

  GroupOverridesCompanion toCompanion(bool nullToAbsent) {
    return GroupOverridesCompanion(
      groupId: Value(groupId),
      transactionId: Value(transactionId),
      mode: Value(mode),
    );
  }

  factory GroupOverride.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupOverride(
      groupId: serializer.fromJson<int>(json['groupId']),
      transactionId: serializer.fromJson<int>(json['transactionId']),
      mode: $GroupOverridesTable.$convertermode.fromJson(
        serializer.fromJson<String>(json['mode']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupId': serializer.toJson<int>(groupId),
      'transactionId': serializer.toJson<int>(transactionId),
      'mode': serializer.toJson<String>(
        $GroupOverridesTable.$convertermode.toJson(mode),
      ),
    };
  }

  GroupOverride copyWith({
    int? groupId,
    int? transactionId,
    GroupOverrideMode? mode,
  }) => GroupOverride(
    groupId: groupId ?? this.groupId,
    transactionId: transactionId ?? this.transactionId,
    mode: mode ?? this.mode,
  );
  GroupOverride copyWithCompanion(GroupOverridesCompanion data) {
    return GroupOverride(
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      mode: data.mode.present ? data.mode.value : this.mode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupOverride(')
          ..write('groupId: $groupId, ')
          ..write('transactionId: $transactionId, ')
          ..write('mode: $mode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupId, transactionId, mode);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupOverride &&
          other.groupId == this.groupId &&
          other.transactionId == this.transactionId &&
          other.mode == this.mode);
}

class GroupOverridesCompanion extends UpdateCompanion<GroupOverride> {
  final Value<int> groupId;
  final Value<int> transactionId;
  final Value<GroupOverrideMode> mode;
  final Value<int> rowid;
  const GroupOverridesCompanion({
    this.groupId = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.mode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupOverridesCompanion.insert({
    required int groupId,
    required int transactionId,
    required GroupOverrideMode mode,
    this.rowid = const Value.absent(),
  }) : groupId = Value(groupId),
       transactionId = Value(transactionId),
       mode = Value(mode);
  static Insertable<GroupOverride> custom({
    Expression<int>? groupId,
    Expression<int>? transactionId,
    Expression<String>? mode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (groupId != null) 'group_id': groupId,
      if (transactionId != null) 'transaction_id': transactionId,
      if (mode != null) 'mode': mode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupOverridesCompanion copyWith({
    Value<int>? groupId,
    Value<int>? transactionId,
    Value<GroupOverrideMode>? mode,
    Value<int>? rowid,
  }) {
    return GroupOverridesCompanion(
      groupId: groupId ?? this.groupId,
      transactionId: transactionId ?? this.transactionId,
      mode: mode ?? this.mode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupId.present) {
      map['group_id'] = Variable<int>(groupId.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(
        $GroupOverridesTable.$convertermode.toSql(mode.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupOverridesCompanion(')
          ..write('groupId: $groupId, ')
          ..write('transactionId: $transactionId, ')
          ..write('mode: $mode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FundsTable extends Funds with TableInfo<$FundsTable, Fund> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FundsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorTokenMeta = const VerificationMeta(
    'colorToken',
  );
  @override
  late final GeneratedColumn<String> colorToken = GeneratedColumn<String>(
    'color_token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetPaiseMeta = const VerificationMeta(
    'targetPaise',
  );
  @override
  late final GeneratedColumn<int> targetPaise = GeneratedColumn<int>(
    'target_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetDateMeta = const VerificationMeta(
    'targetDate',
  );
  @override
  late final GeneratedColumn<int> targetDate = GeneratedColumn<int>(
    'target_date',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkedGroupIdMeta = const VerificationMeta(
    'linkedGroupId',
  );
  @override
  late final GeneratedColumn<int> linkedGroupId = GeneratedColumn<int>(
    'linked_group_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SpendMode, String> spendMode =
      GeneratedColumn<String>(
        'spend_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(SpendMode.ask.name),
      ).withConverter<SpendMode>($FundsTable.$converterspendMode);
  static const VerificationMeta _linkedAtMeta = const VerificationMeta(
    'linkedAt',
  );
  @override
  late final GeneratedColumn<int> linkedAt = GeneratedColumn<int>(
    'linked_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    colorToken,
    targetPaise,
    targetDate,
    linkedGroupId,
    spendMode,
    linkedAt,
    isArchived,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'funds';
  @override
  VerificationContext validateIntegrity(
    Insertable<Fund> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color_token')) {
      context.handle(
        _colorTokenMeta,
        colorToken.isAcceptableOrUnknown(data['color_token']!, _colorTokenMeta),
      );
    } else if (isInserting) {
      context.missing(_colorTokenMeta);
    }
    if (data.containsKey('target_paise')) {
      context.handle(
        _targetPaiseMeta,
        targetPaise.isAcceptableOrUnknown(
          data['target_paise']!,
          _targetPaiseMeta,
        ),
      );
    }
    if (data.containsKey('target_date')) {
      context.handle(
        _targetDateMeta,
        targetDate.isAcceptableOrUnknown(data['target_date']!, _targetDateMeta),
      );
    }
    if (data.containsKey('linked_group_id')) {
      context.handle(
        _linkedGroupIdMeta,
        linkedGroupId.isAcceptableOrUnknown(
          data['linked_group_id']!,
          _linkedGroupIdMeta,
        ),
      );
    }
    if (data.containsKey('linked_at')) {
      context.handle(
        _linkedAtMeta,
        linkedAt.isAcceptableOrUnknown(data['linked_at']!, _linkedAtMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Fund map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Fund(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colorToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_token'],
      )!,
      targetPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_paise'],
      ),
      targetDate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_date'],
      ),
      linkedGroupId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}linked_group_id'],
      ),
      spendMode: $FundsTable.$converterspendMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}spend_mode'],
        )!,
      ),
      linkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}linked_at'],
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $FundsTable createAlias(String alias) {
    return $FundsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SpendMode, String, String> $converterspendMode =
      const EnumNameConverter<SpendMode>(SpendMode.values);
}

class Fund extends DataClass implements Insertable<Fund> {
  final int id;
  final String name;
  final String icon;
  final String colorToken;
  final int? targetPaise;
  final int? targetDate;
  final int? linkedGroupId;
  final SpendMode spendMode;

  /// Since when [linkedGroupId]'s payments may be paid from this fund (v8).
  final int? linkedAt;
  final bool isArchived;
  final int sortOrder;
  const Fund({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorToken,
    this.targetPaise,
    this.targetDate,
    this.linkedGroupId,
    required this.spendMode,
    this.linkedAt,
    required this.isArchived,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color_token'] = Variable<String>(colorToken);
    if (!nullToAbsent || targetPaise != null) {
      map['target_paise'] = Variable<int>(targetPaise);
    }
    if (!nullToAbsent || targetDate != null) {
      map['target_date'] = Variable<int>(targetDate);
    }
    if (!nullToAbsent || linkedGroupId != null) {
      map['linked_group_id'] = Variable<int>(linkedGroupId);
    }
    {
      map['spend_mode'] = Variable<String>(
        $FundsTable.$converterspendMode.toSql(spendMode),
      );
    }
    if (!nullToAbsent || linkedAt != null) {
      map['linked_at'] = Variable<int>(linkedAt);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  FundsCompanion toCompanion(bool nullToAbsent) {
    return FundsCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      colorToken: Value(colorToken),
      targetPaise: targetPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(targetPaise),
      targetDate: targetDate == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDate),
      linkedGroupId: linkedGroupId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedGroupId),
      spendMode: Value(spendMode),
      linkedAt: linkedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedAt),
      isArchived: Value(isArchived),
      sortOrder: Value(sortOrder),
    );
  }

  factory Fund.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Fund(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      colorToken: serializer.fromJson<String>(json['colorToken']),
      targetPaise: serializer.fromJson<int?>(json['targetPaise']),
      targetDate: serializer.fromJson<int?>(json['targetDate']),
      linkedGroupId: serializer.fromJson<int?>(json['linkedGroupId']),
      spendMode: $FundsTable.$converterspendMode.fromJson(
        serializer.fromJson<String>(json['spendMode']),
      ),
      linkedAt: serializer.fromJson<int?>(json['linkedAt']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'colorToken': serializer.toJson<String>(colorToken),
      'targetPaise': serializer.toJson<int?>(targetPaise),
      'targetDate': serializer.toJson<int?>(targetDate),
      'linkedGroupId': serializer.toJson<int?>(linkedGroupId),
      'spendMode': serializer.toJson<String>(
        $FundsTable.$converterspendMode.toJson(spendMode),
      ),
      'linkedAt': serializer.toJson<int?>(linkedAt),
      'isArchived': serializer.toJson<bool>(isArchived),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Fund copyWith({
    int? id,
    String? name,
    String? icon,
    String? colorToken,
    Value<int?> targetPaise = const Value.absent(),
    Value<int?> targetDate = const Value.absent(),
    Value<int?> linkedGroupId = const Value.absent(),
    SpendMode? spendMode,
    Value<int?> linkedAt = const Value.absent(),
    bool? isArchived,
    int? sortOrder,
  }) => Fund(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    colorToken: colorToken ?? this.colorToken,
    targetPaise: targetPaise.present ? targetPaise.value : this.targetPaise,
    targetDate: targetDate.present ? targetDate.value : this.targetDate,
    linkedGroupId: linkedGroupId.present
        ? linkedGroupId.value
        : this.linkedGroupId,
    spendMode: spendMode ?? this.spendMode,
    linkedAt: linkedAt.present ? linkedAt.value : this.linkedAt,
    isArchived: isArchived ?? this.isArchived,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Fund copyWithCompanion(FundsCompanion data) {
    return Fund(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      colorToken: data.colorToken.present
          ? data.colorToken.value
          : this.colorToken,
      targetPaise: data.targetPaise.present
          ? data.targetPaise.value
          : this.targetPaise,
      targetDate: data.targetDate.present
          ? data.targetDate.value
          : this.targetDate,
      linkedGroupId: data.linkedGroupId.present
          ? data.linkedGroupId.value
          : this.linkedGroupId,
      spendMode: data.spendMode.present ? data.spendMode.value : this.spendMode,
      linkedAt: data.linkedAt.present ? data.linkedAt.value : this.linkedAt,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Fund(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('targetPaise: $targetPaise, ')
          ..write('targetDate: $targetDate, ')
          ..write('linkedGroupId: $linkedGroupId, ')
          ..write('spendMode: $spendMode, ')
          ..write('linkedAt: $linkedAt, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    colorToken,
    targetPaise,
    targetDate,
    linkedGroupId,
    spendMode,
    linkedAt,
    isArchived,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Fund &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.colorToken == this.colorToken &&
          other.targetPaise == this.targetPaise &&
          other.targetDate == this.targetDate &&
          other.linkedGroupId == this.linkedGroupId &&
          other.spendMode == this.spendMode &&
          other.linkedAt == this.linkedAt &&
          other.isArchived == this.isArchived &&
          other.sortOrder == this.sortOrder);
}

class FundsCompanion extends UpdateCompanion<Fund> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> colorToken;
  final Value<int?> targetPaise;
  final Value<int?> targetDate;
  final Value<int?> linkedGroupId;
  final Value<SpendMode> spendMode;
  final Value<int?> linkedAt;
  final Value<bool> isArchived;
  final Value<int> sortOrder;
  const FundsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.colorToken = const Value.absent(),
    this.targetPaise = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.linkedGroupId = const Value.absent(),
    this.spendMode = const Value.absent(),
    this.linkedAt = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  FundsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String icon,
    required String colorToken,
    this.targetPaise = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.linkedGroupId = const Value.absent(),
    this.spendMode = const Value.absent(),
    this.linkedAt = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : name = Value(name),
       icon = Value(icon),
       colorToken = Value(colorToken);
  static Insertable<Fund> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? colorToken,
    Expression<int>? targetPaise,
    Expression<int>? targetDate,
    Expression<int>? linkedGroupId,
    Expression<String>? spendMode,
    Expression<int>? linkedAt,
    Expression<bool>? isArchived,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (colorToken != null) 'color_token': colorToken,
      if (targetPaise != null) 'target_paise': targetPaise,
      if (targetDate != null) 'target_date': targetDate,
      if (linkedGroupId != null) 'linked_group_id': linkedGroupId,
      if (spendMode != null) 'spend_mode': spendMode,
      if (linkedAt != null) 'linked_at': linkedAt,
      if (isArchived != null) 'is_archived': isArchived,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  FundsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? colorToken,
    Value<int?>? targetPaise,
    Value<int?>? targetDate,
    Value<int?>? linkedGroupId,
    Value<SpendMode>? spendMode,
    Value<int?>? linkedAt,
    Value<bool>? isArchived,
    Value<int>? sortOrder,
  }) {
    return FundsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      colorToken: colorToken ?? this.colorToken,
      targetPaise: targetPaise ?? this.targetPaise,
      targetDate: targetDate ?? this.targetDate,
      linkedGroupId: linkedGroupId ?? this.linkedGroupId,
      spendMode: spendMode ?? this.spendMode,
      linkedAt: linkedAt ?? this.linkedAt,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colorToken.present) {
      map['color_token'] = Variable<String>(colorToken.value);
    }
    if (targetPaise.present) {
      map['target_paise'] = Variable<int>(targetPaise.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<int>(targetDate.value);
    }
    if (linkedGroupId.present) {
      map['linked_group_id'] = Variable<int>(linkedGroupId.value);
    }
    if (spendMode.present) {
      map['spend_mode'] = Variable<String>(
        $FundsTable.$converterspendMode.toSql(spendMode.value),
      );
    }
    if (linkedAt.present) {
      map['linked_at'] = Variable<int>(linkedAt.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FundsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('colorToken: $colorToken, ')
          ..write('targetPaise: $targetPaise, ')
          ..write('targetDate: $targetDate, ')
          ..write('linkedGroupId: $linkedGroupId, ')
          ..write('spendMode: $spendMode, ')
          ..write('linkedAt: $linkedAt, ')
          ..write('isArchived: $isArchived, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $FundEntriesTable extends FundEntries
    with TableInfo<$FundEntriesTable, FundEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FundEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _fundIdMeta = const VerificationMeta('fundId');
  @override
  late final GeneratedColumn<int> fundId = GeneratedColumn<int>(
    'fund_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES funds (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<FundEntryType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FundEntryType>($FundEntriesTable.$convertertype);
  static const VerificationMeta _amountPaiseMeta = const VerificationMeta(
    'amountPaise',
  );
  @override
  late final GeneratedColumn<int> amountPaise = GeneratedColumn<int>(
    'amount_paise',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<int> transactionId = GeneratedColumn<int>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES transactions (id)',
    ),
  );
  static const VerificationMeta _counterpartFundIdMeta = const VerificationMeta(
    'counterpartFundId',
  );
  @override
  late final GeneratedColumn<int> counterpartFundId = GeneratedColumn<int>(
    'counterpart_fund_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES funds (id)',
    ),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fundId,
    type,
    amountPaise,
    occurredAt,
    transactionId,
    counterpartFundId,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fund_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<FundEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('fund_id')) {
      context.handle(
        _fundIdMeta,
        fundId.isAcceptableOrUnknown(data['fund_id']!, _fundIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fundIdMeta);
    }
    if (data.containsKey('amount_paise')) {
      context.handle(
        _amountPaiseMeta,
        amountPaise.isAcceptableOrUnknown(
          data['amount_paise']!,
          _amountPaiseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaiseMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    if (data.containsKey('counterpart_fund_id')) {
      context.handle(
        _counterpartFundIdMeta,
        counterpartFundId.isAcceptableOrUnknown(
          data['counterpart_fund_id']!,
          _counterpartFundIdMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FundEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FundEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      fundId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fund_id'],
      )!,
      type: $FundEntriesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      amountPaise: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paise'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}transaction_id'],
      ),
      counterpartFundId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counterpart_fund_id'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $FundEntriesTable createAlias(String alias) {
    return $FundEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FundEntryType, String, String> $convertertype =
      const EnumNameConverter<FundEntryType>(FundEntryType.values);
}

class FundEntry extends DataClass implements Insertable<FundEntry> {
  final int id;
  final int fundId;
  final FundEntryType type;

  /// Always positive; the [type] says which way it moves.
  final int amountPaise;
  final int occurredAt;
  final int? transactionId;
  final int? counterpartFundId;
  final String note;
  final int createdAt;
  const FundEntry({
    required this.id,
    required this.fundId,
    required this.type,
    required this.amountPaise,
    required this.occurredAt,
    this.transactionId,
    this.counterpartFundId,
    required this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['fund_id'] = Variable<int>(fundId);
    {
      map['type'] = Variable<String>(
        $FundEntriesTable.$convertertype.toSql(type),
      );
    }
    map['amount_paise'] = Variable<int>(amountPaise);
    map['occurred_at'] = Variable<int>(occurredAt);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<int>(transactionId);
    }
    if (!nullToAbsent || counterpartFundId != null) {
      map['counterpart_fund_id'] = Variable<int>(counterpartFundId);
    }
    map['note'] = Variable<String>(note);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  FundEntriesCompanion toCompanion(bool nullToAbsent) {
    return FundEntriesCompanion(
      id: Value(id),
      fundId: Value(fundId),
      type: Value(type),
      amountPaise: Value(amountPaise),
      occurredAt: Value(occurredAt),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      counterpartFundId: counterpartFundId == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartFundId),
      note: Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory FundEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FundEntry(
      id: serializer.fromJson<int>(json['id']),
      fundId: serializer.fromJson<int>(json['fundId']),
      type: $FundEntriesTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      amountPaise: serializer.fromJson<int>(json['amountPaise']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      transactionId: serializer.fromJson<int?>(json['transactionId']),
      counterpartFundId: serializer.fromJson<int?>(json['counterpartFundId']),
      note: serializer.fromJson<String>(json['note']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'fundId': serializer.toJson<int>(fundId),
      'type': serializer.toJson<String>(
        $FundEntriesTable.$convertertype.toJson(type),
      ),
      'amountPaise': serializer.toJson<int>(amountPaise),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'transactionId': serializer.toJson<int?>(transactionId),
      'counterpartFundId': serializer.toJson<int?>(counterpartFundId),
      'note': serializer.toJson<String>(note),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  FundEntry copyWith({
    int? id,
    int? fundId,
    FundEntryType? type,
    int? amountPaise,
    int? occurredAt,
    Value<int?> transactionId = const Value.absent(),
    Value<int?> counterpartFundId = const Value.absent(),
    String? note,
    int? createdAt,
  }) => FundEntry(
    id: id ?? this.id,
    fundId: fundId ?? this.fundId,
    type: type ?? this.type,
    amountPaise: amountPaise ?? this.amountPaise,
    occurredAt: occurredAt ?? this.occurredAt,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
    counterpartFundId: counterpartFundId.present
        ? counterpartFundId.value
        : this.counterpartFundId,
    note: note ?? this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  FundEntry copyWithCompanion(FundEntriesCompanion data) {
    return FundEntry(
      id: data.id.present ? data.id.value : this.id,
      fundId: data.fundId.present ? data.fundId.value : this.fundId,
      type: data.type.present ? data.type.value : this.type,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      counterpartFundId: data.counterpartFundId.present
          ? data.counterpartFundId.value
          : this.counterpartFundId,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FundEntry(')
          ..write('id: $id, ')
          ..write('fundId: $fundId, ')
          ..write('type: $type, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('counterpartFundId: $counterpartFundId, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    fundId,
    type,
    amountPaise,
    occurredAt,
    transactionId,
    counterpartFundId,
    note,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FundEntry &&
          other.id == this.id &&
          other.fundId == this.fundId &&
          other.type == this.type &&
          other.amountPaise == this.amountPaise &&
          other.occurredAt == this.occurredAt &&
          other.transactionId == this.transactionId &&
          other.counterpartFundId == this.counterpartFundId &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class FundEntriesCompanion extends UpdateCompanion<FundEntry> {
  final Value<int> id;
  final Value<int> fundId;
  final Value<FundEntryType> type;
  final Value<int> amountPaise;
  final Value<int> occurredAt;
  final Value<int?> transactionId;
  final Value<int?> counterpartFundId;
  final Value<String> note;
  final Value<int> createdAt;
  const FundEntriesCompanion({
    this.id = const Value.absent(),
    this.fundId = const Value.absent(),
    this.type = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.counterpartFundId = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  FundEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int fundId,
    required FundEntryType type,
    required int amountPaise,
    required int occurredAt,
    this.transactionId = const Value.absent(),
    this.counterpartFundId = const Value.absent(),
    this.note = const Value.absent(),
    required int createdAt,
  }) : fundId = Value(fundId),
       type = Value(type),
       amountPaise = Value(amountPaise),
       occurredAt = Value(occurredAt),
       createdAt = Value(createdAt);
  static Insertable<FundEntry> custom({
    Expression<int>? id,
    Expression<int>? fundId,
    Expression<String>? type,
    Expression<int>? amountPaise,
    Expression<int>? occurredAt,
    Expression<int>? transactionId,
    Expression<int>? counterpartFundId,
    Expression<String>? note,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fundId != null) 'fund_id': fundId,
      if (type != null) 'type': type,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (transactionId != null) 'transaction_id': transactionId,
      if (counterpartFundId != null) 'counterpart_fund_id': counterpartFundId,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  FundEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? fundId,
    Value<FundEntryType>? type,
    Value<int>? amountPaise,
    Value<int>? occurredAt,
    Value<int?>? transactionId,
    Value<int?>? counterpartFundId,
    Value<String>? note,
    Value<int>? createdAt,
  }) {
    return FundEntriesCompanion(
      id: id ?? this.id,
      fundId: fundId ?? this.fundId,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      occurredAt: occurredAt ?? this.occurredAt,
      transactionId: transactionId ?? this.transactionId,
      counterpartFundId: counterpartFundId ?? this.counterpartFundId,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (fundId.present) {
      map['fund_id'] = Variable<int>(fundId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $FundEntriesTable.$convertertype.toSql(type.value),
      );
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(amountPaise.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<int>(transactionId.value);
    }
    if (counterpartFundId.present) {
      map['counterpart_fund_id'] = Variable<int>(counterpartFundId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FundEntriesCompanion(')
          ..write('id: $id, ')
          ..write('fundId: $fundId, ')
          ..write('type: $type, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('counterpartFundId: $counterpartFundId, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateData> instance, {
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
  SyncStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateData(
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
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateData extends DataClass implements Insertable<SyncStateData> {
  final String key;
  final String value;
  const SyncStateData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(key: Value(key), value: Value(value));
  }

  factory SyncStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateData(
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

  SyncStateData copyWith({String? key, String? value}) =>
      SyncStateData(key: key ?? this.key, value: value ?? this.value);
  SyncStateData copyWithCompanion(SyncStateCompanion data) {
    return SyncStateData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateData(')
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
      (other is SyncStateData &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SyncStateData> custom({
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

  SyncStateCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SyncStateCompanion(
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
    return (StringBuffer('SyncStateCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$PhoebeDatabase extends GeneratedDatabase {
  _$PhoebeDatabase(QueryExecutor e) : super(e);
  $PhoebeDatabaseManager get managers => $PhoebeDatabaseManager(this);
  late final $CreditLinesTable creditLines = $CreditLinesTable(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $AccountCardsTable accountCards = $AccountCardsTable(this);
  late final $RawEventsTable rawEvents = $RawEventsTable(this);
  late final $OwedMarksTable owedMarks = $OwedMarksTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $MerchantsTable merchants = $MerchantsTable(this);
  late final $MerchantRulesTable merchantRules = $MerchantRulesTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TransactionSourcesTable transactionSources =
      $TransactionSourcesTable(this);
  late final $TransferLinksTable transferLinks = $TransferLinksTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $GroupsTable groups = $GroupsTable(this);
  late final $GroupCategoriesTable groupCategories = $GroupCategoriesTable(
    this,
  );
  late final $GroupOverridesTable groupOverrides = $GroupOverridesTable(this);
  late final $FundsTable funds = $FundsTable(this);
  late final $FundEntriesTable fundEntries = $FundEntriesTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    creditLines,
    accounts,
    accountCards,
    rawEvents,
    owedMarks,
    categories,
    merchants,
    merchantRules,
    transactions,
    transactionSources,
    transferLinks,
    budgets,
    groups,
    groupCategories,
    groupOverrides,
    funds,
    fundEntries,
    syncState,
  ];
}

typedef $$CreditLinesTableCreateCompanionBuilder =
    CreditLinesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> institution,
      Value<int?> limitPaise,
      Value<int?> limitAt,
      Value<int?> statementDay,
      Value<int?> dueDay,
      required int createdAt,
    });
typedef $$CreditLinesTableUpdateCompanionBuilder =
    CreditLinesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> institution,
      Value<int?> limitPaise,
      Value<int?> limitAt,
      Value<int?> statementDay,
      Value<int?> dueDay,
      Value<int> createdAt,
    });

final class $$CreditLinesTableReferences
    extends BaseReferences<_$PhoebeDatabase, $CreditLinesTable, CreditLine> {
  $$CreditLinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AccountsTable, List<Account>> _accountsRefsTable(
    _$PhoebeDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.accounts,
    aliasName: 'credit_lines__id__accounts__credit_line_id',
  );

  $$AccountsTableProcessedTableManager get accountsRefs {
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.creditLineId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_accountsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CreditLinesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $CreditLinesTable> {
  $$CreditLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get limitPaise => $composableBuilder(
    column: $table.limitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get limitAt => $composableBuilder(
    column: $table.limitAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> accountsRefs(
    Expression<bool> Function($$AccountsTableFilterComposer f) f,
  ) {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.creditLineId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CreditLinesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $CreditLinesTable> {
  $$CreditLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get limitPaise => $composableBuilder(
    column: $table.limitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get limitAt => $composableBuilder(
    column: $table.limitAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CreditLinesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $CreditLinesTable> {
  $$CreditLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => column,
  );

  GeneratedColumn<int> get limitPaise => $composableBuilder(
    column: $table.limitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get limitAt =>
      $composableBuilder(column: $table.limitAt, builder: (column) => column);

  GeneratedColumn<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> accountsRefs<T extends Object>(
    Expression<T> Function($$AccountsTableAnnotationComposer a) f,
  ) {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.creditLineId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CreditLinesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $CreditLinesTable,
          CreditLine,
          $$CreditLinesTableFilterComposer,
          $$CreditLinesTableOrderingComposer,
          $$CreditLinesTableAnnotationComposer,
          $$CreditLinesTableCreateCompanionBuilder,
          $$CreditLinesTableUpdateCompanionBuilder,
          (CreditLine, $$CreditLinesTableReferences),
          CreditLine,
          PrefetchHooks Function({bool accountsRefs})
        > {
  $$CreditLinesTableTableManager(_$PhoebeDatabase db, $CreditLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CreditLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CreditLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CreditLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> institution = const Value.absent(),
                Value<int?> limitPaise = const Value.absent(),
                Value<int?> limitAt = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => CreditLinesCompanion(
                id: id,
                name: name,
                institution: institution,
                limitPaise: limitPaise,
                limitAt: limitAt,
                statementDay: statementDay,
                dueDay: dueDay,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> institution = const Value.absent(),
                Value<int?> limitPaise = const Value.absent(),
                Value<int?> limitAt = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                required int createdAt,
              }) => CreditLinesCompanion.insert(
                id: id,
                name: name,
                institution: institution,
                limitPaise: limitPaise,
                limitAt: limitAt,
                statementDay: statementDay,
                dueDay: dueDay,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CreditLinesTable, CreditLine>(table),
                  $$CreditLinesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (accountsRefs) db.accounts],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (accountsRefs)
                    await $_getPrefetchedDataByColumns<
                      CreditLine,
                      $CreditLinesTable,
                      Account,
                      $AccountsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CreditLinesTableReferences
                          ._accountsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CreditLinesTableReferences(
                            db,
                            table,
                            p0,
                          ).accountsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'credit_line_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CreditLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $CreditLinesTable,
      CreditLine,
      $$CreditLinesTableFilterComposer,
      $$CreditLinesTableOrderingComposer,
      $$CreditLinesTableAnnotationComposer,
      $$CreditLinesTableCreateCompanionBuilder,
      $$CreditLinesTableUpdateCompanionBuilder,
      (CreditLine, $$CreditLinesTableReferences),
      CreditLine,
      PrefetchHooks Function({bool accountsRefs})
    >;
typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  Value<int> id,
  required String name,
  required AccountType type,
  Value<String> institution,
  Value<String?> last4,
  Value<int> openingBalancePaise,
  Value<int> reservePaise,
  Value<int?> creditLimitPaise,
  Value<int?> limitAt,
  Value<int?> statementDay,
  Value<int?> dueDay,
  Value<int?> creditLineId,
  Value<CardNetwork?> network,
  Value<bool> isArchived,
  Value<int> sortOrder,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<AccountType> type,
  Value<String> institution,
  Value<String?> last4,
  Value<int> openingBalancePaise,
  Value<int> reservePaise,
  Value<int?> creditLimitPaise,
  Value<int?> limitAt,
  Value<int?> statementDay,
  Value<int?> dueDay,
  Value<int?> creditLineId,
  Value<CardNetwork?> network,
  Value<bool> isArchived,
  Value<int> sortOrder,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $AccountsTable, Account> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CreditLinesTable _creditLineIdTable(_$PhoebeDatabase db) =>
      db.creditLines.createAlias('accounts__credit_line_id__credit_lines__id');

  $$CreditLinesTableProcessedTableManager? get creditLineId {
    final $_column = $_itemColumn<int>('credit_line_id');
    if ($_column == null) return null;
    final manager = $$CreditLinesTableTableManager(
      $_db,
      $_db.creditLines,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_creditLineIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$AccountCardsTable, List<LinkedCard>>
  _accountCardsRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.accountCards,
    aliasName: 'accounts__id__account_cards__account_id',
  );

  $$AccountCardsTableProcessedTableManager get accountCardsRefs {
    final manager = $$AccountCardsTableTableManager(
      $_db,
      $_db.accountCards,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_accountCardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OwedMarksTable, List<OwedMarkRow>>
  _owedMarksRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.owedMarks,
    aliasName: 'accounts__id__owed_marks__account_id',
  );

  $$OwedMarksTableProcessedTableManager get owedMarksRefs {
    final manager = $$OwedMarksTableTableManager(
      $_db,
      $_db.owedMarks,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_owedMarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Txn>>
  _transactionsRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'accounts__id__transactions__account_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AccountType, AccountType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openingBalancePaise => $composableBuilder(
    column: $table.openingBalancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reservePaise => $composableBuilder(
    column: $table.reservePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditLimitPaise => $composableBuilder(
    column: $table.creditLimitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get limitAt => $composableBuilder(
    column: $table.limitAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CardNetwork?, CardNetwork, String>
  get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$CreditLinesTableFilterComposer get creditLineId {
    final $$CreditLinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.creditLineId,
      referencedTable: $db.creditLines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CreditLinesTableFilterComposer(
            $db: $db,
            $table: $db.creditLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> accountCardsRefs(
    Expression<bool> Function($$AccountCardsTableFilterComposer f) f,
  ) {
    final $$AccountCardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountCards,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountCardsTableFilterComposer(
            $db: $db,
            $table: $db.accountCards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> owedMarksRefs(
    Expression<bool> Function($$OwedMarksTableFilterComposer f) f,
  ) {
    final $$OwedMarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.owedMarks,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OwedMarksTableFilterComposer(
            $db: $db,
            $table: $db.owedMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openingBalancePaise => $composableBuilder(
    column: $table.openingBalancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reservePaise => $composableBuilder(
    column: $table.reservePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditLimitPaise => $composableBuilder(
    column: $table.creditLimitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get limitAt => $composableBuilder(
    column: $table.limitAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get network => $composableBuilder(
    column: $table.network,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$CreditLinesTableOrderingComposer get creditLineId {
    final $$CreditLinesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.creditLineId,
      referencedTable: $db.creditLines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CreditLinesTableOrderingComposer(
            $db: $db,
            $table: $db.creditLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AccountType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get institution => $composableBuilder(
    column: $table.institution,
    builder: (column) => column,
  );

  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  GeneratedColumn<int> get openingBalancePaise => $composableBuilder(
    column: $table.openingBalancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reservePaise => $composableBuilder(
    column: $table.reservePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditLimitPaise => $composableBuilder(
    column: $table.creditLimitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get limitAt =>
      $composableBuilder(column: $table.limitAt, builder: (column) => column);

  GeneratedColumn<int> get statementDay => $composableBuilder(
    column: $table.statementDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CardNetwork?, String> get network =>
      $composableBuilder(column: $table.network, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$CreditLinesTableAnnotationComposer get creditLineId {
    final $$CreditLinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.creditLineId,
      referencedTable: $db.creditLines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CreditLinesTableAnnotationComposer(
            $db: $db,
            $table: $db.creditLines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> accountCardsRefs<T extends Object>(
    Expression<T> Function($$AccountCardsTableAnnotationComposer a) f,
  ) {
    final $$AccountCardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.accountCards,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountCardsTableAnnotationComposer(
            $db: $db,
            $table: $db.accountCards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> owedMarksRefs<T extends Object>(
    Expression<T> Function($$OwedMarksTableAnnotationComposer a) f,
  ) {
    final $$OwedMarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.owedMarks,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OwedMarksTableAnnotationComposer(
            $db: $db,
            $table: $db.owedMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, $$AccountsTableReferences),
          Account,
          PrefetchHooks Function({
            bool creditLineId,
            bool accountCardsRefs,
            bool owedMarksRefs,
            bool transactionsRefs,
          })
        > {
  $$AccountsTableTableManager(_$PhoebeDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<AccountType> type = const Value.absent(),
                Value<String> institution = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<int> openingBalancePaise = const Value.absent(),
                Value<int> reservePaise = const Value.absent(),
                Value<int?> creditLimitPaise = const Value.absent(),
                Value<int?> limitAt = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<int?> creditLineId = const Value.absent(),
                Value<CardNetwork?> network = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                type: type,
                institution: institution,
                last4: last4,
                openingBalancePaise: openingBalancePaise,
                reservePaise: reservePaise,
                creditLimitPaise: creditLimitPaise,
                limitAt: limitAt,
                statementDay: statementDay,
                dueDay: dueDay,
                creditLineId: creditLineId,
                network: network,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required AccountType type,
                Value<String> institution = const Value.absent(),
                Value<String?> last4 = const Value.absent(),
                Value<int> openingBalancePaise = const Value.absent(),
                Value<int> reservePaise = const Value.absent(),
                Value<int?> creditLimitPaise = const Value.absent(),
                Value<int?> limitAt = const Value.absent(),
                Value<int?> statementDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<int?> creditLineId = const Value.absent(),
                Value<CardNetwork?> network = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                type: type,
                institution: institution,
                last4: last4,
                openingBalancePaise: openingBalancePaise,
                reservePaise: reservePaise,
                creditLimitPaise: creditLimitPaise,
                limitAt: limitAt,
                statementDay: statementDay,
                dueDay: dueDay,
                creditLineId: creditLineId,
                network: network,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, Account>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                creditLineId = false,
                accountCardsRefs = false,
                owedMarksRefs = false,
                transactionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (accountCardsRefs) db.accountCards,
                    if (owedMarksRefs) db.owedMarks,
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (creditLineId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.creditLineId,
                            referencedTable: $$AccountsTableReferences
                                ._creditLineIdTable(db),
                            referencedColumn: $$AccountsTableReferences
                                ._creditLineIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (accountCardsRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          LinkedCard,
                          $AccountCardsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._accountCardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).accountCardsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (owedMarksRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          OwedMarkRow,
                          $OwedMarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._owedMarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).owedMarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Account,
                          $AccountsTable,
                          Txn,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, $$AccountsTableReferences),
      Account,
      PrefetchHooks Function({
        bool creditLineId,
        bool accountCardsRefs,
        bool owedMarksRefs,
        bool transactionsRefs,
      })
    >;
typedef $$AccountCardsTableCreateCompanionBuilder =
    AccountCardsCompanion Function({
      required int accountId,
      required String last4,
      Value<int> rowid,
    });
typedef $$AccountCardsTableUpdateCompanionBuilder =
    AccountCardsCompanion Function({
      Value<int> accountId,
      Value<String> last4,
      Value<int> rowid,
    });

final class $$AccountCardsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $AccountCardsTable, LinkedCard> {
  $$AccountCardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$PhoebeDatabase db) =>
      db.accounts.createAlias('account_cards__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<int>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AccountCardsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $AccountCardsTable> {
  $$AccountCardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountCardsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $AccountCardsTable> {
  $$AccountCardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get last4 => $composableBuilder(
    column: $table.last4,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountCardsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $AccountCardsTable> {
  $$AccountCardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get last4 =>
      $composableBuilder(column: $table.last4, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AccountCardsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $AccountCardsTable,
          LinkedCard,
          $$AccountCardsTableFilterComposer,
          $$AccountCardsTableOrderingComposer,
          $$AccountCardsTableAnnotationComposer,
          $$AccountCardsTableCreateCompanionBuilder,
          $$AccountCardsTableUpdateCompanionBuilder,
          (LinkedCard, $$AccountCardsTableReferences),
          LinkedCard,
          PrefetchHooks Function({bool accountId})
        > {
  $$AccountCardsTableTableManager(_$PhoebeDatabase db, $AccountCardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountCardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountCardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountCardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> accountId = const Value.absent(),
                Value<String> last4 = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountCardsCompanion(
                accountId: accountId,
                last4: last4,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int accountId,
                required String last4,
                Value<int> rowid = const Value.absent(),
              }) => AccountCardsCompanion.insert(
                accountId: accountId,
                last4: last4,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountCardsTable, LinkedCard>(table),
                  $$AccountCardsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$AccountCardsTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$AccountCardsTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AccountCardsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $AccountCardsTable,
      LinkedCard,
      $$AccountCardsTableFilterComposer,
      $$AccountCardsTableOrderingComposer,
      $$AccountCardsTableAnnotationComposer,
      $$AccountCardsTableCreateCompanionBuilder,
      $$AccountCardsTableUpdateCompanionBuilder,
      (LinkedCard, $$AccountCardsTableReferences),
      LinkedCard,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$RawEventsTableCreateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  required RawSource source,
  Value<String> origin,
  required int receivedAt,
  Value<String> title,
  required String body,
  required String contentHash,
  Value<RawStatus> status,
  Value<String?> parserId,
  Value<String?> error,
  Value<int?> processedAt,
});
typedef $$RawEventsTableUpdateCompanionBuilder = RawEventsCompanion Function({
  Value<int> id,
  Value<RawSource> source,
  Value<String> origin,
  Value<int> receivedAt,
  Value<String> title,
  Value<String> body,
  Value<String> contentHash,
  Value<RawStatus> status,
  Value<String?> parserId,
  Value<String?> error,
  Value<int?> processedAt,
});

final class $$RawEventsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $RawEventsTable, RawEvent> {
  $$RawEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$OwedMarksTable, List<OwedMarkRow>>
  _owedMarksRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.owedMarks,
    aliasName: 'raw_events__id__owed_marks__raw_event_id',
  );

  $$OwedMarksTableProcessedTableManager get owedMarksRefs {
    final manager = $$OwedMarksTableTableManager(
      $_db,
      $_db.owedMarks,
    ).filter((f) => f.rawEventId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_owedMarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionSourcesTable, List<TransactionSource>>
  _transactionSourcesRefsTable(_$PhoebeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionSources,
        aliasName: 'raw_events__id__transaction_sources__raw_event_id',
      );

  $$TransactionSourcesTableProcessedTableManager get transactionSourcesRefs {
    final manager = $$TransactionSourcesTableTableManager(
      $_db,
      $_db.transactionSources,
    ).filter((f) => f.rawEventId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSourcesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RawEventsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $RawEventsTable> {
  $$RawEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RawSource, RawSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RawStatus, RawStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get parserId => $composableBuilder(
    column: $table.parserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get processedAt => $composableBuilder(
    column: $table.processedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> owedMarksRefs(
    Expression<bool> Function($$OwedMarksTableFilterComposer f) f,
  ) {
    final $$OwedMarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.owedMarks,
      getReferencedColumn: (t) => t.rawEventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OwedMarksTableFilterComposer(
            $db: $db,
            $table: $db.owedMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionSourcesRefs(
    Expression<bool> Function($$TransactionSourcesTableFilterComposer f) f,
  ) {
    final $$TransactionSourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSources,
      getReferencedColumn: (t) => t.rawEventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSourcesTableFilterComposer(
            $db: $db,
            $table: $db.transactionSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawEventsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $RawEventsTable> {
  $$RawEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parserId => $composableBuilder(
    column: $table.parserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get processedAt => $composableBuilder(
    column: $table.processedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RawEventsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $RawEventsTable> {
  $$RawEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RawSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<RawStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get parserId =>
      $composableBuilder(column: $table.parserId, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<int> get processedAt => $composableBuilder(
    column: $table.processedAt,
    builder: (column) => column,
  );

  Expression<T> owedMarksRefs<T extends Object>(
    Expression<T> Function($$OwedMarksTableAnnotationComposer a) f,
  ) {
    final $$OwedMarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.owedMarks,
      getReferencedColumn: (t) => t.rawEventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OwedMarksTableAnnotationComposer(
            $db: $db,
            $table: $db.owedMarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionSourcesRefs<T extends Object>(
    Expression<T> Function($$TransactionSourcesTableAnnotationComposer a) f,
  ) {
    final $$TransactionSourcesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionSources,
          getReferencedColumn: (t) => t.rawEventId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSourcesTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionSources,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$RawEventsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $RawEventsTable,
          RawEvent,
          $$RawEventsTableFilterComposer,
          $$RawEventsTableOrderingComposer,
          $$RawEventsTableAnnotationComposer,
          $$RawEventsTableCreateCompanionBuilder,
          $$RawEventsTableUpdateCompanionBuilder,
          (RawEvent, $$RawEventsTableReferences),
          RawEvent,
          PrefetchHooks Function({
            bool owedMarksRefs,
            bool transactionSourcesRefs,
          })
        > {
  $$RawEventsTableTableManager(_$PhoebeDatabase db, $RawEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<RawSource> source = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
                Value<RawStatus> status = const Value.absent(),
                Value<String?> parserId = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int?> processedAt = const Value.absent(),
              }) => RawEventsCompanion(
                id: id,
                source: source,
                origin: origin,
                receivedAt: receivedAt,
                title: title,
                body: body,
                contentHash: contentHash,
                status: status,
                parserId: parserId,
                error: error,
                processedAt: processedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required RawSource source,
                Value<String> origin = const Value.absent(),
                required int receivedAt,
                Value<String> title = const Value.absent(),
                required String body,
                required String contentHash,
                Value<RawStatus> status = const Value.absent(),
                Value<String?> parserId = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int?> processedAt = const Value.absent(),
              }) => RawEventsCompanion.insert(
                id: id,
                source: source,
                origin: origin,
                receivedAt: receivedAt,
                title: title,
                body: body,
                contentHash: contentHash,
                status: status,
                parserId: parserId,
                error: error,
                processedAt: processedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawEventsTable, RawEvent>(table),
                  $$RawEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({owedMarksRefs = false, transactionSourcesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (owedMarksRefs) db.owedMarks,
                    if (transactionSourcesRefs) db.transactionSources,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (owedMarksRefs)
                        await $_getPrefetchedDataByColumns<
                          RawEvent,
                          $RawEventsTable,
                          OwedMarkRow,
                          $OwedMarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$RawEventsTableReferences
                              ._owedMarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RawEventsTableReferences(
                                db,
                                table,
                                p0,
                              ).owedMarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'raw_event_id',
                          typedResults: items,
                        ),
                      if (transactionSourcesRefs)
                        await $_getPrefetchedDataByColumns<
                          RawEvent,
                          $RawEventsTable,
                          TransactionSource,
                          $TransactionSourcesTable
                        >(
                          currentTable: table,
                          referencedTable: $$RawEventsTableReferences
                              ._transactionSourcesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RawEventsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionSourcesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'raw_event_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RawEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $RawEventsTable,
      RawEvent,
      $$RawEventsTableFilterComposer,
      $$RawEventsTableOrderingComposer,
      $$RawEventsTableAnnotationComposer,
      $$RawEventsTableCreateCompanionBuilder,
      $$RawEventsTableUpdateCompanionBuilder,
      (RawEvent, $$RawEventsTableReferences),
      RawEvent,
      PrefetchHooks Function({bool owedMarksRefs, bool transactionSourcesRefs})
    >;
typedef $$OwedMarksTableCreateCompanionBuilder = OwedMarksCompanion Function({
  Value<int> id,
  required int accountId,
  Value<int?> rawEventId,
  required int at,
  required int owedPaise,
  Value<int?> dueAt,
});
typedef $$OwedMarksTableUpdateCompanionBuilder = OwedMarksCompanion Function({
  Value<int> id,
  Value<int> accountId,
  Value<int?> rawEventId,
  Value<int> at,
  Value<int> owedPaise,
  Value<int?> dueAt,
});

final class $$OwedMarksTableReferences
    extends BaseReferences<_$PhoebeDatabase, $OwedMarksTable, OwedMarkRow> {
  $$OwedMarksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$PhoebeDatabase db) =>
      db.accounts.createAlias('owed_marks__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<int>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $RawEventsTable _rawEventIdTable(_$PhoebeDatabase db) =>
      db.rawEvents.createAlias('owed_marks__raw_event_id__raw_events__id');

  $$RawEventsTableProcessedTableManager? get rawEventId {
    final $_column = $_itemColumn<int>('raw_event_id');
    if ($_column == null) return null;
    final manager = $$RawEventsTableTableManager(
      $_db,
      $_db.rawEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_rawEventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OwedMarksTableFilterComposer
    extends Composer<_$PhoebeDatabase, $OwedMarksTable> {
  $$OwedMarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get owedPaise => $composableBuilder(
    column: $table.owedPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEventsTableFilterComposer get rawEventId {
    final $$RawEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableFilterComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OwedMarksTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $OwedMarksTable> {
  $$OwedMarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get owedPaise => $composableBuilder(
    column: $table.owedPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEventsTableOrderingComposer get rawEventId {
    final $$RawEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableOrderingComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OwedMarksTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $OwedMarksTable> {
  $$OwedMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get owedPaise =>
      $composableBuilder(column: $table.owedPaise, builder: (column) => column);

  GeneratedColumn<int> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEventsTableAnnotationComposer get rawEventId {
    final $$RawEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OwedMarksTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $OwedMarksTable,
          OwedMarkRow,
          $$OwedMarksTableFilterComposer,
          $$OwedMarksTableOrderingComposer,
          $$OwedMarksTableAnnotationComposer,
          $$OwedMarksTableCreateCompanionBuilder,
          $$OwedMarksTableUpdateCompanionBuilder,
          (OwedMarkRow, $$OwedMarksTableReferences),
          OwedMarkRow,
          PrefetchHooks Function({bool accountId, bool rawEventId})
        > {
  $$OwedMarksTableTableManager(_$PhoebeDatabase db, $OwedMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OwedMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OwedMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OwedMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> accountId = const Value.absent(),
                Value<int?> rawEventId = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<int> owedPaise = const Value.absent(),
                Value<int?> dueAt = const Value.absent(),
              }) => OwedMarksCompanion(
                id: id,
                accountId: accountId,
                rawEventId: rawEventId,
                at: at,
                owedPaise: owedPaise,
                dueAt: dueAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int accountId,
                Value<int?> rawEventId = const Value.absent(),
                required int at,
                required int owedPaise,
                Value<int?> dueAt = const Value.absent(),
              }) => OwedMarksCompanion.insert(
                id: id,
                accountId: accountId,
                rawEventId: rawEventId,
                at: at,
                owedPaise: owedPaise,
                dueAt: dueAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OwedMarksTable, OwedMarkRow>(table),
                  $$OwedMarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false, rawEventId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$OwedMarksTableReferences
                            ._accountIdTable(db),
                        referencedColumn: $$OwedMarksTableReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (rawEventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.rawEventId,
                        referencedTable: $$OwedMarksTableReferences
                            ._rawEventIdTable(db),
                        referencedColumn: $$OwedMarksTableReferences
                            ._rawEventIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OwedMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $OwedMarksTable,
      OwedMarkRow,
      $$OwedMarksTableFilterComposer,
      $$OwedMarksTableOrderingComposer,
      $$OwedMarksTableAnnotationComposer,
      $$OwedMarksTableCreateCompanionBuilder,
      $$OwedMarksTableUpdateCompanionBuilder,
      (OwedMarkRow, $$OwedMarksTableReferences),
      OwedMarkRow,
      PrefetchHooks Function({bool accountId, bool rawEventId})
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  required String name,
  required String icon,
  required String colorToken,
  Value<int?> parentId,
  Value<bool> countsAsSpend,
  Value<String> description,
  Value<String> image,
  Value<String?> seedKey,
  Value<int> sortOrder,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> icon,
  Value<String> colorToken,
  Value<int?> parentId,
  Value<bool> countsAsSpend,
  Value<String> description,
  Value<String> image,
  Value<String?> seedKey,
  Value<int> sortOrder,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$PhoebeDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _parentIdTable(_$PhoebeDatabase db) =>
      db.categories.createAlias('categories__parent_id__categories__id');

  $$CategoriesTableProcessedTableManager? get parentId {
    final $_column = $_itemColumn<int>('parent_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MerchantsTable, List<Merchant>>
  _merchantsRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.merchants,
    aliasName: 'categories__id__merchants__default_category_id',
  );

  $$MerchantsTableProcessedTableManager get merchantsRefs {
    final manager = $$MerchantsTableTableManager(
      $_db,
      $_db.merchants,
    ).filter((f) => f.defaultCategoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_merchantsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MerchantRulesTable, List<MerchantRule>>
  _merchantRulesRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.merchantRules,
    aliasName: 'categories__id__merchant_rules__category_id',
  );

  $$MerchantRulesTableProcessedTableManager get merchantRulesRefs {
    final manager = $$MerchantRulesTableTableManager(
      $_db,
      $_db.merchantRules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_merchantRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Txn>>
  _transactionsRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'categories__id__transactions__category_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GroupCategoriesTable, List<GroupCategory>>
  _groupCategoriesRefsTable(_$PhoebeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groupCategories,
        aliasName: 'categories__id__group_categories__category_id',
      );

  $$GroupCategoriesTableProcessedTableManager get groupCategoriesRefs {
    final manager = $$GroupCategoriesTableTableManager(
      $_db,
      $_db.groupCategories,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groupCategoriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get countsAsSpend => $composableBuilder(
    column: $table.countsAsSpend,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seedKey => $composableBuilder(
    column: $table.seedKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get parentId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> merchantsRefs(
    Expression<bool> Function($$MerchantsTableFilterComposer f) f,
  ) {
    final $$MerchantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.defaultCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantsTableFilterComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> merchantRulesRefs(
    Expression<bool> Function($$MerchantRulesTableFilterComposer f) f,
  ) {
    final $$MerchantRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantRulesTableFilterComposer(
            $db: $db,
            $table: $db.merchantRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> groupCategoriesRefs(
    Expression<bool> Function($$GroupCategoriesTableFilterComposer f) f,
  ) {
    final $$GroupCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupCategories,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.groupCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get countsAsSpend => $composableBuilder(
    column: $table.countsAsSpend,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seedKey => $composableBuilder(
    column: $table.seedKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get parentId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get countsAsSpend => $composableBuilder(
    column: $table.countsAsSpend,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get seedKey =>
      $composableBuilder(column: $table.seedKey, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get parentId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> merchantsRefs<T extends Object>(
    Expression<T> Function($$MerchantsTableAnnotationComposer a) f,
  ) {
    final $$MerchantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.defaultCategoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantsTableAnnotationComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> merchantRulesRefs<T extends Object>(
    Expression<T> Function($$MerchantRulesTableAnnotationComposer a) f,
  ) {
    final $$MerchantRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.merchantRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> groupCategoriesRefs<T extends Object>(
    Expression<T> Function($$GroupCategoriesTableAnnotationComposer a) f,
  ) {
    final $$GroupCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupCategories,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.groupCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({
            bool parentId,
            bool merchantsRefs,
            bool merchantRulesRefs,
            bool transactionsRefs,
            bool groupCategoriesRefs,
          })
        > {
  $$CategoriesTableTableManager(_$PhoebeDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<bool> countsAsSpend = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> image = const Value.absent(),
                Value<String?> seedKey = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                icon: icon,
                colorToken: colorToken,
                parentId: parentId,
                countsAsSpend: countsAsSpend,
                description: description,
                image: image,
                seedKey: seedKey,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String icon,
                required String colorToken,
                Value<int?> parentId = const Value.absent(),
                Value<bool> countsAsSpend = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> image = const Value.absent(),
                Value<String?> seedKey = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                colorToken: colorToken,
                parentId: parentId,
                countsAsSpend: countsAsSpend,
                description: description,
                image: image,
                seedKey: seedKey,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, Category>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                parentId = false,
                merchantsRefs = false,
                merchantRulesRefs = false,
                transactionsRefs = false,
                groupCategoriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (merchantsRefs) db.merchants,
                    if (merchantRulesRefs) db.merchantRules,
                    if (transactionsRefs) db.transactions,
                    if (groupCategoriesRefs) db.groupCategories,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (parentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.parentId,
                            referencedTable: $$CategoriesTableReferences
                                ._parentIdTable(db),
                            referencedColumn: $$CategoriesTableReferences
                                ._parentIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (merchantsRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          Merchant,
                          $MerchantsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._merchantsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).merchantsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'default_category_id',
                          typedResults: items,
                        ),
                      if (merchantRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          MerchantRule,
                          $MerchantRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._merchantRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).merchantRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          Txn,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (groupCategoriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Category,
                          $CategoriesTable,
                          GroupCategory,
                          $GroupCategoriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._groupCategoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).groupCategoriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({
        bool parentId,
        bool merchantsRefs,
        bool merchantRulesRefs,
        bool transactionsRefs,
        bool groupCategoriesRefs,
      })
    >;
typedef $$MerchantsTableCreateCompanionBuilder = MerchantsCompanion Function({
  Value<int> id,
  required String normalizedKey,
  required String displayName,
  Value<String> logo,
  Value<int?> defaultCategoryId,
});
typedef $$MerchantsTableUpdateCompanionBuilder = MerchantsCompanion Function({
  Value<int> id,
  Value<String> normalizedKey,
  Value<String> displayName,
  Value<String> logo,
  Value<int?> defaultCategoryId,
});

final class $$MerchantsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $MerchantsTable, Merchant> {
  $$MerchantsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _defaultCategoryIdTable(_$PhoebeDatabase db) => db
      .categories
      .createAlias('merchants__default_category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get defaultCategoryId {
    final $_column = $_itemColumn<int>('default_category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_defaultCategoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<Txn>>
  _transactionsRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'merchants__id__transactions__merchant_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.merchantId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MerchantsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $MerchantsTable> {
  $$MerchantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedKey => $composableBuilder(
    column: $table.normalizedKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get logo => $composableBuilder(
    column: $table.logo,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get defaultCategoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.merchantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MerchantsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $MerchantsTable> {
  $$MerchantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedKey => $composableBuilder(
    column: $table.normalizedKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get logo => $composableBuilder(
    column: $table.logo,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get defaultCategoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $MerchantsTable> {
  $$MerchantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get normalizedKey => $composableBuilder(
    column: $table.normalizedKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get logo =>
      $composableBuilder(column: $table.logo, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get defaultCategoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultCategoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.merchantId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MerchantsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $MerchantsTable,
          Merchant,
          $$MerchantsTableFilterComposer,
          $$MerchantsTableOrderingComposer,
          $$MerchantsTableAnnotationComposer,
          $$MerchantsTableCreateCompanionBuilder,
          $$MerchantsTableUpdateCompanionBuilder,
          (Merchant, $$MerchantsTableReferences),
          Merchant,
          PrefetchHooks Function({
            bool defaultCategoryId,
            bool transactionsRefs,
          })
        > {
  $$MerchantsTableTableManager(_$PhoebeDatabase db, $MerchantsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> normalizedKey = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> logo = const Value.absent(),
                Value<int?> defaultCategoryId = const Value.absent(),
              }) => MerchantsCompanion(
                id: id,
                normalizedKey: normalizedKey,
                displayName: displayName,
                logo: logo,
                defaultCategoryId: defaultCategoryId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String normalizedKey,
                required String displayName,
                Value<String> logo = const Value.absent(),
                Value<int?> defaultCategoryId = const Value.absent(),
              }) => MerchantsCompanion.insert(
                id: id,
                normalizedKey: normalizedKey,
                displayName: displayName,
                logo: logo,
                defaultCategoryId: defaultCategoryId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantsTable, Merchant>(table),
                  $$MerchantsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({defaultCategoryId = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (defaultCategoryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.defaultCategoryId,
                            referencedTable: $$MerchantsTableReferences
                                ._defaultCategoryIdTable(db),
                            referencedColumn: $$MerchantsTableReferences
                                ._defaultCategoryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Merchant,
                          $MerchantsTable,
                          Txn,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MerchantsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MerchantsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'merchant_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MerchantsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $MerchantsTable,
      Merchant,
      $$MerchantsTableFilterComposer,
      $$MerchantsTableOrderingComposer,
      $$MerchantsTableAnnotationComposer,
      $$MerchantsTableCreateCompanionBuilder,
      $$MerchantsTableUpdateCompanionBuilder,
      (Merchant, $$MerchantsTableReferences),
      Merchant,
      PrefetchHooks Function({bool defaultCategoryId, bool transactionsRefs})
    >;
typedef $$MerchantRulesTableCreateCompanionBuilder =
    MerchantRulesCompanion Function({
      Value<int> id,
      required RuleMatchType matchType,
      required String pattern,
      required int categoryId,
      Value<String?> merchantDisplayName,
      Value<int> priority,
      required RuleOrigin origin,
      required int createdAt,
    });
typedef $$MerchantRulesTableUpdateCompanionBuilder =
    MerchantRulesCompanion Function({
      Value<int> id,
      Value<RuleMatchType> matchType,
      Value<String> pattern,
      Value<int> categoryId,
      Value<String?> merchantDisplayName,
      Value<int> priority,
      Value<RuleOrigin> origin,
      Value<int> createdAt,
    });

final class $$MerchantRulesTableReferences
    extends
        BaseReferences<_$PhoebeDatabase, $MerchantRulesTable, MerchantRule> {
  $$MerchantRulesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CategoriesTable _categoryIdTable(_$PhoebeDatabase db) =>
      db.categories.createAlias('merchant_rules__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MerchantRulesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RuleMatchType, RuleMatchType, String>
  get matchType => $composableBuilder(
    column: $table.matchType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchantDisplayName => $composableBuilder(
    column: $table.merchantDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<RuleOrigin, RuleOrigin, String> get origin =>
      $composableBuilder(
        column: $table.origin,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchType => $composableBuilder(
    column: $table.matchType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantDisplayName => $composableBuilder(
    column: $table.merchantDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RuleMatchType, String> get matchType =>
      $composableBuilder(column: $table.matchType, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<String> get merchantDisplayName => $composableBuilder(
    column: $table.merchantDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RuleOrigin, String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $MerchantRulesTable,
          MerchantRule,
          $$MerchantRulesTableFilterComposer,
          $$MerchantRulesTableOrderingComposer,
          $$MerchantRulesTableAnnotationComposer,
          $$MerchantRulesTableCreateCompanionBuilder,
          $$MerchantRulesTableUpdateCompanionBuilder,
          (MerchantRule, $$MerchantRulesTableReferences),
          MerchantRule,
          PrefetchHooks Function({bool categoryId})
        > {
  $$MerchantRulesTableTableManager(
    _$PhoebeDatabase db,
    $MerchantRulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<RuleMatchType> matchType = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<String?> merchantDisplayName = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<RuleOrigin> origin = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => MerchantRulesCompanion(
                id: id,
                matchType: matchType,
                pattern: pattern,
                categoryId: categoryId,
                merchantDisplayName: merchantDisplayName,
                priority: priority,
                origin: origin,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required RuleMatchType matchType,
                required String pattern,
                required int categoryId,
                Value<String?> merchantDisplayName = const Value.absent(),
                Value<int> priority = const Value.absent(),
                required RuleOrigin origin,
                required int createdAt,
              }) => MerchantRulesCompanion.insert(
                id: id,
                matchType: matchType,
                pattern: pattern,
                categoryId: categoryId,
                merchantDisplayName: merchantDisplayName,
                priority: priority,
                origin: origin,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantRulesTable, MerchantRule>(table),
                  $$MerchantRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$MerchantRulesTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$MerchantRulesTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MerchantRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $MerchantRulesTable,
      MerchantRule,
      $$MerchantRulesTableFilterComposer,
      $$MerchantRulesTableOrderingComposer,
      $$MerchantRulesTableAnnotationComposer,
      $$MerchantRulesTableCreateCompanionBuilder,
      $$MerchantRulesTableUpdateCompanionBuilder,
      (MerchantRule, $$MerchantRulesTableReferences),
      MerchantRule,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      required int accountId,
      required TxnDirection direction,
      required int amountPaise,
      required int occurredAt,
      required TxnKind kind,
      Value<String> merchantRaw,
      Value<int?> merchantId,
      Value<int?> categoryId,
      Value<String?> refNo,
      Value<String?> counterpartyVpa,
      Value<String> note,
      Value<int> confidence,
      Value<int?> availableLimitPaise,
      Value<int?> availableBalancePaise,
      Value<int?> countsFrom,
      Value<int> countsMonths,
      Value<bool> userEdited,
      Value<bool> isHidden,
      required int createdAt,
      required int updatedAt,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<int> id,
      Value<int> accountId,
      Value<TxnDirection> direction,
      Value<int> amountPaise,
      Value<int> occurredAt,
      Value<TxnKind> kind,
      Value<String> merchantRaw,
      Value<int?> merchantId,
      Value<int?> categoryId,
      Value<String?> refNo,
      Value<String?> counterpartyVpa,
      Value<String> note,
      Value<int> confidence,
      Value<int?> availableLimitPaise,
      Value<int?> availableBalancePaise,
      Value<int?> countsFrom,
      Value<int> countsMonths,
      Value<bool> userEdited,
      Value<bool> isHidden,
      Value<int> createdAt,
      Value<int> updatedAt,
    });

final class $$TransactionsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $TransactionsTable, Txn> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$PhoebeDatabase db) =>
      db.accounts.createAlias('transactions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<int>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MerchantsTable _merchantIdTable(_$PhoebeDatabase db) =>
      db.merchants.createAlias('transactions__merchant_id__merchants__id');

  $$MerchantsTableProcessedTableManager? get merchantId {
    final $_column = $_itemColumn<int>('merchant_id');
    if ($_column == null) return null;
    final manager = $$MerchantsTableTableManager(
      $_db,
      $_db.merchants,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_merchantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CategoriesTable _categoryIdTable(_$PhoebeDatabase db) =>
      db.categories.createAlias('transactions__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionSourcesTable, List<TransactionSource>>
  _transactionSourcesRefsTable(_$PhoebeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.transactionSources,
        aliasName: 'transactions__id__transaction_sources__transaction_id',
      );

  $$TransactionSourcesTableProcessedTableManager get transactionSourcesRefs {
    final manager = $$TransactionSourcesTableTableManager(
      $_db,
      $_db.transactionSources,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _transactionSourcesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GroupOverridesTable, List<GroupOverride>>
  _groupOverridesRefsTable(_$PhoebeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groupOverrides,
        aliasName: 'transactions__id__group_overrides__transaction_id',
      );

  $$GroupOverridesTableProcessedTableManager get groupOverridesRefs {
    final manager = $$GroupOverridesTableTableManager(
      $_db,
      $_db.groupOverrides,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_groupOverridesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FundEntriesTable, List<FundEntry>>
  _fundEntriesRefsTable(_$PhoebeDatabase db) => MultiTypedResultKey.fromTable(
    db.fundEntries,
    aliasName: 'transactions__id__fund_entries__transaction_id',
  );

  $$FundEntriesTableProcessedTableManager get fundEntriesRefs {
    final manager = $$FundEntriesTableTableManager(
      $_db,
      $_db.fundEntries,
    ).filter((f) => f.transactionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_fundEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TxnDirection, TxnDirection, String>
  get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TxnKind, TxnKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get merchantRaw => $composableBuilder(
    column: $table.merchantRaw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refNo => $composableBuilder(
    column: $table.refNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyVpa => $composableBuilder(
    column: $table.counterpartyVpa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get availableLimitPaise => $composableBuilder(
    column: $table.availableLimitPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get availableBalancePaise => $composableBuilder(
    column: $table.availableBalancePaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get countsFrom => $composableBuilder(
    column: $table.countsFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get countsMonths => $composableBuilder(
    column: $table.countsMonths,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get userEdited => $composableBuilder(
    column: $table.userEdited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MerchantsTableFilterComposer get merchantId {
    final $$MerchantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantsTableFilterComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionSourcesRefs(
    Expression<bool> Function($$TransactionSourcesTableFilterComposer f) f,
  ) {
    final $$TransactionSourcesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactionSources,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionSourcesTableFilterComposer(
            $db: $db,
            $table: $db.transactionSources,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> groupOverridesRefs(
    Expression<bool> Function($$GroupOverridesTableFilterComposer f) f,
  ) {
    final $$GroupOverridesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupOverrides,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupOverridesTableFilterComposer(
            $db: $db,
            $table: $db.groupOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> fundEntriesRefs(
    Expression<bool> Function($$FundEntriesTableFilterComposer f) f,
  ) {
    final $$FundEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fundEntries,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundEntriesTableFilterComposer(
            $db: $db,
            $table: $db.fundEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchantRaw => $composableBuilder(
    column: $table.merchantRaw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refNo => $composableBuilder(
    column: $table.refNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyVpa => $composableBuilder(
    column: $table.counterpartyVpa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get availableLimitPaise => $composableBuilder(
    column: $table.availableLimitPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get availableBalancePaise => $composableBuilder(
    column: $table.availableBalancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get countsFrom => $composableBuilder(
    column: $table.countsFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get countsMonths => $composableBuilder(
    column: $table.countsMonths,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get userEdited => $composableBuilder(
    column: $table.userEdited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MerchantsTableOrderingComposer get merchantId {
    final $$MerchantsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantsTableOrderingComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TxnDirection, String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<TxnKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get merchantRaw => $composableBuilder(
    column: $table.merchantRaw,
    builder: (column) => column,
  );

  GeneratedColumn<String> get refNo =>
      $composableBuilder(column: $table.refNo, builder: (column) => column);

  GeneratedColumn<String> get counterpartyVpa => $composableBuilder(
    column: $table.counterpartyVpa,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<int> get availableLimitPaise => $composableBuilder(
    column: $table.availableLimitPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get availableBalancePaise => $composableBuilder(
    column: $table.availableBalancePaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get countsFrom => $composableBuilder(
    column: $table.countsFrom,
    builder: (column) => column,
  );

  GeneratedColumn<int> get countsMonths => $composableBuilder(
    column: $table.countsMonths,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get userEdited => $composableBuilder(
    column: $table.userEdited,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isHidden =>
      $composableBuilder(column: $table.isHidden, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MerchantsTableAnnotationComposer get merchantId {
    final $$MerchantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.merchantId,
      referencedTable: $db.merchants,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantsTableAnnotationComposer(
            $db: $db,
            $table: $db.merchants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionSourcesRefs<T extends Object>(
    Expression<T> Function($$TransactionSourcesTableAnnotationComposer a) f,
  ) {
    final $$TransactionSourcesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.transactionSources,
          getReferencedColumn: (t) => t.transactionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TransactionSourcesTableAnnotationComposer(
                $db: $db,
                $table: $db.transactionSources,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> groupOverridesRefs<T extends Object>(
    Expression<T> Function($$GroupOverridesTableAnnotationComposer a) f,
  ) {
    final $$GroupOverridesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupOverrides,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupOverridesTableAnnotationComposer(
            $db: $db,
            $table: $db.groupOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> fundEntriesRefs<T extends Object>(
    Expression<T> Function($$FundEntriesTableAnnotationComposer a) f,
  ) {
    final $$FundEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fundEntries,
      getReferencedColumn: (t) => t.transactionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.fundEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $TransactionsTable,
          Txn,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (Txn, $$TransactionsTableReferences),
          Txn,
          PrefetchHooks Function({
            bool accountId,
            bool merchantId,
            bool categoryId,
            bool transactionSourcesRefs,
            bool groupOverridesRefs,
            bool fundEntriesRefs,
          })
        > {
  $$TransactionsTableTableManager(_$PhoebeDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> accountId = const Value.absent(),
                Value<TxnDirection> direction = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<TxnKind> kind = const Value.absent(),
                Value<String> merchantRaw = const Value.absent(),
                Value<int?> merchantId = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> refNo = const Value.absent(),
                Value<String?> counterpartyVpa = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int> confidence = const Value.absent(),
                Value<int?> availableLimitPaise = const Value.absent(),
                Value<int?> availableBalancePaise = const Value.absent(),
                Value<int?> countsFrom = const Value.absent(),
                Value<int> countsMonths = const Value.absent(),
                Value<bool> userEdited = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                direction: direction,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                kind: kind,
                merchantRaw: merchantRaw,
                merchantId: merchantId,
                categoryId: categoryId,
                refNo: refNo,
                counterpartyVpa: counterpartyVpa,
                note: note,
                confidence: confidence,
                availableLimitPaise: availableLimitPaise,
                availableBalancePaise: availableBalancePaise,
                countsFrom: countsFrom,
                countsMonths: countsMonths,
                userEdited: userEdited,
                isHidden: isHidden,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int accountId,
                required TxnDirection direction,
                required int amountPaise,
                required int occurredAt,
                required TxnKind kind,
                Value<String> merchantRaw = const Value.absent(),
                Value<int?> merchantId = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> refNo = const Value.absent(),
                Value<String?> counterpartyVpa = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int> confidence = const Value.absent(),
                Value<int?> availableLimitPaise = const Value.absent(),
                Value<int?> availableBalancePaise = const Value.absent(),
                Value<int?> countsFrom = const Value.absent(),
                Value<int> countsMonths = const Value.absent(),
                Value<bool> userEdited = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                required int createdAt,
                required int updatedAt,
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                direction: direction,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                kind: kind,
                merchantRaw: merchantRaw,
                merchantId: merchantId,
                categoryId: categoryId,
                refNo: refNo,
                counterpartyVpa: counterpartyVpa,
                note: note,
                confidence: confidence,
                availableLimitPaise: availableLimitPaise,
                availableBalancePaise: availableBalancePaise,
                countsFrom: countsFrom,
                countsMonths: countsMonths,
                userEdited: userEdited,
                isHidden: isHidden,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, Txn>(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                accountId = false,
                merchantId = false,
                categoryId = false,
                transactionSourcesRefs = false,
                groupOverridesRefs = false,
                fundEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionSourcesRefs) db.transactionSources,
                    if (groupOverridesRefs) db.groupOverrides,
                    if (fundEntriesRefs) db.fundEntries,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $$TransactionsTableReferences
                                ._accountIdTable(db),
                            referencedColumn: $$TransactionsTableReferences
                                ._accountIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (merchantId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.merchantId,
                            referencedTable: $$TransactionsTableReferences
                                ._merchantIdTable(db),
                            referencedColumn: $$TransactionsTableReferences
                                ._merchantIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (categoryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categoryId,
                            referencedTable: $$TransactionsTableReferences
                                ._categoryIdTable(db),
                            referencedColumn: $$TransactionsTableReferences
                                ._categoryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionSourcesRefs)
                        await $_getPrefetchedDataByColumns<
                          Txn,
                          $TransactionsTable,
                          TransactionSource,
                          $TransactionSourcesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._transactionSourcesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionSourcesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (groupOverridesRefs)
                        await $_getPrefetchedDataByColumns<
                          Txn,
                          $TransactionsTable,
                          GroupOverride,
                          $GroupOverridesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._groupOverridesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).groupOverridesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                      if (fundEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Txn,
                          $TransactionsTable,
                          FundEntry,
                          $FundEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TransactionsTableReferences
                              ._fundEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TransactionsTableReferences(
                                db,
                                table,
                                p0,
                              ).fundEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'transaction_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $TransactionsTable,
      Txn,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (Txn, $$TransactionsTableReferences),
      Txn,
      PrefetchHooks Function({
        bool accountId,
        bool merchantId,
        bool categoryId,
        bool transactionSourcesRefs,
        bool groupOverridesRefs,
        bool fundEntriesRefs,
      })
    >;
typedef $$TransactionSourcesTableCreateCompanionBuilder =
    TransactionSourcesCompanion Function({
      required int transactionId,
      required int rawEventId,
      Value<int> rowid,
    });
typedef $$TransactionSourcesTableUpdateCompanionBuilder =
    TransactionSourcesCompanion Function({
      Value<int> transactionId,
      Value<int> rawEventId,
      Value<int> rowid,
    });

final class $$TransactionSourcesTableReferences
    extends
        BaseReferences<
          _$PhoebeDatabase,
          $TransactionSourcesTable,
          TransactionSource
        > {
  $$TransactionSourcesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _transactionIdTable(_$PhoebeDatabase db) => db
      .transactions
      .createAlias('transaction_sources__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<int>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $RawEventsTable _rawEventIdTable(_$PhoebeDatabase db) => db.rawEvents
      .createAlias('transaction_sources__raw_event_id__raw_events__id');

  $$RawEventsTableProcessedTableManager get rawEventId {
    final $_column = $_itemColumn<int>('raw_event_id')!;

    final manager = $$RawEventsTableTableManager(
      $_db,
      $_db.rawEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_rawEventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionSourcesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEventsTableFilterComposer get rawEventId {
    final $$RawEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableFilterComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSourcesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEventsTableOrderingComposer get rawEventId {
    final $$RawEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableOrderingComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSourcesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $TransactionSourcesTable> {
  $$TransactionSourcesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RawEventsTableAnnotationComposer get rawEventId {
    final $$RawEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.rawEventId,
      referencedTable: $db.rawEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionSourcesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $TransactionSourcesTable,
          TransactionSource,
          $$TransactionSourcesTableFilterComposer,
          $$TransactionSourcesTableOrderingComposer,
          $$TransactionSourcesTableAnnotationComposer,
          $$TransactionSourcesTableCreateCompanionBuilder,
          $$TransactionSourcesTableUpdateCompanionBuilder,
          (TransactionSource, $$TransactionSourcesTableReferences),
          TransactionSource,
          PrefetchHooks Function({bool transactionId, bool rawEventId})
        > {
  $$TransactionSourcesTableTableManager(
    _$PhoebeDatabase db,
    $TransactionSourcesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionSourcesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionSourcesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionSourcesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> transactionId = const Value.absent(),
                Value<int> rawEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionSourcesCompanion(
                transactionId: transactionId,
                rawEventId: rawEventId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int transactionId,
                required int rawEventId,
                Value<int> rowid = const Value.absent(),
              }) => TransactionSourcesCompanion.insert(
                transactionId: transactionId,
                rawEventId: rawEventId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionSourcesTable, TransactionSource>(
                    table,
                  ),
                  $$TransactionSourcesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({transactionId = false, rawEventId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (transactionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.transactionId,
                        referencedTable: $$TransactionSourcesTableReferences
                            ._transactionIdTable(db),
                        referencedColumn: $$TransactionSourcesTableReferences
                            ._transactionIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (rawEventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.rawEventId,
                        referencedTable: $$TransactionSourcesTableReferences
                            ._rawEventIdTable(db),
                        referencedColumn: $$TransactionSourcesTableReferences
                            ._rawEventIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransactionSourcesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $TransactionSourcesTable,
      TransactionSource,
      $$TransactionSourcesTableFilterComposer,
      $$TransactionSourcesTableOrderingComposer,
      $$TransactionSourcesTableAnnotationComposer,
      $$TransactionSourcesTableCreateCompanionBuilder,
      $$TransactionSourcesTableUpdateCompanionBuilder,
      (TransactionSource, $$TransactionSourcesTableReferences),
      TransactionSource,
      PrefetchHooks Function({bool transactionId, bool rawEventId})
    >;
typedef $$TransferLinksTableCreateCompanionBuilder =
    TransferLinksCompanion Function({
      Value<int> id,
      required int outTxnId,
      Value<int?> inTxnId,
      required TransferType type,
      required MatchedBy matchedBy,
      required int createdAt,
    });
typedef $$TransferLinksTableUpdateCompanionBuilder =
    TransferLinksCompanion Function({
      Value<int> id,
      Value<int> outTxnId,
      Value<int?> inTxnId,
      Value<TransferType> type,
      Value<MatchedBy> matchedBy,
      Value<int> createdAt,
    });

final class $$TransferLinksTableReferences
    extends
        BaseReferences<_$PhoebeDatabase, $TransferLinksTable, TransferLink> {
  $$TransferLinksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TransactionsTable _outTxnIdTable(_$PhoebeDatabase db) => db
      .transactions
      .createAlias('transfer_links__out_txn_id__transactions__id');

  $$TransactionsTableProcessedTableManager get outTxnId {
    final $_column = $_itemColumn<int>('out_txn_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_outTxnIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _inTxnIdTable(_$PhoebeDatabase db) => db
      .transactions
      .createAlias('transfer_links__in_txn_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get inTxnId {
    final $_column = $_itemColumn<int>('in_txn_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_inTxnIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransferLinksTableFilterComposer
    extends Composer<_$PhoebeDatabase, $TransferLinksTable> {
  $$TransferLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TransferType, TransferType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<MatchedBy, MatchedBy, String> get matchedBy =>
      $composableBuilder(
        column: $table.matchedBy,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$TransactionsTableFilterComposer get outTxnId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outTxnId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get inTxnId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inTxnId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransferLinksTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $TransferLinksTable> {
  $$TransferLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchedBy => $composableBuilder(
    column: $table.matchedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$TransactionsTableOrderingComposer get outTxnId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outTxnId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get inTxnId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inTxnId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransferLinksTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $TransferLinksTable> {
  $$TransferLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TransferType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MatchedBy, String> get matchedBy =>
      $composableBuilder(column: $table.matchedBy, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$TransactionsTableAnnotationComposer get outTxnId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.outTxnId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get inTxnId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.inTxnId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransferLinksTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $TransferLinksTable,
          TransferLink,
          $$TransferLinksTableFilterComposer,
          $$TransferLinksTableOrderingComposer,
          $$TransferLinksTableAnnotationComposer,
          $$TransferLinksTableCreateCompanionBuilder,
          $$TransferLinksTableUpdateCompanionBuilder,
          (TransferLink, $$TransferLinksTableReferences),
          TransferLink,
          PrefetchHooks Function({bool outTxnId, bool inTxnId})
        > {
  $$TransferLinksTableTableManager(
    _$PhoebeDatabase db,
    $TransferLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransferLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransferLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransferLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> outTxnId = const Value.absent(),
                Value<int?> inTxnId = const Value.absent(),
                Value<TransferType> type = const Value.absent(),
                Value<MatchedBy> matchedBy = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => TransferLinksCompanion(
                id: id,
                outTxnId: outTxnId,
                inTxnId: inTxnId,
                type: type,
                matchedBy: matchedBy,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int outTxnId,
                Value<int?> inTxnId = const Value.absent(),
                required TransferType type,
                required MatchedBy matchedBy,
                required int createdAt,
              }) => TransferLinksCompanion.insert(
                id: id,
                outTxnId: outTxnId,
                inTxnId: inTxnId,
                type: type,
                matchedBy: matchedBy,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransferLinksTable, TransferLink>(table),
                  $$TransferLinksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({outTxnId = false, inTxnId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (outTxnId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.outTxnId,
                        referencedTable: $$TransferLinksTableReferences
                            ._outTxnIdTable(db),
                        referencedColumn: $$TransferLinksTableReferences
                            ._outTxnIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (inTxnId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.inTxnId,
                        referencedTable: $$TransferLinksTableReferences
                            ._inTxnIdTable(db),
                        referencedColumn: $$TransferLinksTableReferences
                            ._inTxnIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TransferLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $TransferLinksTable,
      TransferLink,
      $$TransferLinksTableFilterComposer,
      $$TransferLinksTableOrderingComposer,
      $$TransferLinksTableAnnotationComposer,
      $$TransferLinksTableCreateCompanionBuilder,
      $$TransferLinksTableUpdateCompanionBuilder,
      (TransferLink, $$TransferLinksTableReferences),
      TransferLink,
      PrefetchHooks Function({bool outTxnId, bool inTxnId})
    >;
typedef $$BudgetsTableCreateCompanionBuilder = BudgetsCompanion Function({
  Value<int> id,
  required BudgetScope scope,
  required int scopeId,
  Value<String?> month,
  required int amountPaise,
});
typedef $$BudgetsTableUpdateCompanionBuilder = BudgetsCompanion Function({
  Value<int> id,
  Value<BudgetScope> scope,
  Value<int> scopeId,
  Value<String?> month,
  Value<int> amountPaise,
});

class $$BudgetsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $BudgetsTable> {
  $$BudgetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BudgetScope, BudgetScope, String> get scope =>
      $composableBuilder(
        column: $table.scope,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $BudgetsTable> {
  $$BudgetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $BudgetsTable> {
  $$BudgetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BudgetScope, String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<int> get scopeId =>
      $composableBuilder(column: $table.scopeId, builder: (column) => column);

  GeneratedColumn<String> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );
}

class $$BudgetsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $BudgetsTable,
          Budget,
          $$BudgetsTableFilterComposer,
          $$BudgetsTableOrderingComposer,
          $$BudgetsTableAnnotationComposer,
          $$BudgetsTableCreateCompanionBuilder,
          $$BudgetsTableUpdateCompanionBuilder,
          (Budget, BaseReferences<_$PhoebeDatabase, $BudgetsTable, Budget>),
          Budget,
          PrefetchHooks Function()
        > {
  $$BudgetsTableTableManager(_$PhoebeDatabase db, $BudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<BudgetScope> scope = const Value.absent(),
                Value<int> scopeId = const Value.absent(),
                Value<String?> month = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
              }) => BudgetsCompanion(
                id: id,
                scope: scope,
                scopeId: scopeId,
                month: month,
                amountPaise: amountPaise,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required BudgetScope scope,
                required int scopeId,
                Value<String?> month = const Value.absent(),
                required int amountPaise,
              }) => BudgetsCompanion.insert(
                id: id,
                scope: scope,
                scopeId: scopeId,
                month: month,
                amountPaise: amountPaise,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetsTable, Budget>(table),
                  BaseReferences<_$PhoebeDatabase, $BudgetsTable, Budget>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $BudgetsTable,
      Budget,
      $$BudgetsTableFilterComposer,
      $$BudgetsTableOrderingComposer,
      $$BudgetsTableAnnotationComposer,
      $$BudgetsTableCreateCompanionBuilder,
      $$BudgetsTableUpdateCompanionBuilder,
      (Budget, BaseReferences<_$PhoebeDatabase, $BudgetsTable, Budget>),
      Budget,
      PrefetchHooks Function()
    >;
typedef $$GroupsTableCreateCompanionBuilder = GroupsCompanion Function({
  Value<int> id,
  required String name,
  required String icon,
  required String colorToken,
  required GroupKind kind,
  Value<int?> startsAt,
  Value<int?> endsAt,
  Value<bool> autoTagActive,
  Value<bool> isArchived,
  Value<int> sortOrder,
});
typedef $$GroupsTableUpdateCompanionBuilder = GroupsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> icon,
  Value<String> colorToken,
  Value<GroupKind> kind,
  Value<int?> startsAt,
  Value<int?> endsAt,
  Value<bool> autoTagActive,
  Value<bool> isArchived,
  Value<int> sortOrder,
});

final class $$GroupsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $GroupsTable, Group> {
  $$GroupsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$GroupCategoriesTable, List<GroupCategory>>
  _groupCategoriesRefsTable(_$PhoebeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groupCategories,
        aliasName: 'groups__id__group_categories__group_id',
      );

  $$GroupCategoriesTableProcessedTableManager get groupCategoriesRefs {
    final manager = $$GroupCategoriesTableTableManager(
      $_db,
      $_db.groupCategories,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _groupCategoriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GroupOverridesTable, List<GroupOverride>>
  _groupOverridesRefsTable(_$PhoebeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.groupOverrides,
        aliasName: 'groups__id__group_overrides__group_id',
      );

  $$GroupOverridesTableProcessedTableManager get groupOverridesRefs {
    final manager = $$GroupOverridesTableTableManager(
      $_db,
      $_db.groupOverrides,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_groupOverridesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FundsTable, List<Fund>> _fundsRefsTable(
    _$PhoebeDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.funds,
    aliasName: 'groups__id__funds__linked_group_id',
  );

  $$FundsTableProcessedTableManager get fundsRefs {
    final manager = $$FundsTableTableManager(
      $_db,
      $_db.funds,
    ).filter((f) => f.linkedGroupId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_fundsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GroupsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $GroupsTable> {
  $$GroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GroupKind, GroupKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoTagActive => $composableBuilder(
    column: $table.autoTagActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> groupCategoriesRefs(
    Expression<bool> Function($$GroupCategoriesTableFilterComposer f) f,
  ) {
    final $$GroupCategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupCategories,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupCategoriesTableFilterComposer(
            $db: $db,
            $table: $db.groupCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> groupOverridesRefs(
    Expression<bool> Function($$GroupOverridesTableFilterComposer f) f,
  ) {
    final $$GroupOverridesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupOverrides,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupOverridesTableFilterComposer(
            $db: $db,
            $table: $db.groupOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> fundsRefs(
    Expression<bool> Function($$FundsTableFilterComposer f) f,
  ) {
    final $$FundsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.linkedGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableFilterComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroupsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $GroupsTable> {
  $$GroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoTagActive => $composableBuilder(
    column: $table.autoTagActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GroupsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $GroupsTable> {
  $$GroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GroupKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<int> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);

  GeneratedColumn<bool> get autoTagActive => $composableBuilder(
    column: $table.autoTagActive,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> groupCategoriesRefs<T extends Object>(
    Expression<T> Function($$GroupCategoriesTableAnnotationComposer a) f,
  ) {
    final $$GroupCategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupCategories,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupCategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.groupCategories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> groupOverridesRefs<T extends Object>(
    Expression<T> Function($$GroupOverridesTableAnnotationComposer a) f,
  ) {
    final $$GroupOverridesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupOverrides,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupOverridesTableAnnotationComposer(
            $db: $db,
            $table: $db.groupOverrides,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> fundsRefs<T extends Object>(
    Expression<T> Function($$FundsTableAnnotationComposer a) f,
  ) {
    final $$FundsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.linkedGroupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableAnnotationComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroupsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $GroupsTable,
          Group,
          $$GroupsTableFilterComposer,
          $$GroupsTableOrderingComposer,
          $$GroupsTableAnnotationComposer,
          $$GroupsTableCreateCompanionBuilder,
          $$GroupsTableUpdateCompanionBuilder,
          (Group, $$GroupsTableReferences),
          Group,
          PrefetchHooks Function({
            bool groupCategoriesRefs,
            bool groupOverridesRefs,
            bool fundsRefs,
          })
        > {
  $$GroupsTableTableManager(_$PhoebeDatabase db, $GroupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<GroupKind> kind = const Value.absent(),
                Value<int?> startsAt = const Value.absent(),
                Value<int?> endsAt = const Value.absent(),
                Value<bool> autoTagActive = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => GroupsCompanion(
                id: id,
                name: name,
                icon: icon,
                colorToken: colorToken,
                kind: kind,
                startsAt: startsAt,
                endsAt: endsAt,
                autoTagActive: autoTagActive,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String icon,
                required String colorToken,
                required GroupKind kind,
                Value<int?> startsAt = const Value.absent(),
                Value<int?> endsAt = const Value.absent(),
                Value<bool> autoTagActive = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => GroupsCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                colorToken: colorToken,
                kind: kind,
                startsAt: startsAt,
                endsAt: endsAt,
                autoTagActive: autoTagActive,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GroupsTable, Group>(table),
                  $$GroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                groupCategoriesRefs = false,
                groupOverridesRefs = false,
                fundsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (groupCategoriesRefs) db.groupCategories,
                    if (groupOverridesRefs) db.groupOverrides,
                    if (fundsRefs) db.funds,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (groupCategoriesRefs)
                        await $_getPrefetchedDataByColumns<
                          Group,
                          $GroupsTable,
                          GroupCategory,
                          $GroupCategoriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._groupCategoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).groupCategoriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                      if (groupOverridesRefs)
                        await $_getPrefetchedDataByColumns<
                          Group,
                          $GroupsTable,
                          GroupOverride,
                          $GroupOverridesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._groupOverridesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).groupOverridesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                      if (fundsRefs)
                        await $_getPrefetchedDataByColumns<
                          Group,
                          $GroupsTable,
                          Fund,
                          $FundsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._fundsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(db, table, p0).fundsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'linked_group_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $GroupsTable,
      Group,
      $$GroupsTableFilterComposer,
      $$GroupsTableOrderingComposer,
      $$GroupsTableAnnotationComposer,
      $$GroupsTableCreateCompanionBuilder,
      $$GroupsTableUpdateCompanionBuilder,
      (Group, $$GroupsTableReferences),
      Group,
      PrefetchHooks Function({
        bool groupCategoriesRefs,
        bool groupOverridesRefs,
        bool fundsRefs,
      })
    >;
typedef $$GroupCategoriesTableCreateCompanionBuilder =
    GroupCategoriesCompanion Function({
      required int groupId,
      required int categoryId,
      Value<int> rowid,
    });
typedef $$GroupCategoriesTableUpdateCompanionBuilder =
    GroupCategoriesCompanion Function({
      Value<int> groupId,
      Value<int> categoryId,
      Value<int> rowid,
    });

final class $$GroupCategoriesTableReferences
    extends
        BaseReferences<_$PhoebeDatabase, $GroupCategoriesTable, GroupCategory> {
  $$GroupCategoriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GroupsTable _groupIdTable(_$PhoebeDatabase db) =>
      db.groups.createAlias('group_categories__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<int>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CategoriesTable _categoryIdTable(_$PhoebeDatabase db) => db.categories
      .createAlias('group_categories__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GroupCategoriesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $GroupCategoriesTable> {
  $$GroupCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupCategoriesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $GroupCategoriesTable> {
  $$GroupCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupCategoriesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $GroupCategoriesTable> {
  $$GroupCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupCategoriesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $GroupCategoriesTable,
          GroupCategory,
          $$GroupCategoriesTableFilterComposer,
          $$GroupCategoriesTableOrderingComposer,
          $$GroupCategoriesTableAnnotationComposer,
          $$GroupCategoriesTableCreateCompanionBuilder,
          $$GroupCategoriesTableUpdateCompanionBuilder,
          (GroupCategory, $$GroupCategoriesTableReferences),
          GroupCategory,
          PrefetchHooks Function({bool groupId, bool categoryId})
        > {
  $$GroupCategoriesTableTableManager(
    _$PhoebeDatabase db,
    $GroupCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> groupId = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroupCategoriesCompanion(
                groupId: groupId,
                categoryId: categoryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int groupId,
                required int categoryId,
                Value<int> rowid = const Value.absent(),
              }) => GroupCategoriesCompanion.insert(
                groupId: groupId,
                categoryId: categoryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GroupCategoriesTable, GroupCategory>(table),
                  $$GroupCategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false, categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (groupId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.groupId,
                        referencedTable: $$GroupCategoriesTableReferences
                            ._groupIdTable(db),
                        referencedColumn: $$GroupCategoriesTableReferences
                            ._groupIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$GroupCategoriesTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$GroupCategoriesTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GroupCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $GroupCategoriesTable,
      GroupCategory,
      $$GroupCategoriesTableFilterComposer,
      $$GroupCategoriesTableOrderingComposer,
      $$GroupCategoriesTableAnnotationComposer,
      $$GroupCategoriesTableCreateCompanionBuilder,
      $$GroupCategoriesTableUpdateCompanionBuilder,
      (GroupCategory, $$GroupCategoriesTableReferences),
      GroupCategory,
      PrefetchHooks Function({bool groupId, bool categoryId})
    >;
typedef $$GroupOverridesTableCreateCompanionBuilder =
    GroupOverridesCompanion Function({
      required int groupId,
      required int transactionId,
      required GroupOverrideMode mode,
      Value<int> rowid,
    });
typedef $$GroupOverridesTableUpdateCompanionBuilder =
    GroupOverridesCompanion Function({
      Value<int> groupId,
      Value<int> transactionId,
      Value<GroupOverrideMode> mode,
      Value<int> rowid,
    });

final class $$GroupOverridesTableReferences
    extends
        BaseReferences<_$PhoebeDatabase, $GroupOverridesTable, GroupOverride> {
  $$GroupOverridesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GroupsTable _groupIdTable(_$PhoebeDatabase db) =>
      db.groups.createAlias('group_overrides__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<int>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$PhoebeDatabase db) => db
      .transactions
      .createAlias('group_overrides__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager get transactionId {
    final $_column = $_itemColumn<int>('transaction_id')!;

    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GroupOverridesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $GroupOverridesTable> {
  $$GroupOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<GroupOverrideMode, GroupOverrideMode, String>
  get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupOverridesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $GroupOverridesTable> {
  $$GroupOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupOverridesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $GroupOverridesTable> {
  $$GroupOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<GroupOverrideMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupOverridesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $GroupOverridesTable,
          GroupOverride,
          $$GroupOverridesTableFilterComposer,
          $$GroupOverridesTableOrderingComposer,
          $$GroupOverridesTableAnnotationComposer,
          $$GroupOverridesTableCreateCompanionBuilder,
          $$GroupOverridesTableUpdateCompanionBuilder,
          (GroupOverride, $$GroupOverridesTableReferences),
          GroupOverride,
          PrefetchHooks Function({bool groupId, bool transactionId})
        > {
  $$GroupOverridesTableTableManager(
    _$PhoebeDatabase db,
    $GroupOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> groupId = const Value.absent(),
                Value<int> transactionId = const Value.absent(),
                Value<GroupOverrideMode> mode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroupOverridesCompanion(
                groupId: groupId,
                transactionId: transactionId,
                mode: mode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int groupId,
                required int transactionId,
                required GroupOverrideMode mode,
                Value<int> rowid = const Value.absent(),
              }) => GroupOverridesCompanion.insert(
                groupId: groupId,
                transactionId: transactionId,
                mode: mode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GroupOverridesTable, GroupOverride>(table),
                  $$GroupOverridesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false, transactionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (groupId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.groupId,
                        referencedTable: $$GroupOverridesTableReferences
                            ._groupIdTable(db),
                        referencedColumn: $$GroupOverridesTableReferences
                            ._groupIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (transactionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.transactionId,
                        referencedTable: $$GroupOverridesTableReferences
                            ._transactionIdTable(db),
                        referencedColumn: $$GroupOverridesTableReferences
                            ._transactionIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GroupOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $GroupOverridesTable,
      GroupOverride,
      $$GroupOverridesTableFilterComposer,
      $$GroupOverridesTableOrderingComposer,
      $$GroupOverridesTableAnnotationComposer,
      $$GroupOverridesTableCreateCompanionBuilder,
      $$GroupOverridesTableUpdateCompanionBuilder,
      (GroupOverride, $$GroupOverridesTableReferences),
      GroupOverride,
      PrefetchHooks Function({bool groupId, bool transactionId})
    >;
typedef $$FundsTableCreateCompanionBuilder = FundsCompanion Function({
  Value<int> id,
  required String name,
  required String icon,
  required String colorToken,
  Value<int?> targetPaise,
  Value<int?> targetDate,
  Value<int?> linkedGroupId,
  Value<SpendMode> spendMode,
  Value<int?> linkedAt,
  Value<bool> isArchived,
  Value<int> sortOrder,
});
typedef $$FundsTableUpdateCompanionBuilder = FundsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> icon,
  Value<String> colorToken,
  Value<int?> targetPaise,
  Value<int?> targetDate,
  Value<int?> linkedGroupId,
  Value<SpendMode> spendMode,
  Value<int?> linkedAt,
  Value<bool> isArchived,
  Value<int> sortOrder,
});

final class $$FundsTableReferences
    extends BaseReferences<_$PhoebeDatabase, $FundsTable, Fund> {
  $$FundsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GroupsTable _linkedGroupIdTable(_$PhoebeDatabase db) =>
      db.groups.createAlias('funds__linked_group_id__groups__id');

  $$GroupsTableProcessedTableManager? get linkedGroupId {
    final $_column = $_itemColumn<int>('linked_group_id');
    if ($_column == null) return null;
    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_linkedGroupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FundsTableFilterComposer
    extends Composer<_$PhoebeDatabase, $FundsTable> {
  $$FundsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetPaise => $composableBuilder(
    column: $table.targetPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SpendMode, SpendMode, String> get spendMode =>
      $composableBuilder(
        column: $table.spendMode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get linkedAt => $composableBuilder(
    column: $table.linkedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$GroupsTableFilterComposer get linkedGroupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedGroupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FundsTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $FundsTable> {
  $$FundsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetPaise => $composableBuilder(
    column: $table.targetPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spendMode => $composableBuilder(
    column: $table.spendMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get linkedAt => $composableBuilder(
    column: $table.linkedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroupsTableOrderingComposer get linkedGroupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedGroupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FundsTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $FundsTable> {
  $$FundsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get colorToken => $composableBuilder(
    column: $table.colorToken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetPaise => $composableBuilder(
    column: $table.targetPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SpendMode, String> get spendMode =>
      $composableBuilder(column: $table.spendMode, builder: (column) => column);

  GeneratedColumn<int> get linkedAt =>
      $composableBuilder(column: $table.linkedAt, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$GroupsTableAnnotationComposer get linkedGroupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.linkedGroupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FundsTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $FundsTable,
          Fund,
          $$FundsTableFilterComposer,
          $$FundsTableOrderingComposer,
          $$FundsTableAnnotationComposer,
          $$FundsTableCreateCompanionBuilder,
          $$FundsTableUpdateCompanionBuilder,
          (Fund, $$FundsTableReferences),
          Fund,
          PrefetchHooks Function({bool linkedGroupId})
        > {
  $$FundsTableTableManager(_$PhoebeDatabase db, $FundsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FundsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FundsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FundsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> colorToken = const Value.absent(),
                Value<int?> targetPaise = const Value.absent(),
                Value<int?> targetDate = const Value.absent(),
                Value<int?> linkedGroupId = const Value.absent(),
                Value<SpendMode> spendMode = const Value.absent(),
                Value<int?> linkedAt = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => FundsCompanion(
                id: id,
                name: name,
                icon: icon,
                colorToken: colorToken,
                targetPaise: targetPaise,
                targetDate: targetDate,
                linkedGroupId: linkedGroupId,
                spendMode: spendMode,
                linkedAt: linkedAt,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String icon,
                required String colorToken,
                Value<int?> targetPaise = const Value.absent(),
                Value<int?> targetDate = const Value.absent(),
                Value<int?> linkedGroupId = const Value.absent(),
                Value<SpendMode> spendMode = const Value.absent(),
                Value<int?> linkedAt = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => FundsCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                colorToken: colorToken,
                targetPaise: targetPaise,
                targetDate: targetDate,
                linkedGroupId: linkedGroupId,
                spendMode: spendMode,
                linkedAt: linkedAt,
                isArchived: isArchived,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FundsTable, Fund>(table),
                  $$FundsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({linkedGroupId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (linkedGroupId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.linkedGroupId,
                        referencedTable: $$FundsTableReferences
                            ._linkedGroupIdTable(db),
                        referencedColumn: $$FundsTableReferences
                            ._linkedGroupIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FundsTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $FundsTable,
      Fund,
      $$FundsTableFilterComposer,
      $$FundsTableOrderingComposer,
      $$FundsTableAnnotationComposer,
      $$FundsTableCreateCompanionBuilder,
      $$FundsTableUpdateCompanionBuilder,
      (Fund, $$FundsTableReferences),
      Fund,
      PrefetchHooks Function({bool linkedGroupId})
    >;
typedef $$FundEntriesTableCreateCompanionBuilder =
    FundEntriesCompanion Function({
      Value<int> id,
      required int fundId,
      required FundEntryType type,
      required int amountPaise,
      required int occurredAt,
      Value<int?> transactionId,
      Value<int?> counterpartFundId,
      Value<String> note,
      required int createdAt,
    });
typedef $$FundEntriesTableUpdateCompanionBuilder =
    FundEntriesCompanion Function({
      Value<int> id,
      Value<int> fundId,
      Value<FundEntryType> type,
      Value<int> amountPaise,
      Value<int> occurredAt,
      Value<int?> transactionId,
      Value<int?> counterpartFundId,
      Value<String> note,
      Value<int> createdAt,
    });

final class $$FundEntriesTableReferences
    extends BaseReferences<_$PhoebeDatabase, $FundEntriesTable, FundEntry> {
  $$FundEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FundsTable _fundIdTable(_$PhoebeDatabase db) =>
      db.funds.createAlias('fund_entries__fund_id__funds__id');

  $$FundsTableProcessedTableManager get fundId {
    final $_column = $_itemColumn<int>('fund_id')!;

    final manager = $$FundsTableTableManager(
      $_db,
      $_db.funds,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fundIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $TransactionsTable _transactionIdTable(_$PhoebeDatabase db) => db
      .transactions
      .createAlias('fund_entries__transaction_id__transactions__id');

  $$TransactionsTableProcessedTableManager? get transactionId {
    final $_column = $_itemColumn<int>('transaction_id');
    if ($_column == null) return null;
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_transactionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FundsTable _counterpartFundIdTable(_$PhoebeDatabase db) =>
      db.funds.createAlias('fund_entries__counterpart_fund_id__funds__id');

  $$FundsTableProcessedTableManager? get counterpartFundId {
    final $_column = $_itemColumn<int>('counterpart_fund_id');
    if ($_column == null) return null;
    final manager = $$FundsTableTableManager(
      $_db,
      $_db.funds,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_counterpartFundIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FundEntriesTableFilterComposer
    extends Composer<_$PhoebeDatabase, $FundEntriesTable> {
  $$FundEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FundEntryType, FundEntryType, String>
  get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$FundsTableFilterComposer get fundId {
    final $$FundsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fundId,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableFilterComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableFilterComposer get transactionId {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FundsTableFilterComposer get counterpartFundId {
    final $$FundsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartFundId,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableFilterComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FundEntriesTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $FundEntriesTable> {
  $$FundEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$FundsTableOrderingComposer get fundId {
    final $$FundsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fundId,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableOrderingComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableOrderingComposer get transactionId {
    final $$TransactionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableOrderingComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FundsTableOrderingComposer get counterpartFundId {
    final $$FundsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartFundId,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableOrderingComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FundEntriesTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $FundEntriesTable> {
  $$FundEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FundEntryType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => column,
  );

  GeneratedColumn<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$FundsTableAnnotationComposer get fundId {
    final $$FundsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fundId,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableAnnotationComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TransactionsTableAnnotationComposer get transactionId {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.transactionId,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FundsTableAnnotationComposer get counterpartFundId {
    final $$FundsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartFundId,
      referencedTable: $db.funds,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FundsTableAnnotationComposer(
            $db: $db,
            $table: $db.funds,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FundEntriesTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $FundEntriesTable,
          FundEntry,
          $$FundEntriesTableFilterComposer,
          $$FundEntriesTableOrderingComposer,
          $$FundEntriesTableAnnotationComposer,
          $$FundEntriesTableCreateCompanionBuilder,
          $$FundEntriesTableUpdateCompanionBuilder,
          (FundEntry, $$FundEntriesTableReferences),
          FundEntry,
          PrefetchHooks Function({
            bool fundId,
            bool transactionId,
            bool counterpartFundId,
          })
        > {
  $$FundEntriesTableTableManager(_$PhoebeDatabase db, $FundEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FundEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FundEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FundEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> fundId = const Value.absent(),
                Value<FundEntryType> type = const Value.absent(),
                Value<int> amountPaise = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<int?> transactionId = const Value.absent(),
                Value<int?> counterpartFundId = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => FundEntriesCompanion(
                id: id,
                fundId: fundId,
                type: type,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                transactionId: transactionId,
                counterpartFundId: counterpartFundId,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int fundId,
                required FundEntryType type,
                required int amountPaise,
                required int occurredAt,
                Value<int?> transactionId = const Value.absent(),
                Value<int?> counterpartFundId = const Value.absent(),
                Value<String> note = const Value.absent(),
                required int createdAt,
              }) => FundEntriesCompanion.insert(
                id: id,
                fundId: fundId,
                type: type,
                amountPaise: amountPaise,
                occurredAt: occurredAt,
                transactionId: transactionId,
                counterpartFundId: counterpartFundId,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FundEntriesTable, FundEntry>(table),
                  $$FundEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                fundId = false,
                transactionId = false,
                counterpartFundId = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (fundId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fundId,
                            referencedTable: $$FundEntriesTableReferences
                                ._fundIdTable(db),
                            referencedColumn: $$FundEntriesTableReferences
                                ._fundIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (transactionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.transactionId,
                            referencedTable: $$FundEntriesTableReferences
                                ._transactionIdTable(db),
                            referencedColumn: $$FundEntriesTableReferences
                                ._transactionIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (counterpartFundId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.counterpartFundId,
                            referencedTable: $$FundEntriesTableReferences
                                ._counterpartFundIdTable(db),
                            referencedColumn: $$FundEntriesTableReferences
                                ._counterpartFundIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$FundEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $FundEntriesTable,
      FundEntry,
      $$FundEntriesTableFilterComposer,
      $$FundEntriesTableOrderingComposer,
      $$FundEntriesTableAnnotationComposer,
      $$FundEntriesTableCreateCompanionBuilder,
      $$FundEntriesTableUpdateCompanionBuilder,
      (FundEntry, $$FundEntriesTableReferences),
      FundEntry,
      PrefetchHooks Function({
        bool fundId,
        bool transactionId,
        bool counterpartFundId,
      })
    >;
typedef $$SyncStateTableCreateCompanionBuilder = SyncStateCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncStateTableUpdateCompanionBuilder = SyncStateCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncStateTableFilterComposer
    extends Composer<_$PhoebeDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateTableOrderingComposer
    extends Composer<_$PhoebeDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateTableAnnotationComposer
    extends Composer<_$PhoebeDatabase, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncStateTableTableManager
    extends
        RootTableManager<
          _$PhoebeDatabase,
          $SyncStateTable,
          SyncStateData,
          $$SyncStateTableFilterComposer,
          $$SyncStateTableOrderingComposer,
          $$SyncStateTableAnnotationComposer,
          $$SyncStateTableCreateCompanionBuilder,
          $$SyncStateTableUpdateCompanionBuilder,
          (
            SyncStateData,
            BaseReferences<_$PhoebeDatabase, $SyncStateTable, SyncStateData>,
          ),
          SyncStateData,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableManager(_$PhoebeDatabase db, $SyncStateTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncStateCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SyncStateCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateTable, SyncStateData>(table),
                  BaseReferences<
                    _$PhoebeDatabase,
                    $SyncStateTable,
                    SyncStateData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateTableProcessedTableManager =
    ProcessedTableManager<
      _$PhoebeDatabase,
      $SyncStateTable,
      SyncStateData,
      $$SyncStateTableFilterComposer,
      $$SyncStateTableOrderingComposer,
      $$SyncStateTableAnnotationComposer,
      $$SyncStateTableCreateCompanionBuilder,
      $$SyncStateTableUpdateCompanionBuilder,
      (
        SyncStateData,
        BaseReferences<_$PhoebeDatabase, $SyncStateTable, SyncStateData>,
      ),
      SyncStateData,
      PrefetchHooks Function()
    >;

class $PhoebeDatabaseManager {
  final _$PhoebeDatabase _db;
  $PhoebeDatabaseManager(this._db);
  $$CreditLinesTableTableManager get creditLines =>
      $$CreditLinesTableTableManager(_db, _db.creditLines);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$AccountCardsTableTableManager get accountCards =>
      $$AccountCardsTableTableManager(_db, _db.accountCards);
  $$RawEventsTableTableManager get rawEvents =>
      $$RawEventsTableTableManager(_db, _db.rawEvents);
  $$OwedMarksTableTableManager get owedMarks =>
      $$OwedMarksTableTableManager(_db, _db.owedMarks);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$MerchantsTableTableManager get merchants =>
      $$MerchantsTableTableManager(_db, _db.merchants);
  $$MerchantRulesTableTableManager get merchantRules =>
      $$MerchantRulesTableTableManager(_db, _db.merchantRules);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$TransactionSourcesTableTableManager get transactionSources =>
      $$TransactionSourcesTableTableManager(_db, _db.transactionSources);
  $$TransferLinksTableTableManager get transferLinks =>
      $$TransferLinksTableTableManager(_db, _db.transferLinks);
  $$BudgetsTableTableManager get budgets =>
      $$BudgetsTableTableManager(_db, _db.budgets);
  $$GroupsTableTableManager get groups =>
      $$GroupsTableTableManager(_db, _db.groups);
  $$GroupCategoriesTableTableManager get groupCategories =>
      $$GroupCategoriesTableTableManager(_db, _db.groupCategories);
  $$GroupOverridesTableTableManager get groupOverrides =>
      $$GroupOverridesTableTableManager(_db, _db.groupOverrides);
  $$FundsTableTableManager get funds =>
      $$FundsTableTableManager(_db, _db.funds);
  $$FundEntriesTableTableManager get fundEntries =>
      $$FundEntriesTableTableManager(_db, _db.fundEntries);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
}
