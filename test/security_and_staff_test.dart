import 'package:flutter_test/flutter_test.dart';
import 'package:salon_fidelite/models/salon_models.dart';
import 'package:salon_fidelite/state/app_controller.dart';

void main() {
  AppController createControllerWithSalon() {
    final db = AppDatabase(
      superAdminUsername: 'admin_test',
      superAdminPasswordHash: localHash('AdminPassword123!'),
      supportWhatsApp: '+237 677 22 58 89',
      banners: const [],
      activeSalonId: '',
      salons: const [],
    );
    final controller = AppController();
    controller.loadDatabaseForTest(db);
    controller.registerSalonSelfService(
      name: 'Salon Sécurité Test',
      city: 'Douala, Akwa',
      sector: BusinessSector.coiffure,
      brandColorValue: 0xFF2B211B,
      logoKey: 'scissors',
      managerPin: 'ManagerPass123!',
      managerPhone: '+237677000111',
    );
    return controller;
  }

  test('Mode employé bloque toutes les modifications sensibles', () {
    final controller = createControllerWithSalon();
    controller.updateStaffMembers(['Marcel', 'Aline']);
    controller.updateDailyRevenueGoal(50000);
    final initialServiceCount = controller.activeSalon.services.length;
    final initialGoal = controller.activeSalon.dailyRevenueGoalFcfa;

    // Switch to restricted staff mode
    controller.setStaffMode(true);
    expect(controller.isStaffMode, isTrue);

    // Every sensitive mutation must be rejected while in staff mode
    controller.updateDailyRevenueGoal(999999);
    expect(controller.activeSalon.dailyRevenueGoalFcfa, equals(initialGoal));

    controller.updateStaffMembers(['Intrus']);
    expect(controller.activeSalon.staffMembers, equals(['Marcel', 'Aline']));

    controller.upsertService(
      name: 'Prix piraté',
      priceFcfa: 100,
      durationMinutes: 10,
    );
    expect(controller.activeSalon.services.length, equals(initialServiceCount));

    controller.updateLoyaltyRules(
      const LoyaltyRules(pointsPerVisit: 9999),
    );
    expect(controller.activeSalon.rules.pointsPerVisit, isNot(9999));

    expect(controller.updateManagerQuickPin('1234'), isFalse);

    final backup = controller.exportActiveSalonBackupJson();
    expect(controller.importActiveSalonBackupJson(backup), isFalse);

    // Activity log must record the staff mode activation
    expect(
      controller.activeSalon.activityLogs
          .any((e) => e.action.contains('mode employé')),
      isTrue,
    );
  });

  test('Code PIN rapide (4 chiffres) valide et déverrouille le mode gérant', () {
    final controller = createControllerWithSalon();

    // Rejects invalid lengths / non-digits
    expect(controller.updateManagerQuickPin('12'), isFalse);
    expect(controller.updateManagerQuickPin('abcd'), isFalse);
    expect(controller.updateManagerQuickPin('12345'), isFalse);

    // Accepts valid 4-digit PIN
    expect(controller.updateManagerQuickPin('4321'), isTrue);
    controller.setStaffMode(true);

    expect(controller.verifyManagerUnlock('0000'), isFalse);
    expect(controller.verifyManagerUnlock('4321'), isTrue);
    expect(controller.verifyManagerUnlock('ManagerPass123!'), isTrue);

    controller.setStaffMode(false);
    expect(controller.isStaffMode, isFalse);
  });

  test('Corbeille Super Admin & suppression définitive protégée par code admin', () {
    final controller = createControllerWithSalon();
    final salonId = controller.activeSalon.id;

    // Must be Super Admin
    expect(
      controller.loginAsSuperAdmin(
        username: 'admin_test',
        password: 'AdminPassword123!',
      ),
      isTrue,
    );

    // Soft delete (move to trash)
    controller.moveSalonToTrash(salonId);
    final trashed = controller.db.salons.firstWhere((s) => s.id == salonId);
    expect(trashed.isDeleted, isTrue);
    expect(trashed.isActive, isFalse);
    expect(trashed.deletedAt, isNotNull);

    // Restore from trash
    controller.restoreSalonFromTrash(salonId);
    final restored = controller.db.salons.firstWhere((s) => s.id == salonId);
    expect(restored.isDeleted, isFalse);
    expect(restored.isActive, isTrue);
    expect(restored.deletedAt, isNull);

    // Move to trash again then attempt permanent delete with WRONG code
    controller.moveSalonToTrash(salonId);
    expect(
      controller.deleteSalonPermanently(
        salonId,
        adminPassword: 'WrongPassword!',
      ),
      isFalse,
    );
    expect(controller.db.salons.any((s) => s.id == salonId), isTrue);

    // Permanent delete with CORRECT admin code succeeds
    expect(
      controller.deleteSalonPermanently(
        salonId,
        adminPassword: 'AdminPassword123!',
      ),
      isTrue,
    );
    expect(controller.db.salons.any((s) => s.id == salonId), isFalse);
  });

  test('Agenda RDV et attribution coiffeur fonctionnent', () {
    final controller = createControllerWithSalon();
    controller.addAppointment(
      clientName: 'Aline',
      phone: '+237690000111',
      serviceName: 'Tresses',
      timeLabel: '15:30',
    );
    expect(controller.activeSalon.appointments.length, equals(1));
    final rdvId = controller.activeSalon.appointments.first.id;
    expect(controller.activeSalon.appointments.first.isDone, isFalse);

    controller.toggleAppointmentDone(rdvId);
    expect(controller.activeSalon.appointments.first.isDone, isTrue);

    controller.deleteAppointment(rdvId);
    expect(controller.activeSalon.appointments, isEmpty);

    // Quick walk-in sale tracks staff member
    final service = controller.activeSalon.services.first;
    controller.recordQuickWalkInSale(
      service: service,
      paymentMethod: PaymentMethod.especes,
      staffName: 'Marcel',
    );
    expect(controller.activeSalon.sales.first.staffName, equals('Marcel'));
  });
}
