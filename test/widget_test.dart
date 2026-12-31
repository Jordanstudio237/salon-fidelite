import 'package:flutter_test/flutter_test.dart';
import 'package:salon_fidelite/main.dart';
import 'package:salon_fidelite/models/salon_models.dart';
import 'package:salon_fidelite/models/subscription_lease.dart';
import 'package:salon_fidelite/services/sync_queue_service.dart';
import 'package:salon_fidelite/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Test-only fixture database (never bundled inside `lib/` or release APKs).
AppDatabase _createTestDb() {
  final now = DateTime.now();
  return AppDatabase(
    activeSalonId: 'test-salon-1',
    superAdminUsername: 'admin_test',
    superAdminPasswordHash: localHash('test_secret_99'),
    supportWhatsApp: '+237 677 22 58 89',
    banners: const [
      PromoBanner(
        id: 'pub-test',
        title: 'Annonce test',
        message: 'Message complet de test.',
        ctaLabel: 'Voir',
        targetSector: null,
        isActive: true,
        accentColorValue: 0xFF145A4A,
      ),
    ],
    salons: [
      SalonTenant(
        id: 'test-salon-1',
        name: 'Salon Test Alpha',
        city: 'Douala',
        sector: BusinessSector.coiffure,
        brandColorValue: 0xFF2B211B,
        logoKey: 'scissors',
        managerPin: 'pass1234',
        managerPhone: '600000001',
        isActive: true,
        isDemoData: false,
        plan: SubscriptionPlan.pro,
        subscriptionExpiresAt: now.add(const Duration(days: 20)),
        nextMemberNumber: 102,
        rules: const LoyaltyRules(
          mode: LoyaltyMode.both,
          pointsPerVisit: 10,
          pointsRewardThreshold: 50,
          visitsForFreeService: 3,
          referralBonusReferrer: 10,
          referralBonusNewClient: 10,
          familySharedPoints: true,
        ),
        services: const [
          ServiceItem(
            id: 'srv-1',
            name: 'Coupe Standard',
            priceFcfa: 2000,
            durationMinutes: 30,
            pointsOverride: 10,
          ),
        ],
        clients: [
          ClientProfile(
            id: 'cl-1',
            memberCode: 'SL-101',
            name: 'Client Un',
            phoneLast4: '0001',
            totalVisits: 1,
            cycleVisits: 1,
            pointsBalance: 10,
            lifetimePoints: 10,
            createdAt: now,
            lastVisitAt: now,
          ),
        ],
        sales: const [],
        expenses: const [],
        stock: const [],
      ),
    ],
  );
}

AppController _buildTestController() {
  final controller = AppController();
  controller.loadDatabaseForTest(_createTestDb());
  return controller;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Base de production livrée sans aucune donnée test ni mot de passe', () {
    final prodController = AppController();
    expect(prodController.db.salons, isEmpty);
    expect(prodController.db.banners, isEmpty);
    expect(prodController.db.superAdminUsername, isEmpty);
    expect(prodController.db.superAdminPasswordHash, isEmpty);
    expect(
      prodController.loginUnified(identifier: 'Jordan', password: 'Jordan237'),
      UserRole.none,
    );
  });

  testWidgets('Espace Gérant affiche Clients, Caisse, Stock, Réglages et pub', (
    tester,
  ) async {
    final controller = _buildTestController();

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Mot de passe oublié ?'), findsOneWidget);
    expect(find.text('Super Admin'), findsNothing);
    expect(find.text('Créer un compte (1 mois gratuit)'), findsOneWidget);

    expect(
      controller.loginUnified(identifier: '600000001', password: 'pass1234'),
      UserRole.salonManager,
    );
    await tester.pumpAndSettle();

    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('Caisse'), findsOneWidget);
    expect(find.text('Stock'), findsOneWidget);
    expect(find.text('Réglages'), findsOneWidget);
    expect(find.text('Annonce test'), findsOneWidget);
  });

  testWidgets('Abonnement expiré verrouille automatiquement le salon', (
    tester,
  ) async {
    final controller = _buildTestController();
    final salonId = controller.activeSalon.id;
    controller.expireSalonNow(salonId);
    controller.loginAsManager('pass1234');

    await tester.pumpWidget(SalonFideliteApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Abonnement expiré'), findsOneWidget);
    expect(find.text('Renouveler via WhatsApp'), findsOneWidget);

    controller.extendSalonSubscription(salonId, 30);
    await tester.pumpAndSettle();
    expect(find.text('Abonnement expiré'), findsNothing);
    expect(find.text('Clients'), findsOneWidget);
  });

  test('Inscription libre, personnalisation gérant et stock lié à la caisse', () {
    final controller = _buildTestController();

    final salon = controller.registerSalonSelfService(
      name: 'Glow Studio',
      city: 'Douala',
      sector: BusinessSector.beaute,
      brandColorValue: 0xFF6E2634,
      logoKey: 'sparkle',
      managerPin: 'secret77',
      managerPhone: '699112233',
    );
    expect(salon, isNotNull);
    expect(salon!.plan, SubscriptionPlan.trial);
    expect(salon.daysUntilExpiry, inInclusiveRange(29, 30));
    expect(controller.activeSalon.name, 'Glow Studio');

    final duplicateTrial = controller.registerSalonSelfService(
      name: 'Glow Studio 2',
      city: 'Douala',
      sector: BusinessSector.beaute,
      brandColorValue: 0xFF6E2634,
      logoKey: 'sparkle',
      managerPin: 'secret88',
      managerPhone: '699112233',
    );
    expect(duplicateTrial, isNull);
    expect(controller.hasPhoneUsedTrial('699 11 22 33'), isTrue);

    controller.updateActiveSalonBranding(
      name: 'Glow Beauty Pro',
      city: 'Yaoundé',
      sector: BusinessSector.soins,
      brandColorValue: 0xFF1E5F4E,
      logoKey: 'spa',
      managerPin: 'secret99',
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
    final controller = _buildTestController();
    controller.setLastSeenAtForTest(
      DateTime.now().add(const Duration(days: 2)),
    );
    controller.loginAsManager('pass1234');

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
    final controller = _buildTestController();
    controller.registerSalonSelfService(
      name: 'Atelier Chic',
      city: 'Douala',
      sector: BusinessSector.coiffure,
      brandColorValue: 0xFF2B211B,
      logoKey: 'scissors',
      managerPin: 'secret12',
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

  test('Super Admin pilote pubs, tarifs et reset MDP gérant', () {
    final controller = _buildTestController();
    expect(
      controller.loginAsSuperAdmin(
        username: 'admin_test',
        password: 'test_secret_99',
      ),
      isTrue,
    );

    controller.upsertPromoBanner(
      title: 'Promo Coiffure',
      message: '-20% ce mois',
      ctaLabel: 'Voir',
      targetSector: BusinessSector.coiffure,
      accentColorValue: 0xFF9C4A2F,
    );
    expect(
      controller.activeBannersForCurrentSalon.any(
        (b) => b.title == 'Promo Coiffure',
      ),
      isTrue,
    );

    controller.updateSubscriptionPricing(
      standardMonthlyPriceFcfa: 7500,
      proMonthlyPriceFcfa: 15000,
      trialDurationDays: 21,
    );
    expect(controller.db.standardMonthlyPriceFcfa, 7500);
    expect(controller.db.proMonthlyPriceFcfa, 15000);
    expect(controller.db.trialDurationDays, 21);

    final salon = controller.activeSalon;
    expect(
      controller.resetManagerPassword(
        salonId: salon.id,
        newPassword: 'new_password_99',
      ),
      isTrue,
    );
    expect(
      controller.loginUnified(
        identifier: salon.managerPhone,
        password: 'new_password_99',
      ),
      UserRole.salonManager,
    );
  });

  test('QR salon, montant habituel et remise -25%/-50% fonctionnent', () {
    final controller = _buildTestController();
    final qrUrl = controller.buildActiveSalonQrUrl();
    expect(qrUrl, contains('salon-a1ff9.web.app'));
    expect(qrUrl, contains('Salon+Test+Alpha'));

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
    final controller = _buildTestController();
    for (var i = 0; i < 5; i++) {
      expect(
        controller.loginUnified(identifier: 'admin_test', password: 'wrong'),
        UserRole.none,
      );
    }
    expect(controller.isLoginRateLimited, isTrue);
    expect(controller.loginLockRemainingSeconds, greaterThan(0));
    expect(
      controller.loginUnified(
        identifier: 'admin_test',
        password: 'test_secret_99',
      ),
      UserRole.none,
    );
  });

  test('File de synchro offline (UUID, déduplication, flush)', () async {
    final queue = SyncQueueService();
    await queue.load();

    await queue.enqueue(
      salonId: 's1',
      entityType: SyncEntityType.client,
      entityId: 'c1',
      operation: 'upsert',
      payload: {'name': 'V1'},
    );
    await queue.enqueue(
      salonId: 's1',
      entityType: SyncEntityType.client,
      entityId: 'c1',
      operation: 'upsert',
      payload: {'name': 'V2'},
    );

    expect(queue.pendingCount, 1);
    expect(queue.overallStatus, SyncStatus.pending);
    expect(queue.items.first.payload['name'], 'V2');

    await queue.flush((item) async {});
    expect(queue.pendingCount, 0);
    expect(queue.overallStatus, SyncStatus.synced);
  });

  test('Bail d’abonnement hors-ligne (grâce, expiration, intégrité)', () {
    final now = DateTime.now();
    final activeLease = SubscriptionLease.issueLocal(
      salonId: 's1',
      plan: SubscriptionPlan.pro,
      expiresAt: now.add(const Duration(days: 10)),
      isActive: true,
      graceDays: 3,
      issuedAt: now,
    );
    expect(activeLease.isValidSignature, isTrue);
    expect(activeLease.isBlocked(now), isFalse);
    expect(
      activeLease.isInGracePeriodAt(now.add(const Duration(days: 11))),
      isTrue,
    );
    expect(activeLease.isBlocked(now.add(const Duration(days: 15))), isTrue);

    final tampered = SubscriptionLease(
      salonId: activeLease.salonId,
      plan: activeLease.plan,
      status: activeLease.status,
      issuedAt: activeLease.issuedAt,
      expiresAt: now.add(const Duration(days: 999)),
      graceDays: activeLease.graceDays,
      signature: activeLease.signature,
    );
    expect(tampered.isValidSignature, isFalse);
    expect(tampered.isBlocked(now), isTrue);
  });

  test('Paramètres de paiement optionnels (Espèces / Mobile Money / Carte)', () {
    final controller = _buildTestController();
    controller.updatePaymentSettings(
      const PaymentSettings(
        enableCash: true,
        enableMobileMoney: false,
        enableCard: false,
      ),
    );
    final settings = controller.activeSalon.paymentSettings;
    expect(settings.isEnabled(PaymentMethod.especes), isTrue);
    expect(settings.isEnabled(PaymentMethod.mobileMoney), isFalse);
    expect(settings.isEnabled(PaymentMethod.carte), isFalse);
    expect(settings.activeMethods, [PaymentMethod.especes]);
  });
}
