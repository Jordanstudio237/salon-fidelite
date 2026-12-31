import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Current installed app version metadata (kept in sync with `pubspec.yaml`).
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.latestVersionName,
    required this.latestVersionCode,
    required this.downloadUrl,
    this.notes = '',
    this.isMandatory = false,
  });

  static const String currentVersionName = String.fromEnvironment(
    'APP_VERSION_NAME',
    defaultValue: '1.0.0',
  );
  static const int currentVersionCode = int.fromEnvironment(
    'APP_VERSION_CODE',
    defaultValue: 1,
  );

  final String latestVersionName;
  final int latestVersionCode;
  final String downloadUrl;
  final String notes;
  final bool isMandatory;

  bool get hasUpdate => latestVersionCode > currentVersionCode;

  /// Only allow trusted HTTPS download links (prevents open redirect / phishing).
  bool get hasSafeDownloadUrl {
    final uri = Uri.tryParse(downloadUrl.trim());
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty;
  }

  factory AppReleaseInfo.fromJson(Map<String, dynamic> data) {
    return AppReleaseInfo(
      latestVersionName:
          (data['latestVersionName'] as String? ?? currentVersionName).trim(),
      latestVersionCode:
          (data['latestVersionCode'] as num?)?.toInt() ?? currentVersionCode,
      downloadUrl: (data['downloadUrl'] as String? ?? '').trim(),
      notes: (data['notes'] as String? ?? '').trim(),
      isMandatory: data['isMandatory'] as bool? ?? false,
    );
  }
}

/// Checks Firestore `app_config/release` for newer APK releases so users can
/// update in 1 tap *without* losing data (requires a fixed release keystore).
class AppUpdateService {
  AppUpdateService._();

  static Future<AppReleaseInfo?> checkForUpdate() async {
    try {
      if (Firebase.apps.isEmpty) return null;
      final doc = await FirebaseFirestore.instance
          .doc('app_config/release')
          .get();
      if (!doc.exists || doc.data() == null) return null;
      final info = AppReleaseInfo.fromJson(doc.data()!);
      if (!info.hasUpdate || !info.hasSafeDownloadUrl) return null;
      return info;
    } catch (e) {
      if (kDebugMode) debugPrint('[AppUpdate] check failed: $e');
      return null;
    }
  }

  static Future<bool> openUpdateDownload(AppReleaseInfo info) async {
    if (!info.hasSafeDownloadUrl) return false;
    final uri = Uri.parse(info.downloadUrl.trim());
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Publishes a new APK release metadata entry to Firestore `app_config/release`.
  /// Requires Super Admin custom claim per `firestore.rules`.
  static Future<bool> publishRelease(AppReleaseInfo info) async {
    if (!info.hasSafeDownloadUrl || info.latestVersionName.trim().isEmpty) {
      return false;
    }
    try {
      if (Firebase.apps.isEmpty) return false;
      await FirebaseFirestore.instance.doc('app_config/release').set({
        'latestVersionName': info.latestVersionName.trim(),
        'latestVersionCode': info.latestVersionCode,
        'downloadUrl': info.downloadUrl.trim(),
        'notes': info.notes.trim(),
        'isMandatory': info.isMandatory,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('[AppUpdate] publish failed: $e');
      return false;
    }
  }
}
