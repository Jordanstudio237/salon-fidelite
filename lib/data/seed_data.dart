import '../models/salon_models.dart';

/// Clean production database bootstrap.
///
/// Contains ZERO test data and ZERO hardcoded passwords or PINs.
/// All real accounts (Super Admin and salon managers) are authenticated
/// securely via Firebase Authentication (`salon-a1ff9`).
class SeedData {
  SeedData._();

  static const String supportWhatsApp = '+237 677 22 58 89';

  static AppDatabase initialDatabase() {
    return const AppDatabase(
      activeSalonId: '',
      salons: [],
      banners: [],
      superAdminUsername: '',
      superAdminPasswordHash: '',
      supportWhatsApp: supportWhatsApp,
    );
  }
}
