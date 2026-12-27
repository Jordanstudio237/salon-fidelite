import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_catalog.dart';
import '../models/loyalty_models.dart';

class LoyaltyController extends ChangeNotifier {
  LoyaltyController() : _state = MockCatalog.initialState();

  static const String _storageKey = 'salon_fidelite_state_v1';

  SalonState _state;
  bool _loaded = false;

  SalonState get state => _state;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        _state = SalonState.fromRawJson(raw);
      }
    } catch (_) {
      // Fall back cleanly to demo data if storage cannot be read.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, _state.toRawJson());
    } catch (_) {
      // Non-fatal in test or restricted environments.
    }
  }

  /// Adds a completed visit (stamp + points + history entry).
  /// When the stamp card reaches [SalonState.stampsGoal], resets stamps and
  /// grants one free salon reward.
  Future<bool> registerVisit({
    required HairService service,
    required Stylist stylist,
    String note = '',
  }) async {
    final bonusMultiplier = _state.tier == LoyaltyTier.bronze ? 1.0 : 1.1;
    final earnedPoints = (service.pointsEarned * bonusMultiplier).round();

    var nextStamps = _state.stamps + 1;
    var nextFreeRewards = _state.freeRewardsReady;
    var unlockedFreeReward = false;

    if (nextStamps >= _state.stampsGoal) {
      nextStamps -= _state.stampsGoal;
      nextFreeRewards += 1;
      unlockedFreeReward = true;
    }

    final record = VisitRecord(
      id: 'v-${DateTime.now().millisecondsSinceEpoch}',
      serviceName: service.name,
      stylistName: stylist.name,
      date: DateTime.now(),
      pointsEarned: earnedPoints,
      priceEur: service.priceEur,
      note: note.trim(),
    );

    _state = _state.copyWith(
      stamps: nextStamps,
      pointsBalance: _state.pointsBalance + earnedPoints,
      lifetimePoints: _state.lifetimePoints + earnedPoints,
      freeRewardsReady: nextFreeRewards,
      visits: [record, ..._state.visits],
    );
    notifyListeners();
    await _persist();
    return unlockedFreeReward;
  }

  Future<void> claimFreeStampReward() async {
    if (_state.freeRewardsReady <= 0) return;

    final voucher = RedeemedVoucher(
      code: _generateCode('VIP'),
      rewardId: 'carte-complete',
      title: '10e visite : Soin ou Brushing offert',
      createdAt: DateTime.now(),
      used: false,
    );

    _state = _state.copyWith(
      freeRewardsReady: _state.freeRewardsReady - 1,
      vouchers: [voucher, ..._state.vouchers],
    );
    notifyListeners();
    await _persist();
  }

  Future<RedeemedVoucher?> redeemReward(RewardItem reward) async {
    if (_state.pointsBalance < reward.pointsCost) return null;

    final voucher = RedeemedVoucher(
      code: _generateCode('ATL'),
      rewardId: reward.id,
      title: reward.title,
      createdAt: DateTime.now(),
      used: false,
    );

    _state = _state.copyWith(
      pointsBalance: _state.pointsBalance - reward.pointsCost,
      vouchers: [voucher, ..._state.vouchers],
    );
    notifyListeners();
    await _persist();
    return voucher;
  }

  Future<void> markVoucherUsed(String code) async {
    final updated = _state.vouchers
        .map((v) => v.code == code ? v.copyWith(used: true) : v)
        .toList();
    _state = _state.copyWith(vouchers: updated);
    notifyListeners();
    await _persist();
  }

  Future<void> bookAppointment({
    required HairService service,
    required Stylist stylist,
    required DateTime dateTime,
  }) async {
    final appointment = AppointmentItem(
      id: 'a-${DateTime.now().millisecondsSinceEpoch}',
      serviceName: service.name,
      stylistName: stylist.name,
      dateTime: dateTime,
      durationMinutes: service.durationMinutes,
      priceEur: service.priceEur,
      pointsToEarn: service.pointsEarned,
    );

    final updated = [..._state.appointments, appointment]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    _state = _state.copyWith(appointments: updated);
    notifyListeners();
    await _persist();
  }

  Future<void> cancelAppointment(String id) async {
    final updated = _state.appointments.where((a) => a.id != id).toList();
    _state = _state.copyWith(appointments: updated);
    notifyListeners();
    await _persist();
  }

  Future<void> updateProfile({
    required String clientName,
    required String hairPreference,
  }) async {
    _state = _state.copyWith(
      clientName: clientName.trim().isEmpty
          ? _state.clientName
          : clientName.trim(),
      hairPreference: hairPreference.trim(),
    );
    notifyListeners();
    await _persist();
  }

  Future<void> resetDemoData() async {
    _state = MockCatalog.initialState();
    notifyListeners();
    await _persist();
  }

  String _generateCode(String prefix) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    final suffix = List.generate(
      4,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
    return '$prefix-$suffix';
  }
}
