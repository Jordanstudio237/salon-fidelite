import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_data.dart';
import '../models/salon_models.dart';
import '../services/cloud_sync_service.dart';

class VisitResult {
  const VisitResult({
    required this.pointsEarned,
    required this.unlockedFreeService,
    required this.reachedPointsThreshold,
    required this.isFirstVisit,
    required this.clientName,
    this.familyMemberName,
  });

  final int pointsEarned;
  final bool unlockedFreeService;
  final bool reachedPointsThreshold;
  final bool isFirstVisit;
  final String clientName;
  final String? familyMemberName;
}

class BudgetSummary {
  const BudgetSummary({
    required this.revenueFcfa,
    required this.expensesFcfa,
    required this.salesCount,
    required this.averageTicketFcfa,
    required this.cashFcfa,
    required this.mobileMoneyFcfa,
    required this.cardFcfa,
  });

  final int revenueFcfa;
  final int expensesFcfa;
  final int salesCount;
  final int averageTicketFcfa;
  final int cashFcfa;
  final int mobileMoneyFcfa;
  final int cardFcfa;

  int get netProfitFcfa => revenueFcfa - expensesFcfa;
}

enum BudgetPeriod {
  today('Aujourd’hui'),
  week('7 jours'),
  month('30 jours'),
  all('Tout');

  const BudgetPeriod(this.label);
  final String label;
}

class AppController extends ChangeNotifier {
  AppController() : _db = SeedData.initialDatabase();

  static const String _storageKey = 'salon_saas_local_db_v3';

  AppDatabase _db;
  UserRole _role = UserRole.none;
  bool _isLoaded = false;
  String? _pendingWelcomeSalonName;
  int _failedLoginAttempts = 0;
  DateTime? _loginLockedUntil;

  static const int _maxFailedLogins = 5;
  static const Duration _lockoutDuration = Duration(seconds: 30);

  bool get isLoginRateLimited {
    if (_loginLockedUntil == null) return false;
    return DateTime.now().isBefore(_loginLockedUntil!);
  }

  int get loginLockRemainingSeconds {
    if (_loginLockedUntil == null) return 0;
    final diff = _loginLockedUntil!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  AppDatabase get db => _db;
  UserRole get role => _role;
  bool get isLoaded => _isLoaded;
  String? get pendingWelcomeSalonName => _pendingWelcomeSalonName;
  SalonTenant get activeSalon => _db.activeSalon;
  bool get isSuperAdmin => _role == UserRole.superAdmin;
  bool get isManager => _role == UserRole.salonManager;

  void dismissWelcomeGuide() {
    if (_pendingWelcomeSalonName == null) return;
    _pendingWelcomeSalonName = null;
    notifyListeners();
  }

  List<PromoBanner> get activeBannersForCurrentSalon =>
      _db.banners.where((b) => b.appliesTo(activeSalon)).toList();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _db = AppDatabase.fromRawJson(raw);
      }
      _recordCurrentClock();
    } catch (_) {
      _db = SeedData.initialDatabase();
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// Advances [AppDatabase.lastSeenAt] monotonically (never moves backwards).
  void _recordCurrentClock() {
    final now = DateTime.now();
    if (_db.lastSeenAt == null || now.isAfter(_db.lastSeenAt!)) {
      _db = _db.copyWith(lastSeenAt: now);
      _persist();
    }
  }

  /// Used by Super Admin to reset clock lock after support check.
  void resetClockCheck() {
    _db = _db.copyWith(lastSeenAt: DateTime.now());
    notifyListeners();
    _persist();
  }

  /// For tests only: simulates an earlier device clock vs. a recorded future timestamp.
  @visibleForTesting
  void setLastSeenAtForTest(DateTime value) {
    _db = _db.copyWith(lastSeenAt: value);
    notifyListeners();
  }

  String _normalizePhone(String phone) => phone.replaceAll(RegExp(r'\D'), '');

  bool hasPhoneUsedTrial(String phone) {
    final digits = _normalizePhone(phone);
    if (digits.isEmpty) return false;
    return _db.claimedTrialPhoneHashes.contains(localHash(digits));
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, _db.toRawJson());
    } catch (_) {
      // Non-fatal in test or restricted environments.
    }
  }

  void _updateActiveSalon(SalonTenant Function(SalonTenant current) updater) {
    final updatedList = _db.salons
        .map((s) => s.id == activeSalon.id ? updater(s) : s)
        .toList();
    _db = _db.copyWith(salons: updatedList);
    notifyListeners();
    _persist();
  }

  // ---------------------------------------------------------------------------
  // Authentication, self-signup & role selection
  // ---------------------------------------------------------------------------

  void selectSalon(String salonId) {
    if (!_db.salons.any((s) => s.id == salonId)) return;
    _db = _db.copyWith(activeSalonId: salonId);
    notifyListeners();
    _persist();
  }

  /// Unified professional login: automatically detects Super Admin or
  /// the matching salon manager without exposing a "Super Admin" tab.
  UserRole loginUnified({
    required String identifier,
    required String password,
  }) {
    if (isLoginRateLimited) return UserRole.none;

    final idClean = identifier.trim();
    final passClean = password.trim();
    if (idClean.isEmpty || passClean.isEmpty) return UserRole.none;

    // 1. Check Super Admin first (hidden automatic routing)
    final isAdminUser =
        idClean.toLowerCase() == _db.superAdminUsername.toLowerCase();
    final isAdminPass = localHash(passClean) == _db.superAdminPasswordHash;
    if (isAdminUser && isAdminPass) {
      _failedLoginAttempts = 0;
      _loginLockedUntil = null;
      _role = UserRole.superAdmin;
      notifyListeners();
      return UserRole.superAdmin;
    }

    // 2. Match a salon by phone number or salon name
    final digits = _normalizePhone(idClean);
    for (final salon in _db.salons) {
      final salonDigits = _normalizePhone(salon.managerPhone);
      final phoneMatch =
          digits.isNotEmpty && salonDigits.isNotEmpty && digits == salonDigits;
      final nameMatch = salon.name.toLowerCase() == idClean.toLowerCase();
      if ((phoneMatch || nameMatch) && salon.managerPin == passClean) {
        _failedLoginAttempts = 0;
        _loginLockedUntil = null;
        _db = _db.copyWith(activeSalonId: salon.id);
        _role = UserRole.salonManager;
        notifyListeners();
        _persist();
        return UserRole.salonManager;
      }
    }

    _failedLoginAttempts += 1;
    if (_failedLoginAttempts >= _maxFailedLogins) {
      _loginLockedUntil = DateTime.now().add(_lockoutDuration);
      _failedLoginAttempts = 0;
      notifyListeners();
    }

    return UserRole.none;
  }

  /// Manager login allows opening the lock screen if expired/suspended so
  /// they see the renewal instructions instead of being silently stuck.
  bool loginAsManager(String pin) {
    if (pin.trim() == activeSalon.managerPin) {
      _role = UserRole.salonManager;
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Self-service SaaS registration: creates a new salon with a 1-month free trial.
  /// Returns null if the phone number has already claimed a free trial.
  SalonTenant? registerSalonSelfService({
    required String name,
    required String city,
    required BusinessSector sector,
    required int brandColorValue,
    required String logoKey,
    String? logoBase64,
    required String managerPin,
    String managerPhone = '',
  }) {
    final normalizedPhone = _normalizePhone(managerPhone);
    final phoneHash =
        normalizedPhone.isEmpty ? null : localHash(normalizedPhone);
    if (phoneHash != null && _db.claimedTrialPhoneHashes.contains(phoneHash)) {
      return null;
    }

    final id = 'salon-${DateTime.now().millisecondsSinceEpoch}';
    final newSalon = SalonTenant(
      id: id,
      name: name.trim(),
      city: city.trim().isEmpty ? 'Douala' : city.trim(),
      sector: sector,
      brandColorValue: brandColorValue,
      logoKey: logoKey,
      logoBase64: logoBase64,
      managerPin: managerPin.trim().isEmpty ? '1234' : managerPin.trim(),
      managerPhone: managerPhone.trim(),
      isActive: true,
      plan: SubscriptionPlan.trial,
      subscriptionExpiresAt: DateTime.now().add(
        Duration(days: _db.trialDurationDays),
      ),
      adminNote: 'Inscrit en autonomie (Essai ${_db.trialDurationDays} jours)',
      nextMemberNumber: 101,
      rules: const LoyaltyRules(),
      services: const [
        ServiceItem(
          id: 'default-1',
          name: 'Prestation standard',
          priceFcfa: 2000,
          durationMinutes: 30,
          pointsOverride: 10,
        ),
      ],
      clients: const [],
      sales: const [],
      expenses: const [],
      stock: const [],
    );

    final updatedClaims = phoneHash == null
        ? _db.claimedTrialPhoneHashes
        : [..._db.claimedTrialPhoneHashes, phoneHash];

    _db = _db.copyWith(
      activeSalonId: id,
      salons: [..._db.salons, newSalon],
      claimedTrialPhoneHashes: updatedClaims,
    );
    _recordCurrentClock();
    _pendingWelcomeSalonName = newSalon.name;
    _role = UserRole.salonManager;
    notifyListeners();
    _persist();
    return newSalon;
  }

  bool loginAsSuperAdmin({
    required String username,
    required String password,
  }) {
    final userOk =
        username.trim().toLowerCase() == _db.superAdminUsername.toLowerCase();
    final passOk = localHash(password.trim()) == _db.superAdminPasswordHash;
    if (userOk && passOk) {
      _role = UserRole.superAdmin;
      notifyListeners();
      return true;
    }
    return false;
  }

  void openSalonAsSuperAdmin(String salonId) {
    if (!isSuperAdmin) return;
    selectSalon(salonId);
    _role = UserRole.salonManager;
    notifyListeners();
  }

  void returnToSuperAdmin() {
    _role = UserRole.superAdmin;
    notifyListeners();
  }

  void logout() {
    _role = UserRole.none;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Super Admin ONLY: Subscriptions, remote lock, promo banners & support phone
  // ---------------------------------------------------------------------------

  void updateSalonSubscription({
    required String salonId,
    required SubscriptionPlan plan,
    required DateTime expiresAt,
    required bool isActive,
    String? adminNote,
  }) {
    final updated = _db.salons.map((s) {
      if (s.id != salonId) return s;
      return s.copyWith(
        plan: plan,
        subscriptionExpiresAt: expiresAt,
        isActive: isActive,
        adminNote: adminNote?.trim() ?? s.adminNote,
      );
    }).toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  void extendSalonSubscription(String salonId, int days) {
    final now = DateTime.now();
    final updated = _db.salons.map((s) {
      if (s.id != salonId) return s;
      final base = s.subscriptionExpiresAt.isAfter(now)
          ? s.subscriptionExpiresAt
          : now;
      return s.copyWith(
        isActive: true,
        plan: s.plan == SubscriptionPlan.trial
            ? SubscriptionPlan.standard
            : s.plan,
        subscriptionExpiresAt: base.add(Duration(days: days)),
      );
    }).toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  void expireSalonNow(String salonId) {
    final updated = _db.salons.map((s) {
      if (s.id != salonId) return s;
      return s.copyWith(
        subscriptionExpiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );
    }).toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  void toggleSalonActive(String salonId) {
    final updated = _db.salons
        .map((s) => s.id == salonId ? s.copyWith(isActive: !s.isActive) : s)
        .toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  void upsertPromoBanner({
    String? existingId,
    required String title,
    required String message,
    required String ctaLabel,
    BusinessSector? targetSector,
    required int accentColorValue,
    bool isActive = true,
  }) {
    final banners = [..._db.banners];
    if (existingId != null) {
      final idx = banners.indexWhere((b) => b.id == existingId);
      if (idx >= 0) {
        banners[idx] = banners[idx].copyWith(
          title: title.trim(),
          message: message.trim(),
          ctaLabel: ctaLabel.trim(),
          targetSector: targetSector,
          clearTargetSector: targetSector == null,
          accentColorValue: accentColorValue,
          isActive: isActive,
        );
      }
    } else {
      banners.insert(
        0,
        PromoBanner(
          id: 'pub-${DateTime.now().millisecondsSinceEpoch}',
          title: title.trim(),
          message: message.trim(),
          ctaLabel: ctaLabel.trim().isEmpty ? 'En savoir plus' : ctaLabel.trim(),
          targetSector: targetSector,
          accentColorValue: accentColorValue,
          isActive: isActive,
        ),
      );
    }
    _db = _db.copyWith(banners: banners);
    notifyListeners();
    _persist();
  }

  void togglePromoBanner(String bannerId) {
    final banners = _db.banners
        .map((b) => b.id == bannerId ? b.copyWith(isActive: !b.isActive) : b)
        .toList();
    _db = _db.copyWith(banners: banners);
    notifyListeners();
    _persist();
  }

  void deletePromoBanner(String bannerId) {
    _db = _db.copyWith(
      banners: _db.banners.where((b) => b.id != bannerId).toList(),
    );
    notifyListeners();
    _persist();
  }

  void updateSupportWhatsApp(String phone) {
    if (phone.trim().isEmpty) return;
    _db = _db.copyWith(supportWhatsApp: phone.trim());
    notifyListeners();
    _persist();
  }

  /// Super Admin updates monthly SaaS subscription pricing & free trial length.
  void updateSubscriptionPricing({
    required int standardMonthlyPriceFcfa,
    required int proMonthlyPriceFcfa,
    required int trialDurationDays,
  }) {
    _db = _db.copyWith(
      standardMonthlyPriceFcfa: standardMonthlyPriceFcfa.clamp(0, 9999999),
      proMonthlyPriceFcfa: proMonthlyPriceFcfa.clamp(0, 9999999),
      trialDurationDays: trialDurationDays.clamp(1, 365),
    );
    notifyListeners();
    _persist();
  }

  void changeSuperAdminPassword(String newPassword) {
    if (newPassword.trim().length < 6) return;
    _db = _db.copyWith(superAdminPasswordHash: localHash(newPassword.trim()));
    notifyListeners();
    _persist();
  }

  /// Super Admin resets a salon manager's forgotten password remotely/locally.
  bool resetManagerPassword({
    required String salonId,
    required String newPassword,
  }) {
    final cleaned = newPassword.trim();
    if (cleaned.length < 4) return false;
    final updated = _db.salons
        .map((s) => s.id == salonId ? s.copyWith(managerPin: cleaned) : s)
        .toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
    return true;
  }

  /// Public QR code URL for the active salon's automatic welcome card.
  String buildActiveSalonQrUrl() {
    return const FirebaseCloudConfig().buildClientQrUrl(activeSalon);
  }

  /// Returns the client's most recent paid sale (to remember usual amount/service).
  SaleRecord? lastSaleForClient(String clientId) {
    for (final s in activeSalon.sales) {
      if (s.clientId == clientId && !s.isRewardUsed && s.amountFcfa > 0) {
        return s;
      }
    }
    return null;
  }

  /// Returns the usual amount paid in FCFA by this client, if known.
  int? usualAmountForClient(String clientId) {
    final last = lastSaleForClient(clientId);
    return last?.amountFcfa;
  }

  /// Short human-readable loyalty status for autocomplete & client cards.
  String loyaltyStatusLabel(ClientProfile client) {
    final rules = activeSalon.rules;
    if (client.freeRewardsReady > 0) {
      return 'Prestation GRATUITE prête !';
    }
    final remaining = (rules.visitsForFreeService - client.cycleVisits).clamp(
      0,
      rules.visitsForFreeService,
    );
    if (rules.mode != LoyaltyMode.pointsOnly) {
      if (remaining == 1) {
        return 'Plus que 1 coupe avant gratuite (ou -50% dispo)';
      }
      if (remaining == 2) {
        return 'Plus que 2 coupes avant gratuite (ou -25% dispo)';
      }
      return 'Plus que $remaining coupes avant gratuite';
    }
    final ptsLeft = (rules.pointsRewardThreshold - client.pointsBalance).clamp(
      0,
      rules.pointsRewardThreshold,
    );
    if (ptsLeft == 0) return 'Récompense points prête !';
    return 'Plus que $ptsLeft pts avant récompense';
  }

  // ---------------------------------------------------------------------------
  // Salon Manager: Self-service Branding, Loyalty Rules & Pricing
  // ---------------------------------------------------------------------------

  void updateActiveSalonBranding({
    required String name,
    required String city,
    required BusinessSector sector,
    required int brandColorValue,
    required String logoKey,
    String? logoBase64,
    bool clearLogoBase64 = false,
    required String managerPin,
  }) {
    _updateActiveSalon(
      (s) => s.copyWith(
        name: name.trim().isEmpty ? s.name : name.trim(),
        city: city.trim(),
        sector: sector,
        brandColorValue: brandColorValue,
        logoKey: logoKey,
        logoBase64: logoBase64,
        clearLogoBase64: clearLogoBase64,
        managerPin: managerPin.trim().isEmpty ? s.managerPin : managerPin.trim(),
      ),
    );
  }

  void updateLoyaltyRules(LoyaltyRules rules) {
    _updateActiveSalon((s) => s.copyWith(rules: rules));
  }

  void upsertService({
    String? existingId,
    required String name,
    required int priceFcfa,
    required int durationMinutes,
    int? pointsOverride,
  }) {
    _updateActiveSalon((s) {
      final services = [...s.services];
      if (existingId != null) {
        final idx = services.indexWhere((item) => item.id == existingId);
        if (idx >= 0) {
          services[idx] = services[idx].copyWith(
            name: name.trim(),
            priceFcfa: priceFcfa,
            durationMinutes: durationMinutes,
            pointsOverride: pointsOverride,
            clearPointsOverride: pointsOverride == null,
          );
        }
      } else {
        services.add(
          ServiceItem(
            id: 'srv-${DateTime.now().millisecondsSinceEpoch}',
            name: name.trim(),
            priceFcfa: priceFcfa,
            durationMinutes: durationMinutes,
            pointsOverride: pointsOverride,
          ),
        );
      }
      return s.copyWith(services: services);
    });
  }

  void deleteService(String serviceId) {
    _updateActiveSalon(
      (s) => s.copyWith(
        services: s.services.where((item) => item.id != serviceId).toList(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Simple Stock Management (linked to Caisse FCFA)
  // ---------------------------------------------------------------------------

  void upsertStockItem({
    String? existingId,
    required String name,
    required String category,
    required int quantity,
    required int minAlertQty,
    required int buyPriceFcfa,
    required int sellPriceFcfa,
  }) {
    _updateActiveSalon((s) {
      final list = [...s.stock];
      if (existingId != null) {
        final idx = list.indexWhere((item) => item.id == existingId);
        if (idx >= 0) {
          list[idx] = list[idx].copyWith(
            name: name.trim(),
            category: category.trim(),
            quantity: quantity.clamp(0, 999999),
            minAlertQty: minAlertQty.clamp(0, 99999),
            buyPriceFcfa: buyPriceFcfa.clamp(0, 99999999),
            sellPriceFcfa: sellPriceFcfa.clamp(0, 99999999),
          );
        }
      } else {
        list.insert(
          0,
          StockItem(
            id: 'stk-${DateTime.now().millisecondsSinceEpoch}',
            name: name.trim(),
            category: category.trim().isEmpty ? 'Produits' : category.trim(),
            quantity: quantity.clamp(0, 999999),
            minAlertQty: minAlertQty.clamp(0, 99999),
            buyPriceFcfa: buyPriceFcfa.clamp(0, 99999999),
            sellPriceFcfa: sellPriceFcfa.clamp(0, 99999999),
          ),
        );
      }
      return s.copyWith(stock: list);
    });
  }

  void deleteStockItem(String itemId) {
    _updateActiveSalon(
      (s) => s.copyWith(
        stock: s.stock.where((item) => item.id != itemId).toList(),
      ),
    );
  }

  void adjustStock({
    required String itemId,
    required int delta,
    bool recordInCashbox = false,
    PaymentMethod paymentMethod = PaymentMethod.especes,
  }) {
    if (delta == 0) return;
    final now = DateTime.now();

    _updateActiveSalon((s) {
      StockItem? target;
      final updatedStock = s.stock.map((item) {
        if (item.id != itemId) return item;
        target = item;
        final nextQty = (item.quantity + delta).clamp(0, 999999);
        return item.copyWith(quantity: nextQty);
      }).toList();

      if (target == null || !recordInCashbox) {
        return s.copyWith(stock: updatedStock);
      }

      if (delta > 0 && target!.buyPriceFcfa > 0) {
        final expense = ExpenseRecord(
          id: 'exp-${now.millisecondsSinceEpoch}',
          title: 'Achat stock : ${target!.name} (x$delta)',
          category: 'Produits',
          amountFcfa: target!.buyPriceFcfa * delta,
          createdAt: now,
        );
        return s.copyWith(
          stock: updatedStock,
          expenses: [expense, ...s.expenses],
        );
      }

      if (delta < 0 && target!.sellPriceFcfa > 0) {
        final qtySold = -delta;
        final sale = SaleRecord(
          id: 'sale-${now.millisecondsSinceEpoch}',
          clientId: null,
          clientLabel: 'Vente produit',
          serviceName: '${target!.name} (x$qtySold)',
          amountFcfa: target!.sellPriceFcfa * qtySold,
          pointsEarned: 0,
          paymentMethod: paymentMethod,
          createdAt: now,
        );
        return s.copyWith(
          stock: updatedStock,
          sales: [sale, ...s.sales],
        );
      }

      return s.copyWith(stock: updatedStock);
    });
  }

  // ---------------------------------------------------------------------------
  // Clients, Family / Children & Referral engine
  // ---------------------------------------------------------------------------

  ClientProfile addClient({
    required String name,
    String nickname = '',
    String phone = '',
    String note = '',
    String? referredByClientId,
  }) {
    final now = DateTime.now();
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.length >= 4
        ? digits.substring(digits.length - 4)
        : digits;

    final rules = activeSalon.rules;
    final hasValidReferrer =
        referredByClientId != null &&
        activeSalon.clients.any((c) => c.id == referredByClientId);

    final newClientPoints = hasValidReferrer ? rules.referralBonusNewClient : 0;
    final memberCode = 'SL-${activeSalon.nextMemberNumber}';

    final newClient = ClientProfile(
      id: 'cl-${now.millisecondsSinceEpoch}',
      memberCode: memberCode,
      name: name.trim(),
      nickname: nickname.trim(),
      phoneLast4: last4,
      phoneFull: digits,
      note: note.trim(),
      referredByClientId: hasValidReferrer ? referredByClientId : null,
      totalVisits: 0,
      cycleVisits: 0,
      pointsBalance: newClientPoints,
      lifetimePoints: newClientPoints,
      createdAt: now,
      lastVisitAt: now,
    );

    _updateActiveSalon((s) {
      final clients = s.clients.map((c) {
        if (hasValidReferrer && c.id == referredByClientId) {
          return c.copyWith(
            pointsBalance: c.pointsBalance + rules.referralBonusReferrer,
            lifetimePoints: c.lifetimePoints + rules.referralBonusReferrer,
          );
        }
        return c;
      }).toList();

      return s.copyWith(
        nextMemberNumber: s.nextMemberNumber + 1,
        clients: [newClient, ...clients],
      );
    });

    return newClient;
  }

  void addFamilyMember({
    required String parentClientId,
    required String name,
    required String relation,
  }) {
    final member = FamilyMember(
      id: 'fm-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      relation: relation.trim().isEmpty ? 'Enfant' : relation.trim(),
    );

    _updateActiveSalon((s) {
      final clients = s.clients.map((c) {
        if (c.id != parentClientId) return c;
        return c.copyWith(familyMembers: [...c.familyMembers, member]);
      }).toList();
      return s.copyWith(clients: clients);
    });
  }

  VisitResult recordClientVisit({
    required String clientId,
    required ServiceItem service,
    required PaymentMethod paymentMethod,
    String? familyMemberId,
    bool useFreeReward = false,
    int? customAmountFcfa,
    int discountPercent = 0,
  }) {
    final salon = activeSalon;
    final rules = salon.rules;
    final client = salon.clients.firstWhere((c) => c.id == clientId);
    final now = DateTime.now();

    FamilyMember? targetMember;
    if (familyMemberId != null) {
      for (final m in client.familyMembers) {
        if (m.id == familyMemberId) {
          targetMember = m;
          break;
        }
      }
    }

    final useIndividualChildAccount =
        targetMember != null && !rules.familySharedPoints;

    final earnedPoints = useFreeReward
        ? 0
        : (rules.mode == LoyaltyMode.visitsOnly
              ? 0
              : (service.pointsOverride ?? rules.pointsPerVisit));
    final baseAmount = customAmountFcfa ?? service.priceFcfa;
    final safeDiscount = discountPercent.clamp(0, 100);
    final amountCharged = useFreeReward
        ? 0
        : (baseAmount * (100 - safeDiscount) / 100).round();

    var unlockedFreeService = false;
    var reachedPointsThreshold = false;
    final isFirstVisit = client.totalVisits == 0 && targetMember == null;

    _updateActiveSalon((s) {
      final updatedClients = s.clients.map((c) {
        if (c.id != clientId) return c;

        if (useIndividualChildAccount) {
          final updatedMembers = c.familyMembers.map((m) {
            if (m.id != targetMember!.id) return m;
            var nextPoints = m.pointsBalance + earnedPoints;
            var nextVisits = m.visitsCount + 1;
            var nextFree = m.freeRewardsReady;

            if (useFreeReward && nextFree > 0) {
              nextFree -= 1;
            } else {
              if (rules.mode != LoyaltyMode.pointsOnly &&
                  rules.visitsForFreeService > 0 &&
                  nextVisits % rules.visitsForFreeService == 0) {
                nextFree += 1;
                unlockedFreeService = true;
              }
              if (rules.mode != LoyaltyMode.visitsOnly &&
                  rules.pointsRewardThreshold > 0 &&
                  nextPoints >= rules.pointsRewardThreshold) {
                reachedPointsThreshold = true;
              }
            }

            return m.copyWith(
              visitsCount: nextVisits,
              pointsBalance: nextPoints,
              freeRewardsReady: nextFree,
            );
          }).toList();

          return c.copyWith(
            familyMembers: updatedMembers,
            lastVisitAt: now,
          );
        }

        var nextTotalVisits = c.totalVisits + 1;
        var nextCycleVisits = c.cycleVisits + (useFreeReward ? 0 : 1);
        var nextPoints = c.pointsBalance + earnedPoints;
        var nextFree = c.freeRewardsReady;

        if (useFreeReward && nextFree > 0) {
          nextFree -= 1;
        } else {
          if (rules.mode != LoyaltyMode.pointsOnly &&
              rules.visitsForFreeService > 0 &&
              nextCycleVisits >= rules.visitsForFreeService) {
            nextCycleVisits = 0;
            nextFree += 1;
            unlockedFreeService = true;
          }
          if (rules.mode != LoyaltyMode.visitsOnly &&
              rules.pointsRewardThreshold > 0 &&
              nextPoints >= rules.pointsRewardThreshold) {
            reachedPointsThreshold = true;
          }
        }

        final updatedMembers = targetMember == null
            ? c.familyMembers
            : c.familyMembers
                  .map(
                    (m) => m.id == targetMember!.id
                        ? m.copyWith(visitsCount: m.visitsCount + 1)
                        : m,
                  )
                  .toList();

        return c.copyWith(
          totalVisits: nextTotalVisits,
          cycleVisits: nextCycleVisits,
          pointsBalance: nextPoints,
          lifetimePoints: c.lifetimePoints + earnedPoints,
          freeRewardsReady: nextFree,
          familyMembers: updatedMembers,
          lastVisitAt: now,
        );
      }).toList();

      final sale = SaleRecord(
        id: 'sale-${now.millisecondsSinceEpoch}',
        clientId: client.id,
        clientLabel: client.name,
        familyMemberName: targetMember?.name,
        serviceName: useFreeReward
            ? '${service.name} (Offert fidélité)'
            : (discountPercent > 0
                  ? '${service.name} (-$discountPercent%)'
                  : service.name),
        amountFcfa: amountCharged,
        pointsEarned: earnedPoints,
        paymentMethod: paymentMethod,
        createdAt: now,
        isRewardUsed: useFreeReward,
      );

      return s.copyWith(
        clients: updatedClients,
        sales: [sale, ...s.sales],
      );
    });

    return VisitResult(
      pointsEarned: earnedPoints,
      unlockedFreeService: unlockedFreeService,
      reachedPointsThreshold: reachedPointsThreshold,
      isFirstVisit: isFirstVisit,
      clientName: client.name,
      familyMemberName: targetMember?.name,
    );
  }

  bool redeemPointsForReward(String clientId) {
    final rules = activeSalon.rules;
    final client = activeSalon.clients.firstWhere((c) => c.id == clientId);
    if (client.pointsBalance < rules.pointsRewardThreshold) return false;

    _updateActiveSalon((s) {
      final updatedClients = s.clients.map((c) {
        if (c.id != clientId) return c;
        return c.copyWith(
          pointsBalance: c.pointsBalance - rules.pointsRewardThreshold,
          freeRewardsReady: c.freeRewardsReady + 1,
        );
      }).toList();
      return s.copyWith(clients: updatedClients);
    });
    return true;
  }

  void recordQuickWalkInSale({
    required ServiceItem service,
    required PaymentMethod paymentMethod,
  }) {
    final now = DateTime.now();
    final sale = SaleRecord(
      id: 'sale-${now.millisecondsSinceEpoch}',
      clientId: null,
      clientLabel: 'Passage rapide',
      serviceName: service.name,
      amountFcfa: service.priceFcfa,
      pointsEarned: 0,
      paymentMethod: paymentMethod,
      createdAt: now,
    );

    _updateActiveSalon((s) => s.copyWith(sales: [sale, ...s.sales]));
  }

  // ---------------------------------------------------------------------------
  // Expenses & Budget calculations (FCFA)
  // ---------------------------------------------------------------------------

  void addExpense({
    required String title,
    required String category,
    required int amountFcfa,
  }) {
    final expense = ExpenseRecord(
      id: 'exp-${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      category: category.trim().isEmpty ? 'Autre' : category.trim(),
      amountFcfa: amountFcfa,
      createdAt: DateTime.now(),
    );
    _updateActiveSalon((s) => s.copyWith(expenses: [expense, ...s.expenses]));
  }

  void deleteExpense(String expenseId) {
    _updateActiveSalon(
      (s) => s.copyWith(
        expenses: s.expenses.where((e) => e.id != expenseId).toList(),
      ),
    );
  }

  bool _matchesPeriod(DateTime date, BudgetPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case BudgetPeriod.today:
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      case BudgetPeriod.week:
        return now.difference(date).inDays < 7;
      case BudgetPeriod.month:
        return now.difference(date).inDays < 30;
      case BudgetPeriod.all:
        return true;
    }
  }

  List<SaleRecord> salesForPeriod(BudgetPeriod period) => activeSalon.sales
      .where((s) => _matchesPeriod(s.createdAt, period))
      .toList();

  List<ExpenseRecord> expensesForPeriod(BudgetPeriod period) => activeSalon
      .expenses
      .where((e) => _matchesPeriod(e.createdAt, period))
      .toList();

  BudgetSummary summaryForPeriod(BudgetPeriod period) {
    final sales = salesForPeriod(period);
    final expenses = expensesForPeriod(period);

    var revenue = 0;
    var cash = 0;
    var mobile = 0;
    var card = 0;
    for (final s in sales) {
      revenue += s.amountFcfa;
      switch (s.paymentMethod) {
        case PaymentMethod.especes:
          cash += s.amountFcfa;
        case PaymentMethod.mobileMoney:
          mobile += s.amountFcfa;
        case PaymentMethod.carte:
          card += s.amountFcfa;
      }
    }

    final expenseTotal = expenses.fold<int>(0, (sum, e) => sum + e.amountFcfa);
    final avg = sales.isEmpty ? 0 : (revenue / sales.length).round();

    return BudgetSummary(
      revenueFcfa: revenue,
      expensesFcfa: expenseTotal,
      salesCount: sales.length,
      averageTicketFcfa: avg,
      cashFcfa: cash,
      mobileMoneyFcfa: mobile,
      cardFcfa: card,
    );
  }

  List<ClientProfile> searchClients(String query) {
    final q = query.trim().toLowerCase();
    final list = [...activeSalon.clients]
      ..sort((a, b) => b.lastVisitAt.compareTo(a.lastVisitAt));
    if (q.isEmpty) return list;

    return list.where((c) {
      final matchMain =
          c.name.toLowerCase().contains(q) ||
          c.nickname.toLowerCase().contains(q) ||
          c.phoneLast4.contains(q) ||
          c.memberCode.toLowerCase().contains(q);
      if (matchMain) return true;
      return c.familyMembers.any((m) => m.name.toLowerCase().contains(q));
    }).toList();
  }

  int totalRevenueForSalon(SalonTenant salon) =>
      salon.sales.fold<int>(0, (sum, s) => sum + s.amountFcfa);

  Future<void> resetAllDemoData() async {
    _db = SeedData.initialDatabase();
    _role = UserRole.none;
    notifyListeners();
    await _persist();
  }
}
