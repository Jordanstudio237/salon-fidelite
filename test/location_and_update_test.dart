import 'package:flutter_test/flutter_test.dart';
import 'package:salon_fidelite/models/salon_models.dart';
import 'package:salon_fidelite/services/app_update_service.dart';
import 'package:salon_fidelite/services/cloud_sync_service.dart';

void main() {
  test('SalonTenant sérialise et efface correctement les coordonnées GPS', () {
    final salon = SalonTenant(
      id: 'salon-geo-1',
      name: 'Atelier Test',
      city: 'Douala, Bonapriso',
      latitude: 4.0383,
      longitude: 9.7014,
      sector: BusinessSector.coiffure,
      brandColorValue: 0xFF2B211B,
      logoKey: 'scissors',
      managerPin: 'Secret123!',
      isActive: true,
      plan: SubscriptionPlan.trial,
      subscriptionExpiresAt: DateTime(2027, 1, 30),
      rules: const LoyaltyRules(),
      services: const [],
      clients: const [],
      sales: const [],
      expenses: const [],
      nextMemberNumber: 101,
    );

    expect(salon.hasCoordinates, isTrue);

    final roundtrip = SalonTenant.fromJson(salon.toJson());
    expect(roundtrip.latitude, closeTo(4.0383, 0.0001));
    expect(roundtrip.longitude, closeTo(9.7014, 0.0001));
    expect(roundtrip.hasCoordinates, isTrue);

    final brandingDoc = FirestorePaths.toPublicBrandingDoc(salon);
    expect(brandingDoc['latitude'], closeTo(4.0383, 0.0001));
    expect(brandingDoc['longitude'], closeTo(9.7014, 0.0001));

    final protectedDoc = FirestorePaths.toProtectedSalonDoc(
      salon,
      managerUid: 'uid-123',
    );
    expect(protectedDoc['latitude'], closeTo(4.0383, 0.0001));
    expect(protectedDoc['longitude'], closeTo(9.7014, 0.0001));
    expect(protectedDoc.containsKey('managerPin'), isFalse);

    final qrUrl = const FirebaseCloudConfig().buildClientQrUrl(salon);
    expect(qrUrl, contains('geo=4.038300%2C9.701400'));

    final cleared = salon.copyWith(clearCoordinates: true);
    expect(cleared.hasCoordinates, isFalse);
    expect(cleared.toJson().containsKey('latitude'), isFalse);
    expect(cleared.toJson().containsKey('longitude'), isFalse);
  });

  test('AppReleaseInfo valide les versions et les liens HTTPS', () {
    final newer = AppReleaseInfo.fromJson({
      'latestVersionName': '1.0.1',
      'latestVersionCode': AppReleaseInfo.currentVersionCode + 1,
      'downloadUrl':
          'https://github.com/example/salon_fidele/releases/download/v1.0.1+2/app.apk',
      'notes': 'Carte GPS intégrée',
      'isMandatory': false,
    });
    expect(newer.hasUpdate, isTrue);
    expect(newer.hasSafeDownloadUrl, isTrue);

    const insecure = AppReleaseInfo(
      latestVersionName: '2.0.0',
      latestVersionCode: 99,
      downloadUrl: 'http://example.com/app.apk',
    );
    expect(insecure.hasUpdate, isTrue);
    expect(insecure.hasSafeDownloadUrl, isFalse);

    const sameVersion = AppReleaseInfo(
      latestVersionName: AppReleaseInfo.currentVersionName,
      latestVersionCode: AppReleaseInfo.currentVersionCode,
      downloadUrl: 'https://example.com/app.apk',
    );
    expect(sameVersion.hasUpdate, isFalse);
  });
}
