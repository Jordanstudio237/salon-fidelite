import 'dart:convert';

enum UserRole { none, salonManager, superAdmin }

enum BusinessSector {
  coiffure('Coiffure'),
  barbier('Barbier'),
  beaute('Beauté & Esthétique'),
  soins('Soins & Spa'),
  onglerie('Onglerie'),
  mixte('Coiffure & Soins');

  const BusinessSector(this.label);
  final String label;

  static BusinessSector fromName(String? raw) {
    return BusinessSector.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => BusinessSector.coiffure,
    );
  }
}

enum LoyaltyMode {
  both('Points + Visites'),
  pointsOnly('Points uniquement'),
  visitsOnly('Visites gratuites');

  const LoyaltyMode(this.label);
  final String label;

  static LoyaltyMode fromName(String? raw) {
    return LoyaltyMode.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => LoyaltyMode.both,
    );
  }
}

enum PaymentMethod {
  especes('Espèces'),
  mobileMoney('Mobile Money'),
  carte('Carte');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromName(String? raw) {
    return PaymentMethod.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => PaymentMethod.especes,
    );
  }
}

class LoyaltyRules {
  const LoyaltyRules({
    this.mode = LoyaltyMode.both,
    this.pointsPerVisit = 10,
    this.pointsRewardThreshold = 50,
    this.visitsForFreeService = 3,
    this.referralBonusReferrer = 10,
    this.referralBonusNewClient = 10,
    this.familySharedPoints = true,
  });

  final LoyaltyMode mode;
  final int pointsPerVisit;
  final int pointsRewardThreshold;
  final int visitsForFreeService;
  final int referralBonusReferrer;
  final int referralBonusNewClient;
  final bool familySharedPoints;

  LoyaltyRules copyWith({
    LoyaltyMode? mode,
    int? pointsPerVisit,
    int? pointsRewardThreshold,
    int? visitsForFreeService,
    int? referralBonusReferrer,
    int? referralBonusNewClient,
    bool? familySharedPoints,
  }) {
    return LoyaltyRules(
      mode: mode ?? this.mode,
      pointsPerVisit: pointsPerVisit ?? this.pointsPerVisit,
      pointsRewardThreshold:
          pointsRewardThreshold ?? this.pointsRewardThreshold,
      visitsForFreeService: visitsForFreeService ?? this.visitsForFreeService,
      referralBonusReferrer:
          referralBonusReferrer ?? this.referralBonusReferrer,
      referralBonusNewClient:
          referralBonusNewClient ?? this.referralBonusNewClient,
      familySharedPoints: familySharedPoints ?? this.familySharedPoints,
    );
  }

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'pointsPerVisit': pointsPerVisit,
    'pointsRewardThreshold': pointsRewardThreshold,
    'visitsForFreeService': visitsForFreeService,
    'referralBonusReferrer': referralBonusReferrer,
    'referralBonusNewClient': referralBonusNewClient,
    'familySharedPoints': familySharedPoints,
  };

  factory LoyaltyRules.fromJson(Map<String, dynamic> json) {
    return LoyaltyRules(
      mode: LoyaltyMode.fromName(json['mode'] as String?),
      pointsPerVisit: json['pointsPerVisit'] as int? ?? 10,
      pointsRewardThreshold: json['pointsRewardThreshold'] as int? ?? 50,
      visitsForFreeService: json['visitsForFreeService'] as int? ?? 3,
      referralBonusReferrer: json['referralBonusReferrer'] as int? ?? 10,
      referralBonusNewClient: json['referralBonusNewClient'] as int? ?? 10,
      familySharedPoints: json['familySharedPoints'] as bool? ?? true,
    );
  }
}

class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.priceFcfa,
    required this.durationMinutes,
    required this.pointsOverride,
  });

  final String id;
  final String name;
  final int priceFcfa;
  final int durationMinutes;

  /// When null, uses [LoyaltyRules.pointsPerVisit].
  final int? pointsOverride;

  ServiceItem copyWith({
    String? name,
    int? priceFcfa,
    int? durationMinutes,
    int? pointsOverride,
    bool clearPointsOverride = false,
  }) {
    return ServiceItem(
      id: id,
      name: name ?? this.name,
      priceFcfa: priceFcfa ?? this.priceFcfa,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      pointsOverride: clearPointsOverride
          ? null
          : (pointsOverride ?? this.pointsOverride),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'priceFcfa': priceFcfa,
    'durationMinutes': durationMinutes,
    'pointsOverride': pointsOverride,
  };

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    return ServiceItem(
      id: json['id'] as String,
      name: json['name'] as String,
      priceFcfa: json['priceFcfa'] as int,
      durationMinutes: json['durationMinutes'] as int? ?? 30,
      pointsOverride: json['pointsOverride'] as int?,
    );
  }
}

class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.relation,
    this.visitsCount = 0,
    this.pointsBalance = 0,
    this.freeRewardsReady = 0,
  });

  final String id;
  final String name;
  final String relation;
  final int visitsCount;
  final int pointsBalance;
  final int freeRewardsReady;

  FamilyMember copyWith({
    String? name,
    String? relation,
    int? visitsCount,
    int? pointsBalance,
    int? freeRewardsReady,
  }) {
    return FamilyMember(
      id: id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      visitsCount: visitsCount ?? this.visitsCount,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      freeRewardsReady: freeRewardsReady ?? this.freeRewardsReady,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'relation': relation,
    'visitsCount': visitsCount,
    'pointsBalance': pointsBalance,
    'freeRewardsReady': freeRewardsReady,
  };

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    return FamilyMember(
      id: json['id'] as String,
      name: json['name'] as String,
      relation: json['relation'] as String? ?? 'Enfant',
      visitsCount: json['visitsCount'] as int? ?? 0,
      pointsBalance: json['pointsBalance'] as int? ?? 0,
      freeRewardsReady: json['freeRewardsReady'] as int? ?? 0,
    );
  }
}

class ClientProfile {
  const ClientProfile({
    required this.id,
    required this.memberCode,
    required this.name,
    this.nickname = '',
    this.phoneLast4 = '',
    this.phoneFull = '',
    this.note = '',
    this.referredByClientId,
    this.totalVisits = 0,
    this.cycleVisits = 0,
    this.pointsBalance = 0,
    this.lifetimePoints = 0,
    this.freeRewardsReady = 0,
    this.familyMembers = const [],
    required this.createdAt,
    required this.lastVisitAt,
  });

  final String id;
  final String memberCode;
  final String name;
  final String nickname;
  final String phoneLast4;
  final String phoneFull;
  final String note;
  final String? referredByClientId;
  final int totalVisits;
  final int cycleVisits;
  final int pointsBalance;
  final int lifetimePoints;
  final int freeRewardsReady;
  final List<FamilyMember> familyMembers;
  final DateTime createdAt;
  final DateTime lastVisitAt;

  ClientProfile copyWith({
    String? name,
    String? nickname,
    String? phoneLast4,
    String? phoneFull,
    String? note,
    int? totalVisits,
    int? cycleVisits,
    int? pointsBalance,
    int? lifetimePoints,
    int? freeRewardsReady,
    List<FamilyMember>? familyMembers,
    DateTime? lastVisitAt,
  }) {
    return ClientProfile(
      id: id,
      memberCode: memberCode,
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      phoneLast4: phoneLast4 ?? this.phoneLast4,
      phoneFull: phoneFull ?? this.phoneFull,
      note: note ?? this.note,
      referredByClientId: referredByClientId,
      totalVisits: totalVisits ?? this.totalVisits,
      cycleVisits: cycleVisits ?? this.cycleVisits,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      lifetimePoints: lifetimePoints ?? this.lifetimePoints,
      freeRewardsReady: freeRewardsReady ?? this.freeRewardsReady,
      familyMembers: familyMembers ?? this.familyMembers,
      createdAt: createdAt,
      lastVisitAt: lastVisitAt ?? this.lastVisitAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'memberCode': memberCode,
    'name': name,
    'nickname': nickname,
    'phoneLast4': phoneLast4,
    'phoneFull': phoneFull,
    'note': note,
    'referredByClientId': referredByClientId,
    'totalVisits': totalVisits,
    'cycleVisits': cycleVisits,
    'pointsBalance': pointsBalance,
    'lifetimePoints': lifetimePoints,
    'freeRewardsReady': freeRewardsReady,
    'familyMembers': familyMembers.map((e) => e.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'lastVisitAt': lastVisitAt.toIso8601String(),
  };

  factory ClientProfile.fromJson(Map<String, dynamic> json) {
    return ClientProfile(
      id: json['id'] as String,
      memberCode: json['memberCode'] as String,
      name: json['name'] as String,
      nickname: json['nickname'] as String? ?? '',
      phoneLast4: json['phoneLast4'] as String? ?? '',
      phoneFull: json['phoneFull'] as String? ?? '',
      note: json['note'] as String? ?? '',
      referredByClientId: json['referredByClientId'] as String?,
      totalVisits: json['totalVisits'] as int? ?? 0,
      cycleVisits: json['cycleVisits'] as int? ?? 0,
      pointsBalance: json['pointsBalance'] as int? ?? 0,
      lifetimePoints: json['lifetimePoints'] as int? ?? 0,
      freeRewardsReady: json['freeRewardsReady'] as int? ?? 0,
      familyMembers: (json['familyMembers'] as List<dynamic>? ?? [])
          .map((e) => FamilyMember.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastVisitAt: DateTime.parse(json['lastVisitAt'] as String),
    );
  }
}

class SaleRecord {
  const SaleRecord({
    required this.id,
    this.clientId,
    required this.clientLabel,
    this.familyMemberName,
    required this.serviceName,
    required this.amountFcfa,
    required this.pointsEarned,
    required this.paymentMethod,
    required this.createdAt,
    this.isRewardUsed = false,
  });

  final String id;
  final String? clientId;
  final String clientLabel;
  final String? familyMemberName;
  final String serviceName;
  final int amountFcfa;
  final int pointsEarned;
  final PaymentMethod paymentMethod;
  final DateTime createdAt;
  final bool isRewardUsed;

  Map<String, dynamic> toJson() => {
    'id': id,
    'clientId': clientId,
    'clientLabel': clientLabel,
    'familyMemberName': familyMemberName,
    'serviceName': serviceName,
    'amountFcfa': amountFcfa,
    'pointsEarned': pointsEarned,
    'paymentMethod': paymentMethod.name,
    'createdAt': createdAt.toIso8601String(),
    'isRewardUsed': isRewardUsed,
  };

  factory SaleRecord.fromJson(Map<String, dynamic> json) {
    return SaleRecord(
      id: json['id'] as String,
      clientId: json['clientId'] as String?,
      clientLabel: json['clientLabel'] as String,
      familyMemberName: json['familyMemberName'] as String?,
      serviceName: json['serviceName'] as String,
      amountFcfa: json['amountFcfa'] as int,
      pointsEarned: json['pointsEarned'] as int? ?? 0,
      paymentMethod: PaymentMethod.fromName(json['paymentMethod'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String),
      isRewardUsed: json['isRewardUsed'] as bool? ?? false,
    );
  }
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.amountFcfa,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final int amountFcfa;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'amountFcfa': amountFcfa,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) {
    return ExpenseRecord(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String? ?? 'Autre',
      amountFcfa: json['amountFcfa'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class SalonTenant {
  const SalonTenant({
    required this.id,
    required this.name,
    required this.city,
    required this.sector,
    required this.brandColorValue,
    required this.logoKey,
    required this.managerPin,
    required this.isActive,
    required this.rules,
    required this.services,
    required this.clients,
    required this.sales,
    required this.expenses,
    required this.nextMemberNumber,
    this.adminNote = '',
  });

  /// Controlled exclusively by Super Admin.
  final String id;
  final String name;
  final String city;
  final BusinessSector sector;
  final int brandColorValue;
  final String logoKey;
  final String managerPin;
  final bool isActive;
  final String adminNote;

  /// Controlled by the salon manager.
  final LoyaltyRules rules;
  final List<ServiceItem> services;
  final List<ClientProfile> clients;
  final List<SaleRecord> sales;
  final List<ExpenseRecord> expenses;
  final int nextMemberNumber;

  SalonTenant copyWith({
    String? name,
    String? city,
    BusinessSector? sector,
    int? brandColorValue,
    String? logoKey,
    String? managerPin,
    bool? isActive,
    String? adminNote,
    LoyaltyRules? rules,
    List<ServiceItem>? services,
    List<ClientProfile>? clients,
    List<SaleRecord>? sales,
    List<ExpenseRecord>? expenses,
    int? nextMemberNumber,
  }) {
    return SalonTenant(
      id: id,
      name: name ?? this.name,
      city: city ?? this.city,
      sector: sector ?? this.sector,
      brandColorValue: brandColorValue ?? this.brandColorValue,
      logoKey: logoKey ?? this.logoKey,
      managerPin: managerPin ?? this.managerPin,
      isActive: isActive ?? this.isActive,
      adminNote: adminNote ?? this.adminNote,
      rules: rules ?? this.rules,
      services: services ?? this.services,
      clients: clients ?? this.clients,
      sales: sales ?? this.sales,
      expenses: expenses ?? this.expenses,
      nextMemberNumber: nextMemberNumber ?? this.nextMemberNumber,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'city': city,
    'sector': sector.name,
    'brandColorValue': brandColorValue,
    'logoKey': logoKey,
    'managerPin': managerPin,
    'isActive': isActive,
    'adminNote': adminNote,
    'rules': rules.toJson(),
    'services': services.map((e) => e.toJson()).toList(),
    'clients': clients.map((e) => e.toJson()).toList(),
    'sales': sales.map((e) => e.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'nextMemberNumber': nextMemberNumber,
  };

  factory SalonTenant.fromJson(Map<String, dynamic> json) {
    return SalonTenant(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String? ?? 'Douala',
      sector: BusinessSector.fromName(json['sector'] as String?),
      brandColorValue: json['brandColorValue'] as int? ?? 0xFF2B211B,
      logoKey: json['logoKey'] as String? ?? 'scissors',
      managerPin: json['managerPin'] as String? ?? '1234',
      isActive: json['isActive'] as bool? ?? true,
      adminNote: json['adminNote'] as String? ?? '',
      rules: LoyaltyRules.fromJson(
        (json['rules'] as Map<String, dynamic>?) ?? const {},
      ),
      services: (json['services'] as List<dynamic>? ?? [])
          .map((e) => ServiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      clients: (json['clients'] as List<dynamic>? ?? [])
          .map((e) => ClientProfile.fromJson(e as Map<String, dynamic>))
          .toList(),
      sales: (json['sales'] as List<dynamic>? ?? [])
          .map((e) => SaleRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      expenses: (json['expenses'] as List<dynamic>? ?? [])
          .map((e) => ExpenseRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextMemberNumber: json['nextMemberNumber'] as int? ?? 100,
    );
  }
}

class AppDatabase {
  const AppDatabase({
    required this.activeSalonId,
    required this.salons,
    required this.superAdminUsername,
    required this.superAdminPasswordHash,
  });

  final String activeSalonId;
  final List<SalonTenant> salons;
  final String superAdminUsername;
  final String superAdminPasswordHash;

  SalonTenant get activeSalon {
    return salons.firstWhere(
      (s) => s.id == activeSalonId,
      orElse: () => salons.first,
    );
  }

  AppDatabase copyWith({
    String? activeSalonId,
    List<SalonTenant>? salons,
    String? superAdminPasswordHash,
  }) {
    return AppDatabase(
      activeSalonId: activeSalonId ?? this.activeSalonId,
      salons: salons ?? this.salons,
      superAdminUsername: superAdminUsername,
      superAdminPasswordHash:
          superAdminPasswordHash ?? this.superAdminPasswordHash,
    );
  }

  String toRawJson() => jsonEncode({
    'activeSalonId': activeSalonId,
    'superAdminUsername': superAdminUsername,
    'superAdminPasswordHash': superAdminPasswordHash,
    'salons': salons.map((e) => e.toJson()).toList(),
  });

  factory AppDatabase.fromRawJson(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return AppDatabase(
      activeSalonId: json['activeSalonId'] as String,
      superAdminUsername: json['superAdminUsername'] as String? ?? 'Jordan',
      superAdminPasswordHash:
          json['superAdminPasswordHash'] as String? ?? '',
      salons: (json['salons'] as List<dynamic>)
          .map((e) => SalonTenant.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

String formatFcfa(int amount) {
  final negative = amount < 0;
  final abs = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < abs.length; i++) {
    final fromEnd = abs.length - i;
    buffer.write(abs[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) {
      buffer.write(' ');
    }
  }
  return '${negative ? '-' : ''}$buffer FCFA';
}

String formatShortDate(DateTime date) {
  const months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

String formatDateTimeShort(DateTime date) {
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return '${formatShortDate(date)} • ${hh}h$mm';
}

/// Lightweight deterministic hash for local prototype credential storage.
/// In production with Firebase, replace with Firebase Auth.
String localHash(String input) {
  const salt = 'jordan_loyalty_local_v2';
  final combined = '$salt::$input';
  var h1 = 0x811c9dc5;
  var h2 = 0x01000193;
  for (var i = 0; i < combined.length; i++) {
    final c = combined.codeUnitAt(i);
    h1 ^= c;
    h1 = (h1 * 0x01000193) & 0x7fffffff;
    h2 = ((h2 << 5) - h2 + c + i) & 0x7fffffff;
  }
  return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
}
