import 'package:flutter/foundation.dart';

import '../models/salon_models.dart';

/// Status of the optional free Firebase Spark cloud synchronization.
enum CloudSyncMode {
  localOnly('Hors-ligne (local)'),
  readyToConnect('Prêt pour Firebase Spark'),
  synced('Synchronisé');

  const CloudSyncMode(this.label);
  final String label;
}

/// Configuration for the live Firebase Spark project (`salon-a1ff9`).
class FirebaseCloudConfig {
  const FirebaseCloudConfig({
    this.projectId = 'salon-a1ff9',
    this.hostingUrl = 'https://salon-a1ff9.web.app',
  });

  final String projectId;
  final String hostingUrl;

  bool get isConfigured => projectId.trim().isNotEmpty;

  /// Generates the white-label QR client URL for a specific salon.
  String buildClientQrUrl(SalonTenant salon) {
    final base = hostingUrl.trim().isNotEmpty
        ? hostingUrl.trim()
        : 'https://$projectId.web.app';
    final hex = salon.brandColorValue
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();
    final phoneDigits = salon.managerPhone.replaceAll(RegExp(r'\D'), '');
    final formattedPhone = phoneDigits.length == 9 && phoneDigits.startsWith('6')
        ? '237$phoneDigits'
        : phoneDigits;
    final uri = Uri.parse(base).replace(
      queryParameters: {
        'salon': salon.name,
        'sector': salon.sector.label,
        if (salon.city.trim().isNotEmpty) 'city': salon.city.trim(),
        if (formattedPhone.isNotEmpty) 'tel': formattedPhone,
        'color': hex,
        'pts': '${salon.rules.pointsPerVisit}',
        'seuil': '${salon.rules.pointsRewardThreshold}',
        'visites': '${salon.rules.visitsForFreeService}',
        'parrain': '${salon.rules.referralBonusReferrer}',
      },
    );
    return uri.toString();
  }
}

/// Document serialization helpers matching the deployed `firestore.rules`
/// schema for project `salon-a1ff9`.
class FirestorePaths {
  FirestorePaths._();

  static String salon(String salonId) => 'salons/$salonId';
  static String publicBranding(String salonId) =>
      'salons/$salonId/public/branding';
  static String clients(String salonId) => 'salons/$salonId/clients';
  static String sales(String salonId) => 'salons/$salonId/sales';
  static String expenses(String salonId) => 'salons/$salonId/expenses';
  static String notifications(String salonId) =>
      'salons/$salonId/notifications';

  /// Structured push notification payload ready for Firebase Cloud Messaging.
  static Map<String, dynamic> buildVisitNotificationPayload({
    required SalonTenant salon,
    required ClientProfile client,
    required int pointsEarned,
    required String statusLabel,
  }) {
    return {
      'salonId': salon.id,
      'salonName': salon.name,
      'clientId': client.id,
      'memberCode': client.memberCode,
      'title': '🎉 Visite validée chez ${salon.name}',
      'body': '+$pointsEarned pts ! $statusLabel',
      'pointsEarned': pointsEarned,
      'status': 'pending',
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  /// Safe public payload containing NO PII (matches `isValidPublicBranding`).
  static Map<String, dynamic> toPublicBrandingDoc(SalonTenant salon) {
    return {
      'name': salon.name,
      'city': salon.city,
      'sector': salon.sector.name,
      'brandColorValue': salon.brandColorValue,
      'logoKey': salon.logoKey,
      'isActive': salon.isActive,
      'rules': salon.rules.toJson(),
    };
  }

  /// Protected salon payload (excludes plaintext `managerPin`).
  static Map<String, dynamic> toProtectedSalonDoc(
    SalonTenant salon, {
    required String managerUid,
  }) {
    return {
      'id': salon.id,
      'name': salon.name,
      'city': salon.city,
      'sector': salon.sector.name,
      'brandColorValue': salon.brandColorValue,
      'logoKey': salon.logoKey,
      'isActive': salon.isActive,
      'managerUid': managerUid,
      'adminNote': salon.adminNote,
      'rules': salon.rules.toJson(),
      'services': salon.services.map((e) => e.toJson()).toList(),
      'nextMemberNumber': salon.nextMemberNumber,
    };
  }
}

/// Offline-first sync boundary between [AppController] and Cloud Firestore.
class CloudSyncService {
  CloudSyncService({
    this.config = const FirebaseCloudConfig(),
  });

  final FirebaseCloudConfig config;

  CloudSyncMode get mode =>
      config.isConfigured ? CloudSyncMode.readyToConnect : CloudSyncMode.localOnly;

  Future<void> pushDatabaseSnapshot(AppDatabase db) async {
    if (!config.isConfigured) return;
    if (kDebugMode) {
      debugPrint(
        '[CloudSync] Snapshot prêt pour Firebase (${config.projectId}) — '
        '${db.salons.length} salon(s).',
      );
    }
  }
}
