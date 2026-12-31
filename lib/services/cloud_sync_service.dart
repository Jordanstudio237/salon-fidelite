import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/salon_models.dart';

/// Status of the free Firebase Spark cloud synchronization.
enum CloudSyncMode {
  localOnly('Hors-ligne (local)'),
  readyToConnect('Prêt pour Firebase Spark'),
  synced('Synchronisé en temps réel');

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
        'id': salon.id,
        'salon': salon.name,
        'sector': salon.sector.label,
        if (salon.city.trim().isNotEmpty) 'city': salon.city.trim(),
        if (salon.hasCoordinates)
          'geo':
              '${salon.latitude!.toStringAsFixed(6)},${salon.longitude!.toStringAsFixed(6)}',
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

  /// Converts a phone number, username, or email into a Firebase Auth email.
  static String identifierToAuthEmail(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.contains('@')) return trimmed;
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 6) return '$digits@salonfidele.app';
    final safe = trimmed.replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    return '${safe.isEmpty ? 'user' : safe}@salonfidele.app';
  }

  /// Safe public payload containing NO PII (matches `isValidPublicBranding`).
  static Map<String, dynamic> toPublicBrandingDoc(SalonTenant salon) {
    return {
      'name': salon.name,
      'city': salon.city,
      if (salon.latitude != null) 'latitude': salon.latitude,
      if (salon.longitude != null) 'longitude': salon.longitude,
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
    bool includeAdminNote = false,
  }) {
    return {
      'id': salon.id,
      'name': salon.name,
      'city': salon.city,
      if (salon.latitude != null) 'latitude': salon.latitude,
      if (salon.longitude != null) 'longitude': salon.longitude,
      'sector': salon.sector.name,
      'brandColorValue': salon.brandColorValue,
      'logoKey': salon.logoKey,
      'isActive': salon.isActive,
      'managerUid': managerUid,
      if (includeAdminNote) 'adminNote': salon.adminNote,
      'rules': salon.rules.toJson(),
      'services': salon.services.map((e) => e.toJson()).toList(),
      'nextMemberNumber': salon.nextMemberNumber,
    };
  }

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
}

/// Offline-first sync boundary between [AppController], Firebase Auth, and
/// Cloud Firestore (`salon-a1ff9`).
class CloudSyncService {
  CloudSyncService({
    this.config = const FirebaseCloudConfig(),
  });

  final FirebaseCloudConfig config;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _salonsSub;
  String? lastAuthErrorCode;

  bool get isFirebaseInitialized {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  User? get currentUser {
    if (!isFirebaseInitialized) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  CloudSyncMode get mode {
    if (!config.isConfigured) return CloudSyncMode.localOnly;
    if (isFirebaseInitialized && currentUser != null) {
      return CloudSyncMode.synced;
    }
    return CloudSyncMode.readyToConnect;
  }

  /// Signs in via Firebase Auth. Returns the [UserCredential] on success,
  /// or `null` if Firebase is not initialized or credentials/network fail.
  Future<UserCredential?> signInWithCloud({
    required String identifier,
    required String password,
  }) async {
    lastAuthErrorCode = null;
    if (!isFirebaseInitialized) {
      lastAuthErrorCode = 'firebase-not-initialized';
      return null;
    }
    try {
      final email = FirestorePaths.identifierToAuthEmail(identifier);
      return await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password.trim(),
      );
    } on FirebaseAuthException catch (e) {
      lastAuthErrorCode = e.code;
      if (kDebugMode) debugPrint('[CloudSync] Sign-in error: ${e.code} ${e.message}');
      return null;
    } catch (e) {
      lastAuthErrorCode = 'unknown';
      if (kDebugMode) debugPrint('[CloudSync] Sign-in error: $e');
      return null;
    }
  }

  /// Creates a Firebase Auth account for self-service salon registration.
  Future<UserCredential?> registerWithCloud({
    required String identifier,
    required String password,
  }) async {
    if (!isFirebaseInitialized) return null;
    try {
      final email = FirestorePaths.identifierToAuthEmail(identifier);
      return await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password.trim(),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[CloudSync] Register error: $e');
      return null;
    }
  }

  Future<bool> isCurrentUserSuperAdmin() async {
    final user = currentUser;
    if (user == null) return false;
    try {
      final token = await user.getIdTokenResult();
      return token.claims?['role'] == 'super_admin';
    } catch (_) {
      return false;
    }
  }

  Future<void> signOutCloud() async {
    await stopSalonsListener();
    if (!isFirebaseInitialized) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  /// Starts a real-time Firestore listener on `salons` for Super Admin / Manager.
  void startSalonsListener(
    void Function(List<SalonTenant> salons) onUpdate, {
    required bool isSuperAdmin,
  }) {
    final user = currentUser;
    if (!isFirebaseInitialized || user == null) return;
    _salonsSub?.cancel();

    final Query<Map<String, dynamic>> query = isSuperAdmin
        ? FirebaseFirestore.instance.collection('salons')
        : FirebaseFirestore.instance
              .collection('salons')
              .where('managerUid', isEqualTo: user.uid);

    _salonsSub = query.snapshots().listen(
      (snap) {
        final salons = snap.docs
            .map((doc) {
              try {
                return SalonTenant.fromJson({'id': doc.id, ...doc.data()});
              } catch (_) {
                return null;
              }
            })
            .whereType<SalonTenant>()
            .toList();
        if (salons.isNotEmpty) {
          onUpdate(salons);
        }
      },
      onError: (Object e) {
        if (kDebugMode) debugPrint('[CloudSync] Listener error: $e');
      },
    );
  }

  Future<void> stopSalonsListener() async {
    await _salonsSub?.cancel();
    _salonsSub = null;
  }

  /// Pulls the latest salon list visible to the signed-in Firebase Auth user.
  Future<List<SalonTenant>> fetchSalonsFromCloud({
    bool isSuperAdmin = false,
  }) async {
    final user = currentUser;
    if (!isFirebaseInitialized || user == null) return const [];
    try {
      final Query<Map<String, dynamic>> query = isSuperAdmin
          ? FirebaseFirestore.instance.collection('salons')
          : FirebaseFirestore.instance
                .collection('salons')
                .where('managerUid', isEqualTo: user.uid);
      final snap = await query.get();
      return snap.docs
          .map((doc) {
            try {
              return SalonTenant.fromJson({'id': doc.id, ...doc.data()});
            } catch (_) {
              return null;
            }
          })
          .whereType<SalonTenant>()
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[CloudSync] Pull error: $e');
      return const [];
    }
  }

  /// Pushes a single salon document and its public branding.
  Future<void> pushSalon(SalonTenant salon) async {
    final user = currentUser;
    if (!isFirebaseInitialized || user == null) return;
    try {
      final firestore = FirebaseFirestore.instance;
      await firestore
          .doc(FirestorePaths.salon(salon.id))
          .set(
            FirestorePaths.toProtectedSalonDoc(salon, managerUid: user.uid),
            SetOptions(merge: true),
          );
      await firestore
          .doc(FirestorePaths.publicBranding(salon.id))
          .set(
            FirestorePaths.toPublicBrandingDoc(salon),
            SetOptions(merge: true),
          );
    } catch (e) {
      if (kDebugMode) debugPrint('[CloudSync] Push salon error: $e');
    }
  }

  /// Pushes a database snapshot when authenticated with Firebase Auth.
  Future<void> pushDatabaseSnapshot(AppDatabase db) async {
    final user = currentUser;
    if (!isFirebaseInitialized || user == null) return;
    for (final salon in db.salons) {
      await pushSalon(salon);
    }
  }
}
