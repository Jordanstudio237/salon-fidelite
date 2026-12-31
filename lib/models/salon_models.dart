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

enum SubscriptionPlan {
  trial('Essai gratuit', 0),
  standard('Standard', 5000),
  pro('Pro', 10000);

  const SubscriptionPlan(this.label, this.monthlyPriceFcfa);
  final String label;
  final int monthlyPriceFcfa;

  static SubscriptionPlan fromName(String? raw) {
    return SubscriptionPlan.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => SubscriptionPlan.trial,
    );
  }
}

enum SubscriptionStatus {
  active('Actif'),
  expiringSoon('Expire bientôt'),
  expired('Expiré'),
  suspended('Suspendu');

  const SubscriptionStatus(this.label);
  final String label;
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

class StockItem {
  const StockItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.minAlertQty,
    required this.buyPriceFcfa,
    required this.sellPriceFcfa,
  });

  final String id;
  final String name;
  final String category;
  final int quantity;
  final int minAlertQty;
  final int buyPriceFcfa;
  final int sellPriceFcfa;

  bool get isLowStock => quantity <= minAlertQty;
  int get totalValueFcfa => quantity * buyPriceFcfa;

  StockItem copyWith({
    String? name,
    String? category,
    int? quantity,
    int? minAlertQty,
    int? buyPriceFcfa,
    int? sellPriceFcfa,
  }) {
    return StockItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      minAlertQty: minAlertQty ?? this.minAlertQty,
      buyPriceFcfa: buyPriceFcfa ?? this.buyPriceFcfa,
      sellPriceFcfa: sellPriceFcfa ?? this.sellPriceFcfa,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'quantity': quantity,
    'minAlertQty': minAlertQty,
    'buyPriceFcfa': buyPriceFcfa,
    'sellPriceFcfa': sellPriceFcfa,
  };

  factory StockItem.fromJson(Map<String, dynamic> json) {
    return StockItem(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'Produits',
      quantity: json['quantity'] as int? ?? 0,
      minAlertQty: json['minAlertQty'] as int? ?? 2,
      buyPriceFcfa: json['buyPriceFcfa'] as int? ?? 0,
      sellPriceFcfa: json['sellPriceFcfa'] as int? ?? 0,
    );
  }
}

class PromoBanner {
  const PromoBanner({
    required this.id,
    required this.title,
    required this.message,
    required this.ctaLabel,
    this.targetSector,
    this.isActive = true,
    this.accentColorValue = 0xFF1E5F4E,
  });

  final String id;
  final String title;
  final String message;
  final String ctaLabel;

  /// Null means shown to ALL salons.
  final BusinessSector? targetSector;
  final bool isActive;
  final int accentColorValue;

  bool appliesTo(SalonTenant salon) {
    if (!isActive) return false;
    if (targetSector == null) return true;
    return targetSector == salon.sector;
  }

  PromoBanner copyWith({
    String? title,
    String? message,
    String? ctaLabel,
    BusinessSector? targetSector,
    bool clearTargetSector = false,
    bool? isActive,
    int? accentColorValue,
  }) {
    return PromoBanner(
      id: id,
      title: title ?? this.title,
      message: message ?? this.message,
      ctaLabel: ctaLabel ?? this.ctaLabel,
      targetSector: clearTargetSector
          ? null
          : (targetSector ?? this.targetSector),
      isActive: isActive ?? this.isActive,
      accentColorValue: accentColorValue ?? this.accentColorValue,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'ctaLabel': ctaLabel,
    'targetSector': targetSector?.name,
    'isActive': isActive,
    'accentColorValue': accentColorValue,
  };

  factory PromoBanner.fromJson(Map<String, dynamic> json) {
    final sectorRaw = json['targetSector'] as String?;
    return PromoBanner(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      ctaLabel: json['ctaLabel'] as String? ?? 'Contacter le support',
      targetSector: sectorRaw == null
          ? null
          : BusinessSector.fromName(sectorRaw),
      isActive: json['isActive'] as bool? ?? true,
      accentColorValue: json['accentColorValue'] as int? ?? 0xFF1E5F4E,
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
    this.staffName = '',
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
  final String staffName;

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
    if (staffName.isNotEmpty) 'staffName': staffName,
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
      staffName: (json['staffName'] as String? ?? '').trim(),
    );
  }
}

class ActivityLogEntry {
  const ActivityLogEntry({
    required this.id,
    required this.action,
    required this.actor,
    required this.createdAt,
  });

  final String id;
  final String action;
  final String actor;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'action': action,
    'actor': actor,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ActivityLogEntry.fromJson(Map<String, dynamic> json) {
    return ActivityLogEntry(
      id: json['id'] as String? ?? '',
      action: json['action'] as String? ?? '',
      actor: json['actor'] as String? ?? 'Gérant',
      createdAt: json['createdAt'] is String
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

class AppointmentRecord {
  const AppointmentRecord({
    required this.id,
    required this.clientName,
    this.phone = '',
    required this.serviceName,
    required this.timeLabel,
    this.isDone = false,
  });

  final String id;
  final String clientName;
  final String phone;
  final String serviceName;
  final String timeLabel;
  final bool isDone;

  AppointmentRecord copyWith({bool? isDone}) {
    return AppointmentRecord(
      id: id,
      clientName: clientName,
      phone: phone,
      serviceName: serviceName,
      timeLabel: timeLabel,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'clientName': clientName,
    if (phone.isNotEmpty) 'phone': phone,
    'serviceName': serviceName,
    'timeLabel': timeLabel,
    'isDone': isDone,
  };

  factory AppointmentRecord.fromJson(Map<String, dynamic> json) {
    return AppointmentRecord(
      id: json['id'] as String,
      clientName: json['clientName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      serviceName: json['serviceName'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      isDone: json['isDone'] as bool? ?? false,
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

class PaymentSettings {
  const PaymentSettings({
    this.enableCash = true,
    this.enableMobileMoney = false,
    this.enableCard = false,
  });

  final bool enableCash;
  final bool enableMobileMoney;
  final bool enableCard;

  bool isEnabled(PaymentMethod method) {
    return switch (method) {
      PaymentMethod.especes => enableCash,
      PaymentMethod.mobileMoney => enableMobileMoney,
      PaymentMethod.carte => enableCard,
    };
  }

  List<PaymentMethod> get activeMethods {
    final list = <PaymentMethod>[
      if (enableCash) PaymentMethod.especes,
      if (enableMobileMoney) PaymentMethod.mobileMoney,
      if (enableCard) PaymentMethod.carte,
    ];
    return list.isEmpty ? const [PaymentMethod.especes] : list;
  }

  PaymentSettings copyWith({
    bool? enableCash,
    bool? enableMobileMoney,
    bool? enableCard,
  }) {
    return PaymentSettings(
      enableCash: enableCash ?? this.enableCash,
      enableMobileMoney: enableMobileMoney ?? this.enableMobileMoney,
      enableCard: enableCard ?? this.enableCard,
    );
  }

  Map<String, dynamic> toJson() => {
    'enableCash': enableCash,
    'enableMobileMoney': enableMobileMoney,
    'enableCard': enableCard,
  };

  factory PaymentSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PaymentSettings();
    return PaymentSettings(
      enableCash: json['enableCash'] as bool? ?? true,
      enableMobileMoney: json['enableMobileMoney'] as bool? ?? false,
      enableCard: json['enableCard'] as bool? ?? false,
    );
  }
}

class SalonTenant {
  const SalonTenant({
    required this.id,
    required this.name,
    required this.city,
    this.latitude,
    this.longitude,
    required this.sector,
    required this.brandColorValue,
    required this.logoKey,
    this.logoBase64,
    this.specialtyKeys = const [],
    required this.managerPin,
    this.managerPhone = '',
    required this.isActive,
    required this.plan,
    required this.subscriptionExpiresAt,
    required this.rules,
    required this.services,
    required this.clients,
    required this.sales,
    required this.expenses,
    this.stock = const [],
    this.staffMembers = const [],
    this.appointments = const [],
    this.activityLogs = const [],
    this.dailyRevenueGoalFcfa = 0,
    this.managerQuickPin = '',
    this.paymentSettings = const PaymentSettings(),
    this.isDemoData = false,
    required this.nextMemberNumber,
    this.adminNote = '',
    this.isDeleted = false,
    this.deletedAt,
  });

  /// Self-customizable by the salon manager.
  final String id;
  final String name;
  final String city;
  final double? latitude;
  final double? longitude;
  final BusinessSector sector;
  final int brandColorValue;
  final String logoKey;

  /// Optional custom imported logo encoded as Base64 bytes (works offline).
  final String? logoBase64;
  final List<String> specialtyKeys;
  final String managerPin;
  final String managerPhone;

  /// Controlled EXCLUSIVELY by Super Admin (remote SaaS billing & lock).
  final bool isActive;
  final SubscriptionPlan plan;
  final DateTime subscriptionExpiresAt;
  final String adminNote;
  final bool isDeleted;
  final DateTime? deletedAt;

  /// Salon operations.
  final LoyaltyRules rules;
  final List<ServiceItem> services;
  final List<ClientProfile> clients;
  final List<SaleRecord> sales;
  final List<ExpenseRecord> expenses;
  final List<StockItem> stock;
  final List<String> staffMembers;
  final List<AppointmentRecord> appointments;
  final List<ActivityLogEntry> activityLogs;
  final int dailyRevenueGoalFcfa;
  final String managerQuickPin;
  final PaymentSettings paymentSettings;
  final bool isDemoData;
  final int nextMemberNumber;

  bool get hasCoordinates => latitude != null && longitude != null;

  int get daysUntilExpiry {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final exp = DateTime(
      subscriptionExpiresAt.year,
      subscriptionExpiresAt.month,
      subscriptionExpiresAt.day,
    );
    return exp.difference(today).inDays;
  }

  SubscriptionStatus get subscriptionStatus {
    if (!isActive) return SubscriptionStatus.suspended;
    final days = daysUntilExpiry;
    if (days < 0) return SubscriptionStatus.expired;
    if (days <= 5) return SubscriptionStatus.expiringSoon;
    return SubscriptionStatus.active;
  }

  bool get isLocked =>
      subscriptionStatus == SubscriptionStatus.suspended ||
      subscriptionStatus == SubscriptionStatus.expired;

  int get lowStockCount => stock.where((item) => item.isLowStock).length;

  int get totalStockValueFcfa =>
      stock.fold<int>(0, (sum, item) => sum + item.totalValueFcfa);

  SalonTenant copyWith({
    String? name,
    String? city,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    BusinessSector? sector,
    int? brandColorValue,
    String? logoKey,
    String? logoBase64,
    bool clearLogoBase64 = false,
    List<String>? specialtyKeys,
    String? managerPin,
    String? managerPhone,
    bool? isActive,
    SubscriptionPlan? plan,
    DateTime? subscriptionExpiresAt,
    String? adminNote,
    bool? isDeleted,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    LoyaltyRules? rules,
    List<ServiceItem>? services,
    List<ClientProfile>? clients,
    List<SaleRecord>? sales,
    List<ExpenseRecord>? expenses,
    List<StockItem>? stock,
    List<String>? staffMembers,
    List<AppointmentRecord>? appointments,
    List<ActivityLogEntry>? activityLogs,
    int? dailyRevenueGoalFcfa,
    String? managerQuickPin,
    PaymentSettings? paymentSettings,
    bool? isDemoData,
    int? nextMemberNumber,
  }) {
    return SalonTenant(
      id: id,
      name: name ?? this.name,
      city: city ?? this.city,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      sector: sector ?? this.sector,
      brandColorValue: brandColorValue ?? this.brandColorValue,
      logoKey: logoKey ?? this.logoKey,
      logoBase64: clearLogoBase64 ? null : (logoBase64 ?? this.logoBase64),
      specialtyKeys: specialtyKeys ?? this.specialtyKeys,
      managerPin: managerPin ?? this.managerPin,
      managerPhone: managerPhone ?? this.managerPhone,
      isActive: isActive ?? this.isActive,
      plan: plan ?? this.plan,
      subscriptionExpiresAt:
          subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      adminNote: adminNote ?? this.adminNote,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      rules: rules ?? this.rules,
      services: services ?? this.services,
      clients: clients ?? this.clients,
      sales: sales ?? this.sales,
      expenses: expenses ?? this.expenses,
      stock: stock ?? this.stock,
      staffMembers: staffMembers ?? this.staffMembers,
      appointments: appointments ?? this.appointments,
      activityLogs: activityLogs ?? this.activityLogs,
      dailyRevenueGoalFcfa: dailyRevenueGoalFcfa ?? this.dailyRevenueGoalFcfa,
      managerQuickPin: managerQuickPin ?? this.managerQuickPin,
      paymentSettings: paymentSettings ?? this.paymentSettings,
      isDemoData: isDemoData ?? this.isDemoData,
      nextMemberNumber: nextMemberNumber ?? this.nextMemberNumber,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'city': city,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    'sector': sector.name,
    'brandColorValue': brandColorValue,
    'logoKey': logoKey,
    'logoBase64': logoBase64,
    if (specialtyKeys.isNotEmpty) 'specialtyKeys': specialtyKeys,
    'managerPin': managerPin,
    'managerPhone': managerPhone,
    'isActive': isActive,
    'plan': plan.name,
    'subscriptionExpiresAt': subscriptionExpiresAt.toIso8601String(),
    'adminNote': adminNote,
    if (isDeleted) 'isDeleted': true,
    if (deletedAt != null) 'deletedAt': deletedAt!.toIso8601String(),
    'rules': rules.toJson(),
    'services': services.map((e) => e.toJson()).toList(),
    'clients': clients.map((e) => e.toJson()).toList(),
    'sales': sales.map((e) => e.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'stock': stock.map((e) => e.toJson()).toList(),
    if (staffMembers.isNotEmpty) 'staffMembers': staffMembers,
    if (appointments.isNotEmpty)
      'appointments': appointments.map((e) => e.toJson()).toList(),
    if (activityLogs.isNotEmpty)
      'activityLogs': activityLogs.map((e) => e.toJson()).toList(),
    if (dailyRevenueGoalFcfa > 0) 'dailyRevenueGoalFcfa': dailyRevenueGoalFcfa,
    if (managerQuickPin.isNotEmpty) 'managerQuickPin': managerQuickPin,
    'paymentSettings': paymentSettings.toJson(),
    'isDemoData': isDemoData,
    'nextMemberNumber': nextMemberNumber,
  };

  factory SalonTenant.fromJson(Map<String, dynamic> json) {
    final defaultExpiry = DateTime.now().add(const Duration(days: 14));
    final expiryRaw = json['subscriptionExpiresAt'] as String?;
    return SalonTenant(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String? ?? 'Douala',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      sector: BusinessSector.fromName(json['sector'] as String?),
      brandColorValue: json['brandColorValue'] as int? ?? 0xFF2B211B,
      logoKey: json['logoKey'] as String? ?? 'scissors',
      logoBase64: json['logoBase64'] as String?,
      specialtyKeys: (json['specialtyKeys'] as List<dynamic>? ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      managerPin: json['managerPin'] as String? ?? '',
      managerPhone: json['managerPhone'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      plan: SubscriptionPlan.fromName(json['plan'] as String?),
      subscriptionExpiresAt: expiryRaw != null
          ? DateTime.parse(expiryRaw)
          : defaultExpiry,
      adminNote: json['adminNote'] as String? ?? '',
      isDeleted: json['isDeleted'] as bool? ?? false,
      deletedAt: json['deletedAt'] is String
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null,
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
      stock: (json['stock'] as List<dynamic>? ?? [])
          .map((e) => StockItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      staffMembers: (json['staffMembers'] as List<dynamic>? ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      appointments: (json['appointments'] as List<dynamic>? ?? [])
          .map((e) => AppointmentRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      activityLogs: (json['activityLogs'] as List<dynamic>? ?? [])
          .map((e) => ActivityLogEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      dailyRevenueGoalFcfa: (json['dailyRevenueGoalFcfa'] as num?)?.toInt() ?? 0,
      managerQuickPin: (json['managerQuickPin'] as String? ?? '').trim(),
      paymentSettings: PaymentSettings.fromJson(
        json['paymentSettings'] as Map<String, dynamic>?,
      ),
      isDemoData: json['isDemoData'] as bool? ?? false,
      nextMemberNumber: json['nextMemberNumber'] as int? ?? 100,
    );
  }
}

class AppDatabase {
  const AppDatabase({
    required this.activeSalonId,
    required this.salons,
    required this.banners,
    required this.superAdminUsername,
    required this.superAdminPasswordHash,
    this.supportWhatsApp = '+237 677 22 58 89',
    this.standardMonthlyPriceFcfa = 5000,
    this.proMonthlyPriceFcfa = 10000,
    this.trialDurationDays = 30,
    this.claimedTrialPhoneHashes = const [],
    this.lastSeenAt,
  });

  final String activeSalonId;
  final List<SalonTenant> salons;
  final List<PromoBanner> banners;
  final String superAdminUsername;
  final String superAdminPasswordHash;
  final String supportWhatsApp;

  /// Super Admin editable SaaS subscription pricing (in FCFA).
  final int standardMonthlyPriceFcfa;
  final int proMonthlyPriceFcfa;
  final int trialDurationDays;

  int priceForPlan(SubscriptionPlan plan) {
    return switch (plan) {
      SubscriptionPlan.trial => 0,
      SubscriptionPlan.standard => standardMonthlyPriceFcfa,
      SubscriptionPlan.pro => proMonthlyPriceFcfa,
    };
  }

  /// Hashed phone numbers that already used their 1-month free trial.
  final List<String> claimedTrialPhoneHashes;

  /// Highest timestamp seen to detect offline phone clock rollback tampering.
  final DateTime? lastSeenAt;

  bool get isClockTampered {
    if (lastSeenAt == null) return false;
    return DateTime.now().isBefore(
      lastSeenAt!.subtract(const Duration(minutes: 5)),
    );
  }

  SalonTenant get activeSalon {
    if (salons.isEmpty) {
      return SalonTenant(
        id: '',
        name: 'SalonFidèle',
        city: '',
        sector: BusinessSector.coiffure,
        brandColorValue: 0xFF2B211B,
        logoKey: 'scissors',
        managerPin: '',
        isActive: true,
        plan: SubscriptionPlan.trial,
        subscriptionExpiresAt: DateTime.now().add(const Duration(days: 30)),
        rules: const LoyaltyRules(),
        services: const [],
        clients: const [],
        sales: const [],
        expenses: const [],
        stock: const [],
        nextMemberNumber: 101,
      );
    }
    return salons.firstWhere(
      (s) => s.id == activeSalonId,
      orElse: () => salons.first,
    );
  }

  AppDatabase copyWith({
    String? activeSalonId,
    List<SalonTenant>? salons,
    List<PromoBanner>? banners,
    String? superAdminPasswordHash,
    String? supportWhatsApp,
    int? standardMonthlyPriceFcfa,
    int? proMonthlyPriceFcfa,
    int? trialDurationDays,
    List<String>? claimedTrialPhoneHashes,
    DateTime? lastSeenAt,
  }) {
    return AppDatabase(
      activeSalonId: activeSalonId ?? this.activeSalonId,
      salons: salons ?? this.salons,
      banners: banners ?? this.banners,
      superAdminUsername: superAdminUsername,
      superAdminPasswordHash:
          superAdminPasswordHash ?? this.superAdminPasswordHash,
      supportWhatsApp: supportWhatsApp ?? this.supportWhatsApp,
      standardMonthlyPriceFcfa:
          standardMonthlyPriceFcfa ?? this.standardMonthlyPriceFcfa,
      proMonthlyPriceFcfa: proMonthlyPriceFcfa ?? this.proMonthlyPriceFcfa,
      trialDurationDays: trialDurationDays ?? this.trialDurationDays,
      claimedTrialPhoneHashes:
          claimedTrialPhoneHashes ?? this.claimedTrialPhoneHashes,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    );
  }

  String toRawJson() => jsonEncode({
    'activeSalonId': activeSalonId,
    'superAdminUsername': superAdminUsername,
    'superAdminPasswordHash': superAdminPasswordHash,
    'supportWhatsApp': supportWhatsApp,
    'standardMonthlyPriceFcfa': standardMonthlyPriceFcfa,
    'proMonthlyPriceFcfa': proMonthlyPriceFcfa,
    'trialDurationDays': trialDurationDays,
    'claimedTrialPhoneHashes': claimedTrialPhoneHashes,
    'lastSeenAt': lastSeenAt?.toIso8601String(),
    'salons': salons.map((e) => e.toJson()).toList(),
    'banners': banners.map((e) => e.toJson()).toList(),
  });

  factory AppDatabase.fromRawJson(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final lastSeenRaw = json['lastSeenAt'] as String?;
    return AppDatabase(
      activeSalonId: json['activeSalonId'] as String,
      superAdminUsername: json['superAdminUsername'] as String? ?? '',
      superAdminPasswordHash: json['superAdminPasswordHash'] as String? ?? '',
      supportWhatsApp: json['supportWhatsApp'] as String? ?? '+237 677 22 58 89',
      standardMonthlyPriceFcfa:
          json['standardMonthlyPriceFcfa'] as int? ?? 5000,
      proMonthlyPriceFcfa: json['proMonthlyPriceFcfa'] as int? ?? 10000,
      trialDurationDays: json['trialDurationDays'] as int? ?? 30,
      claimedTrialPhoneHashes:
          (json['claimedTrialPhoneHashes'] as List<dynamic>? ?? [])
              .map((e) => e as String)
              .toList(),
      lastSeenAt: lastSeenRaw != null ? DateTime.parse(lastSeenRaw) : null,
      salons: (json['salons'] as List<dynamic>)
          .map((e) => SalonTenant.fromJson(e as Map<String, dynamic>))
          .toList(),
      banners: (json['banners'] as List<dynamic>? ?? [])
          .map((e) => PromoBanner.fromJson(e as Map<String, dynamic>))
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
  const salt = 'jordan_loyalty_local_v3';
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
