import 'package:flutter_test/flutter_test.dart';
import 'package:salon_fidelite/main.dart';
import 'package:salon_fidelite/models/salon_models.dart';
import 'package:salon_fidelite/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Connexion Super Admin et Gérant fonctionnent correctement', (
    tester,
  ) async {
    final controller = AppController();
    await controller.load();

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Royal Cut Studio'), findsWidgets);
    expect(find.text('Ouvrir mon salon'), findsOneWidget);

    // Log in as Manager via controller and verify locked branding note
    expect(controller.loginAsManager('9999'), isFalse);
    expect(controller.loginAsManager('1234'), isTrue);
    await tester.pumpAndSettle();

    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('Caisse'), findsOneWidget);
    expect(find.text('Tarifs'), findsOneWidget);
    expect(find.text('Réglages'), findsOneWidget);

    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Logo, nom et couleurs : verrouillés (gérés par le Super Admin).',
      ),
      findsOneWidget,
    );
  });

  test('Super Admin Jordan / Jordan237 peut modifier marque et salons', () {
    final controller = AppController();

    expect(
      controller.loginAsSuperAdmin(username: 'Jordan', password: 'wrong'),
      isFalse,
    );
    expect(
      controller.loginAsSuperAdmin(username: 'Jordan', password: 'Jordan237'),
      isTrue,
    );

    final initialCount = controller.db.salons.length;
    controller.createSalon(
      name: 'Glow Beauty Lab',
      city: 'Yaoundé',
      sector: BusinessSector.soins,
      brandColorValue: 0xFF6E2634,
      logoKey: 'sparkle',
      managerPin: '5555',
    );

    expect(controller.db.salons.length, initialCount + 1);
    expect(controller.activeSalon.name, 'Glow Beauty Lab');
    expect(controller.activeSalon.sector, BusinessSector.soins);
  });

  test('Parrainage double, famille/enfants et état budgétaire FCFA', () {
    final controller = AppController();
    final initialParent = controller.activeSalon.clients.first; // Alain Mbarga
    final initialParentPoints = initialParent.pointsBalance;
    final refBonus = controller.activeSalon.rules.referralBonusReferrer;
    final newBonus = controller.activeSalon.rules.referralBonusNewClient;

    final friend = controller.addClient(
      name: 'Kevin T.',
      phone: '699123456',
      referredByClientId: initialParent.id,
    );

    final updatedParent = controller.activeSalon.clients.firstWhere(
      (c) => c.id == initialParent.id,
    );
    expect(updatedParent.pointsBalance, initialParentPoints + refBonus);
    expect(friend.pointsBalance, newBonus);

    final beforeRevenue = controller
        .summaryForPeriod(BudgetPeriod.today)
        .revenueFcfa;
    final service = controller.activeSalon.services.first;

    controller.recordClientVisit(
      clientId: initialParent.id,
      service: service,
      paymentMethod: PaymentMethod.mobileMoney,
      familyMemberId: initialParent.familyMembers.first.id,
    );

    final afterSummary = controller.summaryForPeriod(BudgetPeriod.today);
    expect(afterSummary.revenueFcfa, beforeRevenue + service.priceFcfa);
    expect(
      afterSummary.netProfitFcfa,
      afterSummary.revenueFcfa - afterSummary.expensesFcfa,
    );
  });
}
