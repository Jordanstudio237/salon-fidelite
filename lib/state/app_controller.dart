import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_data.dart';
import '../models/salon_models.dart';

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

  static const String _storageKey = 'salon_saas_local_db_v2';

  AppDatabase _db;
  UserRole _role = UserRole.none;
  bool _isLoaded = false;

  AppDatabase get db => _db;
  UserRole get role => _role;
  bool get isLoaded => _isLoaded;
  SalonTenant get activeSalon => _db.activeSalon;
  bool get isSuperAdmin => _role == UserRole.superAdmin;
  bool get isManager => _role == UserRole.salonManager;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _db = AppDatabase.fromRawJson(raw);
      }
    } catch (_) {
      _db = SeedData.initialDatabase();
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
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
  // Authentication & role selection
  // ---------------------------------------------------------------------------

  void selectSalon(String salonId) {
    if (!_db.salons.any((s) => s.id == salonId)) return;
    _db = _db.copyWith(activeSalonId: salonId);
    notifyListeners();
    _persist();
  }

  bool loginAsManager(String pin) {
    if (!activeSalon.isActive) return false;
    if (pin.trim() == activeSalon.managerPin) {
      _role = UserRole.salonManager;
      notifyListeners();
      return true;
    }
    return false;
  }

  bool loginAsSuperAdmin({
    required String username,
    required String password,
  }) {
    final userOk =
        username.trim().toLowerCase() ==
        _db.superAdminUsername.toLowerCase();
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
  // Super Admin exclusively: Branding & Multi-salon management
  // ---------------------------------------------------------------------------

  void updateSalonBranding({
    required String salonId,
    required String name,
    required String city,
    required BusinessSector sector,
    required int brandColorValue,
    required String logoKey,
    required String managerPin,
    required String adminNote,
    required bool isActive,
  }) {
    final updated = _db.salons.map((s) {
      if (s.id != salonId) return s;
      return s.copyWith(
        name: name.trim().isEmpty ? s.name : name.trim(),
        city: city.trim(),
        sector: sector,
        brandColorValue: brandColorValue,
        logoKey: logoKey,
        managerPin: managerPin.trim().isEmpty ? s.managerPin : managerPin.trim(),
        adminNote: adminNote.trim(),
        isActive: isActive,
      );
    }).toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  void createSalon({
    required String name,
    required String city,
    required BusinessSector sector,
    required int brandColorValue,
    required String logoKey,
    required String managerPin,
  }) {
    final id = 'salon-${DateTime.now().millisecondsSinceEpoch}';
    final newSalon = SalonTenant(
      id: id,
      name: name.trim(),
      city: city.trim().isEmpty ? 'Douala' : city.trim(),
      sector: sector,
      brandColorValue: brandColorValue,
      logoKey: logoKey,
      managerPin: managerPin.trim().isEmpty ? '1234' : managerPin.trim(),
      isActive: true,
      adminNote: 'Créé par Super Admin',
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
    );

    _db = _db.copyWith(
      activeSalonId: id,
      salons: [..._db.salons, newSalon],
    );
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

  void changeSuperAdminPassword(String newPassword) {
    if (newPassword.trim().length < 6) return;
    _db = _db.copyWith(superAdminPasswordHash: localHash(newPassword.trim()));
    notifyListeners();
    _persist();
  }

  // ---------------------------------------------------------------------------
  // Salon Manager: Loyalty rules & Services pricing (NO branding edits!)
  // ---------------------------------------------------------------------------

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

  /// Registers a completed service for a client (or one of their family members)
  /// and automatically records the sale in FCFA.
  VisitResult recordClientVisit({
    required String clientId,
    required ServiceItem service,
    required PaymentMethod paymentMethod,
    String? familyMemberId,
    bool useFreeReward = false,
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
    final amountCharged = useFreeReward ? 0 : service.priceFcfa;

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

        // Standard client account or shared family account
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
            : service.name,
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

  /// Converts points into 1 free reward when the threshold is reached.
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

  /// Records a walk-in sale without creating a loyalty profile.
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

  List<SaleRecord> salesForPeriod(BudgetPeriod period) =>
      activeSalon.sales.where((s) => _matchesPeriod(s.createdAt, period)).toList();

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
