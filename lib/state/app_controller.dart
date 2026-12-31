import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_data.dart';
import '../models/salon_models.dart';
import '../models/subscription_lease.dart';
import '../services/cloud_sync_service.dart';
import '../services/sync_queue_service.dart';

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
  static const String _secLockKey = 'salon_sec_login_lock_v1';

  final CloudSyncService cloudSync = CloudSyncService();
  final SyncQueueService syncQueue = SyncQueueService();

  AppDatabase _db;
  UserRole _role = UserRole.none;
  bool _isLoaded = false;
  String? _pendingWelcomeSalonName;
  int _failedLoginAttempts = 0;
  int _lockoutTier = 0;
  DateTime? _loginLockedUntil;

  static const int _maxFailedLogins = 5;
  static const List<Duration> _lockoutSchedule = [
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
    Duration(minutes: 30),
  ];

  int get failedLoginAttempts => _failedLoginAttempts;
  int get remainingAttemptsBeforeLock =>
      (_maxFailedLogins - _failedLoginAttempts).clamp(0, _maxFailedLogins);
  int get lockoutTier => _lockoutTier;

  DateTime get _effectiveNow {
    final now = DateTime.now();
    final seen = _db.lastSeenAt;
    if (seen != null && seen.isAfter(now)) return seen;
    return now;
  }

  bool get isLoginRateLimited {
    if (_loginLockedUntil == null) return false;
    return _effectiveNow.isBefore(_loginLockedUntil!);
  }

  int get loginLockRemainingSeconds {
    if (_loginLockedUntil == null) return 0;
    final diff = _loginLockedUntil!.difference(_effectiveNow).inSeconds;
    return diff > 0 ? diff : 0;
  }

  Future<void> _loadSecurityLockState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_secLockKey);
      if (raw == null || raw.isEmpty) return;
      final parts = raw.split('|');
      if (parts.length < 3) return;
      _failedLoginAttempts = int.tryParse(parts[0]) ?? 0;
      _lockoutTier = int.tryParse(parts[1]) ?? 0;
      final untilMs = int.tryParse(parts[2]) ?? 0;
      _loginLockedUntil = untilMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(untilMs)
          : null;
    } catch (_) {
      // Non-fatal in restricted environments.
    }
  }

  Future<void> _saveSecurityLockState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final untilMs = _loginLockedUntil?.millisecondsSinceEpoch ?? 0;
      await prefs.setString(
        _secLockKey,
        '$_failedLoginAttempts|$_lockoutTier|$untilMs',
      );
    } catch (_) {
      // Non-fatal in restricted environments.
    }
  }

  void _recordFailedLoginAttempt({bool forceLock = false}) {
    _failedLoginAttempts += 1;
    if (forceLock || _failedLoginAttempts >= _maxFailedLogins) {
      final tierIdx = _lockoutTier.clamp(0, _lockoutSchedule.length - 1);
      final duration = _lockoutSchedule[tierIdx];
      _loginLockedUntil = _effectiveNow.add(duration);
      _lockoutTier = (_lockoutTier + 1).clamp(0, _lockoutSchedule.length);
      _failedLoginAttempts = 0;
      notifyListeners();
    }
    _saveSecurityLockState();
  }

  void _clearFailedLoginAttempts() {
    _failedLoginAttempts = 0;
    _lockoutTier = 0;
    _loginLockedUntil = null;
    _saveSecurityLockState();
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
      await _loadSecurityLockState();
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
      await cloudSync.pushDatabaseSnapshot(_db);
    } catch (_) {
      // Non-fatal in test or restricted environments.
    }
  }

  DateTime? _lastSyncedAt;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  SyncStatus get syncStatus => syncQueue.overallStatus;

  /// Triggers an immediate local + cloud sync snapshot and records the timestamp.
  Future<bool> forceSyncNow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, _db.toRawJson());
      await cloudSync.pushDatabaseSnapshot(_db);
      _lastSyncedAt = DateTime.now();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _staffMode = false;
  bool get isStaffMode => _staffMode;

  void _appendActivityLog(String action) {
    final entry = ActivityLogEntry(
      id: 'log-${DateTime.now().microsecondsSinceEpoch}',
      action: action,
      actor: _staffMode ? 'Employé' : 'Gérant',
      createdAt: DateTime.now(),
    );
    _updateActiveSalon(
      (s) => s.copyWith(
        activityLogs: [entry, ...s.activityLogs].take(100).toList(),
      ),
    );
  }

  void setStaffMode(bool enabled) {
    if (_staffMode == enabled) return;
    _staffMode = enabled;
    _appendActivityLog(
      enabled ? 'Activation du mode employé' : 'Retour en mode gérant',
    );
    notifyListeners();
  }

  bool updateManagerQuickPin(String pin) {
    if (_staffMode) return false;
    final cleaned = pin.trim();
    if (cleaned.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(cleaned)) {
      return false;
    }
    _updateActiveSalon((s) => s.copyWith(managerQuickPin: cleaned));
    _appendActivityLog(
      cleaned.isEmpty
          ? 'Suppression du code PIN rapide gérant'
          : 'Mise à jour du code PIN rapide gérant',
    );
    return true;
  }

  bool verifyManagerUnlock(String input) {
    final entered = input.trim();
    if (entered.isEmpty) {
      return activeSalon.managerPin.trim().isEmpty &&
          activeSalon.managerQuickPin.trim().isEmpty;
    }
    final quickPin = activeSalon.managerQuickPin.trim();
    final fullPin = activeSalon.managerPin.trim();
    if (quickPin.isNotEmpty && entered == quickPin) return true;
    if (fullPin.isNotEmpty && entered == fullPin) return true;
    return false;
  }

  void updateDailyRevenueGoal(int goalFcfa) {
    if (_staffMode) return;
    final safeGoal = goalFcfa < 0 ? 0 : goalFcfa;
    _updateActiveSalon((s) => s.copyWith(dailyRevenueGoalFcfa: safeGoal));
    _appendActivityLog('Objectif du jour défini : $safeGoal FCFA');
  }

  void addAppointment({
    required String clientName,
    String phone = '',
    required String serviceName,
    required String timeLabel,
  }) {
    final name = clientName.trim();
    if (name.isEmpty) return;
    final record = AppointmentRecord(
      id: 'rdv-${DateTime.now().millisecondsSinceEpoch}',
      clientName: name,
      phone: phone.trim(),
      serviceName: serviceName.trim().isEmpty
          ? 'Prestation'
          : serviceName.trim(),
      timeLabel: timeLabel.trim().isEmpty ? 'Aujourd’hui' : timeLabel.trim(),
    );
    _updateActiveSalon(
      (s) => s.copyWith(appointments: [record, ...s.appointments]),
    );
  }

  void toggleAppointmentDone(String appointmentId) {
    _updateActiveSalon(
      (s) => s.copyWith(
        appointments: s.appointments
            .map((a) => a.id == appointmentId ? a.copyWith(isDone: !a.isDone) : a)
            .toList(),
      ),
    );
  }

  void deleteAppointment(String appointmentId) {
    _updateActiveSalon(
      (s) => s.copyWith(
        appointments: s.appointments
            .where((a) => a.id != appointmentId)
            .toList(),
      ),
    );
  }

  void updateStaffMembers(List<String> members) {
    if (_staffMode) return;
    final cleaned = members
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .take(50)
        .toList();
    _updateActiveSalon((s) => s.copyWith(staffMembers: cleaned));
    _appendActivityLog('Mise à jour de l’équipe (${cleaned.length})');
  }

  /// Exports the active salon as a self-contained JSON backup string.
  String exportActiveSalonBackupJson() {
    return jsonEncode({
      'format': 'salon_fidele_backup_v1',
      'exportedAt': DateTime.now().toIso8601String(),
      'salon': activeSalon.toJson(),
    });
  }

  /// Restores the active salon data from a JSON backup created by
  /// [exportActiveSalonBackupJson]. Preserves the current salon ID & billing status.
  bool importActiveSalonBackupJson(String rawJson) {
    if (_staffMode) return false;
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final salonJson = decoded['salon'] as Map<String, dynamic>?;
      if (salonJson == null) return false;
      final restored = SalonTenant.fromJson(salonJson);
      _updateActiveSalon(
        (current) => current.copyWith(
          name: restored.name,
          city: restored.city,
          latitude: restored.latitude,
          longitude: restored.longitude,
          sector: restored.sector,
          brandColorValue: restored.brandColorValue,
          logoKey: restored.logoKey,
          logoBase64: restored.logoBase64,
          rules: restored.rules,
          services: restored.services,
          clients: restored.clients,
          sales: restored.sales,
          expenses: restored.expenses,
          stock: restored.stock,
          staffMembers: restored.staffMembers,
          paymentSettings: restored.paymentSettings,
          nextMemberNumber: restored.nextMemberNumber > current.nextMemberNumber
              ? restored.nextMemberNumber
              : current.nextMemberNumber,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Offline-verifiable subscription lease for the active salon.
  SubscriptionLease get activeLease => SubscriptionLease.issueLocal(
    salonId: activeSalon.id,
    plan: activeSalon.plan,
    expiresAt: activeSalon.subscriptionExpiresAt,
    isActive: activeSalon.isActive,
  );

  void updatePaymentSettings(PaymentSettings settings) {
    _updateActiveSalon((s) => s.copyWith(paymentSettings: settings));
  }

  /// Clear human-readable summary of the active loyalty rule.
  String get loyaltyRuleSummary {
    final r = activeSalon.rules;
    return switch (r.mode) {
      LoyaltyMode.visitsOnly =>
        '${r.visitsForFreeService} visites = 1 prestation offerte',
      LoyaltyMode.pointsOnly =>
        '${r.pointsPerVisit} pts / visite • Récompense à ${r.pointsRewardThreshold} pts',
      LoyaltyMode.both =>
        '${r.visitsForFreeService} visites = 1 offerte • ${r.pointsPerVisit} pts/visite (seuil ${r.pointsRewardThreshold} pts)',
    };
  }

  void _updateActiveSalon(SalonTenant Function(SalonTenant current) updater) {
    final updatedList = _db.salons
        .map((s) => s.id == activeSalon.id ? updater(s) : s)
        .toList();
    _db = _db.copyWith(salons: updatedList);
    syncQueue.enqueue(
      salonId: activeSalon.id,
      entityType: SyncEntityType.salon,
      entityId: activeSalon.id,
      operation: 'upsert',
      payload: {'updatedAt': DateTime.now().toIso8601String()},
    );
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

  /// Unified login with Firebase Auth + real-time Firestore sync (falls back
  /// cleanly to local credentials when offline or in unit tests).
  Future<UserRole> loginUnifiedAsync({
    required String identifier,
    required String password,
  }) async {
    if (isLoginRateLimited) return UserRole.none;

    final idClean = identifier.trim();
    final passClean = password.trim();
    if (idClean.isEmpty || passClean.isEmpty) return UserRole.none;

    // Try real Firebase Auth first when initialized
    if (cloudSync.isFirebaseInitialized) {
      final cred = await cloudSync.signInWithCloud(
        identifier: idClean,
        password: passClean,
      );
      if (cred != null) {
        _clearFailedLoginAttempts();
        // Keep Firebase Auth claims as the sole authority for Super Admin in cloud mode.
        final isClaimAdmin = await cloudSync.isCurrentUserSuperAdmin();
        final isAdmin = isClaimAdmin;
        _role = isAdmin ? UserRole.superAdmin : UserRole.salonManager;
        _startLiveCloudSync(isSuperAdmin: isAdmin);
        final remoteSalons = await cloudSync.fetchSalonsFromCloud(
          isSuperAdmin: isAdmin,
        );
        if (remoteSalons.isNotEmpty) {
          _mergeRemoteSalons(remoteSalons);
          if (!isAdmin) {
            _db = _db.copyWith(activeSalonId: remoteSalons.first.id);
          }
        }
        notifyListeners();
        return _role;
      }
      // If Firebase explicitly rate-limited this account/IP, lock immediately
      // without allowing local password guessing fallback.
      if (cloudSync.lastAuthErrorCode == 'too-many-requests') {
        _recordFailedLoginAttempt(forceLock: true);
        return UserRole.none;
      }
    }

    // Fallback to local offline authentication
    final localRole = loginUnified(identifier: idClean, password: passClean);
    if (localRole != UserRole.none && cloudSync.isFirebaseInitialized) {
      _startLiveCloudSync(isSuperAdmin: localRole == UserRole.superAdmin);
    }
    return localRole;
  }

  void _startLiveCloudSync({required bool isSuperAdmin}) {
    cloudSync.startSalonsListener(
      _mergeRemoteSalons,
      isSuperAdmin: isSuperAdmin,
    );
  }

  void _mergeRemoteSalons(List<SalonTenant> remoteSalons) {
    if (remoteSalons.isEmpty) return;
    final byId = <String, SalonTenant>{
      for (final s in _db.salons) s.id: s,
    };
    for (final remote in remoteSalons) {
      final existing = byId[remote.id];
      if (existing != null) {
        // Keep local-only rich lists (clients/sales/expenses/stock/logo) if remote doc omits them.
        byId[remote.id] = remote.copyWith(
          logoBase64: remote.logoBase64 ?? existing.logoBase64,
          managerPin: remote.managerPin.isEmpty
              ? existing.managerPin
              : remote.managerPin,
          clients: remote.clients.isEmpty ? existing.clients : remote.clients,
          sales: remote.sales.isEmpty ? existing.sales : remote.sales,
          expenses: remote.expenses.isEmpty
              ? existing.expenses
              : remote.expenses,
          stock: remote.stock.isEmpty ? existing.stock : remote.stock,
        );
      } else {
        byId[remote.id] = remote;
      }
    }
    _db = _db.copyWith(salons: byId.values.toList());
    notifyListeners();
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

    // 1. Check Super Admin only if a password hash has been explicitly set
    final isAdminConfigured =
        _db.superAdminUsername.isNotEmpty &&
        _db.superAdminPasswordHash.isNotEmpty;
    final isAdminUser =
        isAdminConfigured &&
        idClean.toLowerCase() == _db.superAdminUsername.toLowerCase();
    final isAdminPass =
        isAdminConfigured &&
        localHash(passClean) == _db.superAdminPasswordHash;
    if (isAdminUser && isAdminPass) {
      _clearFailedLoginAttempts();
      _role = UserRole.superAdmin;
      notifyListeners();
      return UserRole.superAdmin;
    }

    // 2. Match a salon by phone number or salon name (only if password is set)
    final digits = _normalizePhone(idClean);
    for (final salon in _db.salons) {
      if (salon.managerPin.isEmpty) continue;
      final salonDigits = _normalizePhone(salon.managerPhone);
      final phoneMatch =
          digits.isNotEmpty && salonDigits.isNotEmpty && digits == salonDigits;
      final nameMatch = salon.name.toLowerCase() == idClean.toLowerCase();
      if ((phoneMatch || nameMatch) && salon.managerPin == passClean) {
        _clearFailedLoginAttempts();
        _db = _db.copyWith(activeSalonId: salon.id);
        _role = UserRole.salonManager;
        notifyListeners();
        _persist();
        return UserRole.salonManager;
      }
    }

    _recordFailedLoginAttempt();
    return UserRole.none;
  }

  /// Replaces the database in unit/widget tests without shipping demo data in lib/.
  @visibleForTesting
  void loadDatabaseForTest(AppDatabase db) {
    _db = db;
    notifyListeners();
  }

  /// Manager login allows opening the lock screen if expired/suspended so
  /// they see the renewal instructions instead of being silently stuck.
  bool loginAsManager(String pin) {
    if (isLoginRateLimited) return false;
    if (activeSalon.managerPin.isEmpty) return false;
    if (pin.trim() == activeSalon.managerPin) {
      _clearFailedLoginAttempts();
      _role = UserRole.salonManager;
      notifyListeners();
      return true;
    }
    _recordFailedLoginAttempt();
    return false;
  }

  /// Self-service SaaS registration: creates a new salon with a 1-month free trial.
  /// Returns null if the phone number has already claimed a free trial.
  SalonTenant? registerSalonSelfService({
    required String name,
    required String city,
    double? latitude,
    double? longitude,
    required BusinessSector sector,
    required int brandColorValue,
    required String logoKey,
    String? logoBase64,
    List<String> specialtyKeys = const [],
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
      latitude: latitude,
      longitude: longitude,
      sector: sector,
      brandColorValue: brandColorValue,
      logoKey: logoKey,
      logoBase64: logoBase64,
      specialtyKeys: specialtyKeys,
      managerPin: managerPin.trim(),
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
    // Register & sync to Firebase Cloud in the background when online.
    if (cloudSync.isFirebaseInitialized) {
      final identifier = managerPhone.trim().isNotEmpty
          ? managerPhone.trim()
          : newSalon.name;
      cloudSync
          .registerWithCloud(
            identifier: identifier,
            password: newSalon.managerPin,
          )
          .then((cred) async {
            if (cred != null) {
              await cloudSync.pushSalon(newSalon);
              _startLiveCloudSync(isSuperAdmin: false);
            }
          });
    }
    return newSalon;
  }

  bool loginAsSuperAdmin({
    required String username,
    required String password,
  }) {
    if (isLoginRateLimited) return false;
    final userOk =
        _db.superAdminUsername.isNotEmpty &&
        username.trim().toLowerCase() == _db.superAdminUsername.toLowerCase();
    final passOk =
        _db.superAdminPasswordHash.isNotEmpty &&
        localHash(password.trim()) == _db.superAdminPasswordHash;
    if (userOk && passOk) {
      _clearFailedLoginAttempts();
      _role = UserRole.superAdmin;
      notifyListeners();
      return true;
    }
    _recordFailedLoginAttempt();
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
    cloudSync.signOutCloud();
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

  bool verifySuperAdminPassword(String password) {
    final trimmed = password.trim();
    if (trimmed.isEmpty) return false;
    if (_db.superAdminPasswordHash.isEmpty) return false;
    return localHash(trimmed) == _db.superAdminPasswordHash;
  }

  /// Sends a salon to the trash (soft delete). It can be restored later.
  void moveSalonToTrash(String salonId) {
    if (!isSuperAdmin) return;
    final updated = _db.salons.map((s) {
      if (s.id != salonId) return s;
      return s.copyWith(
        isActive: false,
        isDeleted: true,
        deletedAt: DateTime.now(),
      );
    }).toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  /// Restores a salon from the trash back into active management.
  void restoreSalonFromTrash(String salonId) {
    if (!isSuperAdmin) return;
    final updated = _db.salons.map((s) {
      if (s.id != salonId) return s;
      return s.copyWith(
        isActive: true,
        isDeleted: false,
        clearDeletedAt: true,
      );
    }).toList();
    _db = _db.copyWith(salons: updated);
    notifyListeners();
    _persist();
  }

  /// Permanently deletes a salon after verifying the Super Admin code.
  bool deleteSalonPermanently(
    String salonId, {
    required String adminPassword,
  }) {
    if (!isSuperAdmin) return false;
    if (_db.superAdminPasswordHash.isNotEmpty &&
        !verifySuperAdminPassword(adminPassword)) {
      return false;
    }
    final remaining = _db.salons.where((s) => s.id != salonId).toList();
    final nextActive = _db.activeSalonId == salonId
        ? (remaining.isNotEmpty ? remaining.first.id : '')
        : _db.activeSalonId;
    _db = _db.copyWith(salons: remaining, activeSalonId: nextActive);
    notifyListeners();
    _persist();
    return true;
  }

  /// Super Admin resets a salon manager's forgotten password remotely/locally.
  bool resetManagerPassword({
    required String salonId,
    required String newPassword,
  }) {
    final cleaned = newPassword.trim();
    if (cleaned.length < 6) return false;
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
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    required BusinessSector sector,
    required int brandColorValue,
    required String logoKey,
    String? logoBase64,
    bool clearLogoBase64 = false,
    List<String>? specialtyKeys,
    required String managerPin,
  }) {
    if (_staffMode) return;
    _updateActiveSalon(
      (s) => s.copyWith(
        name: name.trim().isEmpty ? s.name : name.trim(),
        city: city.trim(),
        latitude: latitude,
        longitude: longitude,
        clearCoordinates: clearCoordinates,
        sector: sector,
        brandColorValue: brandColorValue,
        logoKey: logoKey,
        logoBase64: logoBase64,
        clearLogoBase64: clearLogoBase64,
        specialtyKeys: specialtyKeys,
        managerPin: managerPin.trim().isEmpty ? s.managerPin : managerPin.trim(),
      ),
    );
  }

  void updateLoyaltyRules(LoyaltyRules rules) {
    if (_staffMode) return;
    _updateActiveSalon((s) => s.copyWith(rules: rules));
    _appendActivityLog('Modification des règles de fidélité');
  }

  void upsertService({
    String? existingId,
    required String name,
    required int priceFcfa,
    required int durationMinutes,
    int? pointsOverride,
  }) {
    if (_staffMode) return;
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
    String staffName = '',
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
        staffName: staffName.trim(),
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
    String staffName = '',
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
      staffName: staffName.trim(),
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

  /// Returns the most recent sales for a specific client (newest first).
  List<SaleRecord> recentSalesForClient(String clientId, {int limit = 5}) {
    return activeSalon.sales
        .where((s) => s.clientId == clientId)
        .take(limit)
        .toList();
  }

  /// Cancels a sale recorded today (to fix a cashier mistake) and restores
  /// client points/visits/reward when applicable.
  bool cancelSaleToday(String saleId) {
    final now = DateTime.now();
    final idx = activeSalon.sales.indexWhere((s) => s.id == saleId);
    if (idx < 0) return false;
    final sale = activeSalon.sales[idx];
    final isToday = sale.createdAt.year == now.year &&
        sale.createdAt.month == now.month &&
        sale.createdAt.day == now.day;
    if (!isToday) return false;

    _updateActiveSalon((s) {
      final updatedSales = s.sales.where((item) => item.id != saleId).toList();
      final updatedClients = sale.clientId == null
          ? s.clients
          : s.clients.map((c) {
              if (c.id != sale.clientId) return c;
              final nextTotal = (c.totalVisits - 1).clamp(0, 999999);
              final nextCycle = (c.cycleVisits - 1).clamp(0, 999999);
              final nextPoints = (c.pointsBalance - sale.pointsEarned).clamp(
                0,
                999999,
              );
              final nextLifetime = (c.lifetimePoints - sale.pointsEarned).clamp(
                0,
                999999,
              );
              final nextFree = sale.isRewardUsed
                  ? c.freeRewardsReady + 1
                  : c.freeRewardsReady;
              return c.copyWith(
                totalVisits: nextTotal,
                cycleVisits: nextCycle,
                pointsBalance: nextPoints,
                lifetimePoints: nextLifetime,
                freeRewardsReady: nextFree,
              );
            }).toList();
      return s.copyWith(sales: updatedSales, clients: updatedClients);
    });
    return true;
  }

  bool isClientInactive(ClientProfile client, {int days = 30}) {
    return DateTime.now().difference(client.lastVisitAt).inDays >= days;
  }

  int inactiveClientsCount({int days = 30}) {
    return activeSalon.clients
        .where((c) => isClientInactive(c, days: days))
        .length;
  }

  /// Generates a concise WhatsApp-ready cashbox & stock report.
  String buildDailyReportText(BudgetPeriod period) {
    final salon = activeSalon;
    final summary = summaryForPeriod(period);
    final payments = salon.paymentSettings;
    final lowItems = salon.stock.where((i) => i.isLowStock).toList();
    final lines = <String>[
      'Bilan ${salon.name} (${period.label})',
      'Passages : ${summary.salesCount}',
      'Recettes : ${formatFcfa(summary.revenueFcfa)}',
      if (payments.enableCash) '- Espèces : ${formatFcfa(summary.cashFcfa)}',
      if (payments.enableMobileMoney)
        '- Mobile Money : ${formatFcfa(summary.mobileMoneyFcfa)}',
      if (payments.enableCard) '- Carte : ${formatFcfa(summary.cardFcfa)}',
      'Dépenses : ${formatFcfa(summary.expensesFcfa)}',
      'Bénéfice net : ${formatFcfa(summary.netProfitFcfa)}',
      'Panier moyen : ${formatFcfa(summary.averageTicketFcfa)}',
      if (lowItems.isNotEmpty)
        'Alertes stock bas (${lowItems.length}) : ${lowItems.map((i) => '${i.name} (${i.quantity})').join(', ')}',
    ];
    return lines.join('\n');
  }

  String _csvCell(Object? value) {
    final raw = (value ?? '').toString().replaceAll('"', '""');
    return '"$raw"';
  }

  /// Semicolon-separated CSV (opens cleanly in French Excel / Google Sheets).
  String buildCashboxCsv(BudgetPeriod period) {
    final buf = StringBuffer()
      ..writeln('Type;Date;Libelle;Client;Paiement;Montant_FCFA');
    for (final s in salesForPeriod(period)) {
      buf.writeln(
        [
          _csvCell('Recette'),
          _csvCell(formatDateTimeShort(s.createdAt)),
          _csvCell(s.serviceName),
          _csvCell(s.clientLabel),
          _csvCell(s.paymentMethod.label),
          _csvCell(s.amountFcfa),
        ].join(';'),
      );
    }
    for (final e in expensesForPeriod(period)) {
      buf.writeln(
        [
          _csvCell('Depense'),
          _csvCell(formatDateTimeShort(e.createdAt)),
          _csvCell(e.title),
          _csvCell(e.category),
          _csvCell(''),
          _csvCell(-e.amountFcfa),
        ].join(';'),
      );
    }
    return buf.toString();
  }

  /// Semicolon-separated CSV for stock inventory.
  String buildStockCsv() {
    final buf = StringBuffer()
      ..writeln('Produit;Categorie;Quantite;Seuil_Alerte;Achat_FCFA;Vente_FCFA');
    for (final item in activeSalon.stock) {
      buf.writeln(
        [
          _csvCell(item.name),
          _csvCell(item.category),
          _csvCell(item.quantity),
          _csvCell(item.minAlertQty),
          _csvCell(item.buyPriceFcfa),
          _csvCell(item.sellPriceFcfa),
        ].join(';'),
      );
    }
    return buf.toString();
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
