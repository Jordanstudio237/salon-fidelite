import 'dart:convert';

enum LoyaltyTier {
  bronze('Bronze', 0, 'Accès aux offres fidélité de base'),
  argent('Argent', 300, '+10% de points sur chaque visite'),
  or('Or', 700, 'Soin offert le mois d’anniversaire & priorité RDV');

  const LoyaltyTier(this.label, this.minPoints, this.perk);

  final String label;
  final int minPoints;
  final String perk;

  static LoyaltyTier fromTotalPoints(int totalPoints) {
    if (totalPoints >= LoyaltyTier.or.minPoints) return LoyaltyTier.or;
    if (totalPoints >= LoyaltyTier.argent.minPoints) return LoyaltyTier.argent;
    return LoyaltyTier.bronze;
  }

  LoyaltyTier? get nextTier {
    return switch (this) {
      LoyaltyTier.bronze => LoyaltyTier.argent,
      LoyaltyTier.argent => LoyaltyTier.or,
      LoyaltyTier.or => null,
    };
  }
}

class HairService {
  const HairService({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.priceEur,
    required this.pointsEarned,
  });

  final String id;
  final String name;
  final int durationMinutes;
  final int priceEur;
  final int pointsEarned;
}

class Stylist {
  const Stylist({
    required this.id,
    required this.name,
    required this.specialty,
    required this.initials,
  });

  final String id;
  final String name;
  final String specialty;
  final String initials;
}

class RewardItem {
  const RewardItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.pointsCost,
    required this.category,
    required this.iconName,
  });

  final String id;
  final String title;
  final String subtitle;
  final int pointsCost;
  final String category;
  final String iconName;
}

class RedeemedVoucher {
  const RedeemedVoucher({
    required this.code,
    required this.rewardId,
    required this.title,
    required this.createdAt,
    required this.used,
  });

  final String code;
  final String rewardId;
  final String title;
  final DateTime createdAt;
  final bool used;

  RedeemedVoucher copyWith({bool? used}) {
    return RedeemedVoucher(
      code: code,
      rewardId: rewardId,
      title: title,
      createdAt: createdAt,
      used: used ?? this.used,
    );
  }

  Map<String, dynamic> toJson() => {
    'code': code,
    'rewardId': rewardId,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'used': used,
  };

  factory RedeemedVoucher.fromJson(Map<String, dynamic> json) {
    return RedeemedVoucher(
      code: json['code'] as String,
      rewardId: json['rewardId'] as String,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      used: json['used'] as bool? ?? false,
    );
  }
}

class VisitRecord {
  const VisitRecord({
    required this.id,
    required this.serviceName,
    required this.stylistName,
    required this.date,
    required this.pointsEarned,
    required this.priceEur,
    this.note = '',
  });

  final String id;
  final String serviceName;
  final String stylistName;
  final DateTime date;
  final int pointsEarned;
  final int priceEur;
  final String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'serviceName': serviceName,
    'stylistName': stylistName,
    'date': date.toIso8601String(),
    'pointsEarned': pointsEarned,
    'priceEur': priceEur,
    'note': note,
  };

  factory VisitRecord.fromJson(Map<String, dynamic> json) {
    return VisitRecord(
      id: json['id'] as String,
      serviceName: json['serviceName'] as String,
      stylistName: json['stylistName'] as String,
      date: DateTime.parse(json['date'] as String),
      pointsEarned: json['pointsEarned'] as int,
      priceEur: json['priceEur'] as int,
      note: json['note'] as String? ?? '',
    );
  }
}

class AppointmentItem {
  const AppointmentItem({
    required this.id,
    required this.serviceName,
    required this.stylistName,
    required this.dateTime,
    required this.durationMinutes,
    required this.priceEur,
    required this.pointsToEarn,
  });

  final String id;
  final String serviceName;
  final String stylistName;
  final DateTime dateTime;
  final int durationMinutes;
  final int priceEur;
  final int pointsToEarn;

  Map<String, dynamic> toJson() => {
    'id': id,
    'serviceName': serviceName,
    'stylistName': stylistName,
    'dateTime': dateTime.toIso8601String(),
    'durationMinutes': durationMinutes,
    'priceEur': priceEur,
    'pointsToEarn': pointsToEarn,
  };

  factory AppointmentItem.fromJson(Map<String, dynamic> json) {
    return AppointmentItem(
      id: json['id'] as String,
      serviceName: json['serviceName'] as String,
      stylistName: json['stylistName'] as String,
      dateTime: DateTime.parse(json['dateTime'] as String),
      durationMinutes: json['durationMinutes'] as int,
      priceEur: json['priceEur'] as int,
      pointsToEarn: json['pointsToEarn'] as int,
    );
  }
}

class SalonState {
  const SalonState({
    required this.clientName,
    required this.clientCode,
    required this.referralCode,
    required this.hairPreference,
    required this.birthdayMonth,
    required this.stamps,
    required this.stampsGoal,
    required this.pointsBalance,
    required this.lifetimePoints,
    required this.freeRewardsReady,
    required this.vouchers,
    required this.visits,
    required this.appointments,
  });

  final String clientName;
  final String clientCode;
  final String referralCode;
  final String hairPreference;
  final String birthdayMonth;
  final int stamps;
  final int stampsGoal;
  final int pointsBalance;
  final int lifetimePoints;
  final int freeRewardsReady;
  final List<RedeemedVoucher> vouchers;
  final List<VisitRecord> visits;
  final List<AppointmentItem> appointments;

  LoyaltyTier get tier => LoyaltyTier.fromTotalPoints(lifetimePoints);

  SalonState copyWith({
    String? clientName,
    String? hairPreference,
    int? stamps,
    int? pointsBalance,
    int? lifetimePoints,
    int? freeRewardsReady,
    List<RedeemedVoucher>? vouchers,
    List<VisitRecord>? visits,
    List<AppointmentItem>? appointments,
  }) {
    return SalonState(
      clientName: clientName ?? this.clientName,
      clientCode: clientCode,
      referralCode: referralCode,
      hairPreference: hairPreference ?? this.hairPreference,
      birthdayMonth: birthdayMonth,
      stamps: stamps ?? this.stamps,
      stampsGoal: stampsGoal,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      lifetimePoints: lifetimePoints ?? this.lifetimePoints,
      freeRewardsReady: freeRewardsReady ?? this.freeRewardsReady,
      vouchers: vouchers ?? this.vouchers,
      visits: visits ?? this.visits,
      appointments: appointments ?? this.appointments,
    );
  }

  String toRawJson() => jsonEncode({
    'clientName': clientName,
    'clientCode': clientCode,
    'referralCode': referralCode,
    'hairPreference': hairPreference,
    'birthdayMonth': birthdayMonth,
    'stamps': stamps,
    'stampsGoal': stampsGoal,
    'pointsBalance': pointsBalance,
    'lifetimePoints': lifetimePoints,
    'freeRewardsReady': freeRewardsReady,
    'vouchers': vouchers.map((v) => v.toJson()).toList(),
    'visits': visits.map((v) => v.toJson()).toList(),
    'appointments': appointments.map((a) => a.toJson()).toList(),
  });

  factory SalonState.fromRawJson(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return SalonState(
      clientName: json['clientName'] as String,
      clientCode: json['clientCode'] as String,
      referralCode: json['referralCode'] as String,
      hairPreference: json['hairPreference'] as String? ?? 'Balayage naturel',
      birthdayMonth: json['birthdayMonth'] as String? ?? 'Mars',
      stamps: json['stamps'] as int,
      stampsGoal: json['stampsGoal'] as int? ?? 10,
      pointsBalance: json['pointsBalance'] as int,
      lifetimePoints: json['lifetimePoints'] as int,
      freeRewardsReady: json['freeRewardsReady'] as int? ?? 0,
      vouchers: (json['vouchers'] as List<dynamic>? ?? [])
          .map((e) => RedeemedVoucher.fromJson(e as Map<String, dynamic>))
          .toList(),
      visits: (json['visits'] as List<dynamic>? ?? [])
          .map((e) => VisitRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      appointments: (json['appointments'] as List<dynamic>? ?? [])
          .map((e) => AppointmentItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

String formatFrenchDate(DateTime date) {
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String formatFrenchDateTime(DateTime date) {
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return '${formatFrenchDate(date)} à ${hh}h$mm';
}
