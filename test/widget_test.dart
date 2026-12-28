import 'package:flutter_test/flutter_test.dart';
import 'package:salon_fidelite/main.dart';
import 'package:salon_fidelite/models/salon_models.dart';
import 'package:salon_fidelite/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Espace Gérant affiche Clients, Caisse, Stock, Réglages et pub', (
    tester,
  ) async {
    final controller = AppController();
    await controller.load();

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(find.text('Super Admin'), findsNothing);
    expect(find.text('Créer un compte (1 mois gratuit)'), findsOneWidget);

    expect(
      controller.loginUnified(identifier: '690001122', password: '1234'),
      UserRole.salonManager,
    );
    await tester.pumpAndSettle();

    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('Caisse'), findsOneWidget);
    expect(find.text('Stock'), findsOneWidget);
    expect(find.text('Réglages'), findsOneWidget);
    expect(find.text('Offre Spéciale Fidélité'), findsOneWidget);
  });

  testWidgets('Abonnement expiré verrouille automatiquement le salon', (
    tester,
  ) async {
    final controller = AppController();
    await controller.load();

    final salonId = controller.activeSalon.id;
    controller.expireSalonNow(salonId);
    controller.loginAsManager('1234');

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Abonnement expiré'), findsOneWidget);
    expect(find.text('Renouveler via WhatsApp'), findsOneWidget);

    // Super Admin renews subscription -> app unlocks automatically
    controller.extendSalonSubscription(salonId, 30);
    await tester.pumpAndSettle();
    expect(find.text('Abonnement expiré'), findsNothing);
    expect(find.text('Clients'), findsOneWidget);
  });

  test('Inscription libre, personnalisation gérant et stock lié à la caisse', () {
    final controller = AppController();

    final salon = controller.registerSalonSelfService(
      name: 'Glow Studio',
      city: 'Douala',
      sector: BusinessSector.beaute,
      brandColorValue: 0xFF6E2634,
      logoKey: 'sparkle',
      managerPin: '7777',
      managerPhone: '699112233',
    );
    expect(salon, isNotNull);
    expect(salon!.plan, SubscriptionPlan.trial);
    expect(salon.daysUntilExpiry, inInclusiveRange(29, 30));
    expect(controller.activeSalon.name, 'Glow Studio');

    // Duplicate phone number cannot claim a second free month
    final duplicateTrial = controller.registerSalonSelfService(
      name: 'Glow Studio 2',
      city: 'Douala',
      sector: BusinessSector.beaute,
      brandColorValue: 0xFF6E2634,
      logoKey: 'sparkle',
      managerPin: '1111',
      managerPhone: '+237 699112233'.replaceFirst('+237 ', ''),
    );
    expect(duplicateTrial, isNull);
    expect(controller.hasPhoneUsedTrial('699 11 22 33'), isTrue);

    controller.updateActiveSalonBranding(
      name: 'Glow Beauty Pro',
      city: 'Yaoundé',
      sector: BusinessSector.soins,
      brandColorValue: 0xFF1E5F4E,
      logoKey: 'spa',
      managerPin: '8888',
    );
    expect(controller.activeSalon.name, 'Glow Beauty Pro');

    controller.upsertStockItem(
      name: 'Sérum Éclat',
      category: 'Revente',
      quantity: 3,
      minAlertQty: 2,
      buyPriceFcfa: 2000,
      sellPriceFcfa: 5000,
    );
    final item = controller.activeSalon.stock.first;
    controller.adjustStock(
      itemId: item.id,
      delta: -1,
      recordInCashbox: true,
      paymentMethod: PaymentMethod.mobileMoney,
    );

    expect(controller.activeSalon.stock.first.quantity, 2);
    expect(
      controller.summaryForPeriod(BudgetPeriod.today).revenueFcfa,
      5000,
    );
  });

  testWidgets('Reculer l’horloge du téléphone verrouille automatiquement l’app', (
    tester,
  ) async {
    final controller = AppController();
    await controller.load();

    controller.setLastSeenAtForTest(
      DateTime.now().add(const Duration(days: 2)),
    );
    controller.loginAsManager('1234');

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Heure du téléphone invalide'), findsOneWidget);

    controller.resetClockCheck();
    await tester.pumpAndSettle();
    expect(find.text('Heure du téléphone invalide'), findsNothing);
    expect(find.text('Clients'), findsOneWidget);
  });

  testWidgets('Inscription affiche le guide de bienvenue personnalisé', (
    tester,
  ) async {
    final controller = AppController();
    await controller.load();

    controller.registerSalonSelfService(
      name: 'Atelier Chic',
      city: 'Douala',
      sector: BusinessSector.coiffure,
      brandColorValue: 0xFF2B211B,
      logoKey: 'scissors',
      managerPin: '1234',
      managerPhone: '677001122',
    );

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(
      find.text('Bienvenue dans votre nouveau salon « Atelier Chic » !'),
      findsOneWidget,
    );
    expect(find.text('1. Fidélisez vos clients'), findsOneWidget);

    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('2. Caisse & Stock en FCFA'), findsOneWidget);

    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Commencer maintenant'), findsOneWidget);

    await tester.tap(find.text('Commencer maintenant'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bienvenue dans votre nouveau salon « Atelier Chic » !'),
      findsNothing,
    );
  });

  test('Super Admin Jordan / Jordan237 pilote pubs et abonnements', () {
    final controller = AppController();
    expect(
      controller.loginAsSuperAdmin(username: 'Jordan', password: 'Jordan237'),
      isTrue,
    );

    controller.upsertPromoBanner(
      title: 'Promo Coiffure',
      message: '-20% ce mois',
      ctaLabel: 'Voir',
      targetSector: BusinessSector.coiffure,
      accentColorValue: 0xFF9C4A2F,
    );

    final matching = controller.activeBannersForCurrentSalon;
    expect(matching.any((b) => b.title == 'Promo Coiffure'), isTrue);

    controller.updateSubscriptionPricing(
      standardMonthlyPriceFcfa: 7500,
      proMonthlyPriceFcfa: 15000,
      trialDurationDays: 21,
    );
    expect(controller.db.standardMonthlyPriceFcfa, 7500);
    expect(controller.db.proMonthlyPriceFcfa, 15000);
    expect(controller.db.trialDurationDays, 21);
    expect(controller.db.priceForPlan(SubscriptionPlan.pro), 15000);

    // Super Admin can reset a forgotten manager password
    final salon = controller.activeSalon;
    expect(
      controller.resetManagerPassword(salonId: salon.id, newPassword: '9876'),
      isTrue,
    );
    expect(
      controller.loginUnified(identifier: salon.managerPhone, password: '9876'),
      UserRole.salonManager,
    );
  });

  test('QR salon, montant habituel et remise -25%/-50% fonctionnent', () {
    final controller = AppController();
    final qrUrl = controller.buildActiveSalonQrUrl();
    expect(qrUrl, contains('salon-a1ff9.web.app'));
    expect(qrUrl, contains('Royal+Cut+Studio'));

    final client = controller.addClient(name: 'Jean');
    expect(client.phoneLast4, isEmpty);

    final service = controller.activeSalon.services.first;
    controller.recordClientVisit(
      clientId: client.id,
      service: service,
      paymentMethod: PaymentMethod.especes,
      customAmountFcfa: 4000,
    );
    expect(controller.usualAmountForClient(client.id), 4000);

    final updated = controller.activeSalon.clients.firstWhere(
      (c) => c.id == client.id,
    );
    expect(controller.loyaltyStatusLabel(updated), contains('coupes'));

    // Apply -50% discount on 4000 FCFA -> 2000 FCFA charged
    final beforeRev = controller
        .summaryForPeriod(BudgetPeriod.today)
        .revenueFcfa;
    controller.recordClientVisit(
      clientId: client.id,
      service: service,
      paymentMethod: PaymentMethod.mobileMoney,
      customAmountFcfa: 4000,
      discountPercent: 50,
    );
    expect(
      controller.summaryForPeriod(BudgetPeriod.today).revenueFcfa,
      beforeRev + 2000,
    );
  });

  test('Protection anti-bruteforce bloque après 5 échecs de connexion', () {
    final controller = AppController();
    for (var i = 0; i < 5; i++) {
      expect(
        controller.loginUnified(identifier: 'Jordan', password: 'wrong'),
        UserRole.none,
      );
    }
    expect(controller.isLoginRateLimited, isTrue);
    expect(controller.loginLockRemainingSeconds, greaterThan(0));
    // Even with the right password, access stays blocked during lockout
    expect(
      controller.loginUnified(identifier: 'Jordan', password: 'Jordan237'),
      UserRole.none,
    );
  });
}
