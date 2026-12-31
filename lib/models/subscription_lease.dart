import 'salon_models.dart';

/// Server-issued offline subscription lease schema.
///
/// In production, a Firebase Cloud Function signs this payload using a private
/// secret so the client can enforce expiration even without network access.
class SubscriptionLease {
  const SubscriptionLease({
    required this.salonId,
    required this.plan,
    required this.status,
    required this.issuedAt,
    required this.expiresAt,
    this.graceDays = 3,
    required this.signature,
  });

  final String salonId;
  final SubscriptionPlan plan;

  /// Canonical server status: `trial` | `active` | `expired` | `blocked`.
  final String status;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final int graceDays;
  final String signature;

  DateTime get hardLockAt => expiresAt.add(Duration(days: graceDays));

  bool get isValidSignature =>
      signature == _computeLocalSeal(
        salonId: salonId,
        plan: plan,
        status: status,
        issuedAt: issuedAt,
        expiresAt: expiresAt,
        graceDays: graceDays,
      );

  bool isExpiredAt(DateTime referenceTime) =>
      referenceTime.isAfter(hardLockAt) || status == 'expired';

  bool isInGracePeriodAt(DateTime referenceTime) =>
      referenceTime.isAfter(expiresAt) && !referenceTime.isAfter(hardLockAt);

  bool isBlocked(DateTime referenceTime) {
    if (!isValidSignature) return true;
    if (status == 'blocked') return true;
    return isExpiredAt(referenceTime);
  }

  /// Creates a locally sealed lease for offline fallback / unit tests.
  factory SubscriptionLease.issueLocal({
    required String salonId,
    required SubscriptionPlan plan,
    required DateTime expiresAt,
    required bool isActive,
    int graceDays = 3,
    DateTime? issuedAt,
  }) {
    final now = issuedAt ?? DateTime.now();
    final canonicalStatus = !isActive
        ? 'blocked'
        : (now.isAfter(expiresAt.add(Duration(days: graceDays)))
              ? 'expired'
              : (plan == SubscriptionPlan.trial ? 'trial' : 'active'));

    return SubscriptionLease(
      salonId: salonId,
      plan: plan,
      status: canonicalStatus,
      issuedAt: now,
      expiresAt: expiresAt,
      graceDays: graceDays,
      signature: _computeLocalSeal(
        salonId: salonId,
        plan: plan,
        status: canonicalStatus,
        issuedAt: now,
        expiresAt: expiresAt,
        graceDays: graceDays,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'salon_id': salonId,
    'plan': plan.name,
    'status': status,
    'issued_at': issuedAt.toIso8601String(),
    'expires_at': expiresAt.toIso8601String(),
    'grace_days': graceDays,
    'signature': signature,
  };

  factory SubscriptionLease.fromJson(Map<String, dynamic> json) {
    return SubscriptionLease(
      salonId: json['salon_id'] as String,
      plan: SubscriptionPlan.fromName(json['plan'] as String?),
      status: json['status'] as String? ?? 'expired',
      issuedAt: DateTime.parse(json['issued_at'] as String),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      graceDays: json['grace_days'] as int? ?? 3,
      signature: json['signature'] as String? ?? '',
    );
  }

  static String _computeLocalSeal({
    required String salonId,
    required SubscriptionPlan plan,
    required String status,
    required DateTime issuedAt,
    required DateTime expiresAt,
    required int graceDays,
  }) {
    return localHash(
      '$salonId|${plan.name}|$status|${issuedAt.toIso8601String()}|${expiresAt.toIso8601String()}|$graceDays',
    );
  }
}
