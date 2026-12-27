import '../models/loyalty_models.dart';

class MockCatalog {
  MockCatalog._();

  static const String salonName = "L'Atelier Coiffure";
  static const String salonAddress = '24 Rue des Lilas, 75011 Paris';
  static const String salonPin = '1234';

  static const List<HairService> services = [
    HairService(
      id: 'coupe-femme',
      name: 'Shampoing, Coupe & Brushing',
      durationMinutes: 60,
      priceEur: 55,
      pointsEarned: 55,
    ),
    HairService(
      id: 'coupe-homme',
      name: 'Coupe Homme & Finitions',
      durationMinutes: 30,
      priceEur: 32,
      pointsEarned: 35,
    ),
    HairService(
      id: 'balayage',
      name: 'Balayage Signature & Patine',
      durationMinutes: 150,
      priceEur: 135,
      pointsEarned: 140,
    ),
    HairService(
      id: 'soin-keratine',
      name: 'Soin Profond Kératine',
      durationMinutes: 45,
      priceEur: 48,
      pointsEarned: 50,
    ),
    HairService(
      id: 'brushing',
      name: 'Brushing Gloss',
      durationMinutes: 35,
      priceEur: 30,
      pointsEarned: 30,
    ),
  ];

  static const List<Stylist> stylists = [
    Stylist(
      id: 'camille',
      name: 'Camille Laurent',
      specialty: 'Coloriste & Balayage',
      initials: 'CL',
    ),
    Stylist(
      id: 'mehdi',
      name: 'Mehdi Benali',
      specialty: 'Coupes structurées',
      initials: 'MB',
    ),
    Stylist(
      id: 'ines',
      name: 'Inès Moreau',
      specialty: 'Soins & Brushing',
      initials: 'IM',
    ),
  ];

  static const List<RewardItem> rewards = [
    RewardItem(
      id: 'brushing-offert',
      title: 'Brushing Gloss offert',
      subtitle: 'Valable du mardi au jeudi sur présentation du code.',
      pointsCost: 120,
      category: 'Mise en forme',
      iconName: 'air',
    ),
    RewardItem(
      id: 'soin-masque',
      title: 'Soin masque hydratant',
      subtitle: 'Rituel nutrition intense pendant votre shampooing.',
      pointsCost: 180,
      category: 'Soin',
      iconName: 'spa',
    ),
    RewardItem(
      id: 'remise-20',
      title: '-20% sur une coloration',
      subtitle: 'Applicable sur patine, gloss ou balayage.',
      pointsCost: 250,
      category: 'Couleur',
      iconName: 'palette',
    ),
    RewardItem(
      id: 'shampoing-bio',
      title: 'Shampoing botanique 250ml',
      subtitle: 'Notre best-seller sans sulfates à emporter.',
      pointsCost: 300,
      category: 'Produit',
      iconName: 'bottle',
    ),
    RewardItem(
      id: 'coupe-offerte',
      title: 'Coupe & Brushing offert',
      subtitle: 'La récompense ultime de nos clientes fidèles.',
      pointsCost: 450,
      category: 'VIP',
      iconName: 'cut',
    ),
  ];

  static SalonState initialState() {
    final now = DateTime.now();
    return SalonState(
      clientName: 'Sofia Martin',
      clientCode: 'ATL-4829-SM',
      referralCode: 'SOFIA10',
      hairPreference: 'Balayage miel naturel, soin sans sulfates',
      birthdayMonth: 'Mars',
      stamps: 7,
      stampsGoal: 10,
      pointsBalance: 240,
      lifetimePoints: 410,
      freeRewardsReady: 0,
      vouchers: const [],
      visits: [
        VisitRecord(
          id: 'v-1',
          serviceName: 'Shampoing, Coupe & Brushing',
          stylistName: 'Camille Laurent',
          date: now.subtract(const Duration(days: 28)),
          pointsEarned: 55,
          priceEur: 55,
          note: 'Pointes rafraîchies, léger dégradé autour du visage.',
        ),
        VisitRecord(
          id: 'v-2',
          serviceName: 'Soin Profond Kératine',
          stylistName: 'Inès Moreau',
          date: now.subtract(const Duration(days: 67)),
          pointsEarned: 50,
          priceEur: 48,
          note: 'Excellente brillance, recommander huile légère.',
        ),
        VisitRecord(
          id: 'v-3',
          serviceName: 'Balayage Signature & Patine',
          stylistName: 'Camille Laurent',
          date: now.subtract(const Duration(days: 112)),
          pointsEarned: 140,
          priceEur: 135,
          note: 'Patine dorée très douce, temps de pause 12 min.',
        ),
      ],
      appointments: [
        AppointmentItem(
          id: 'a-1',
          serviceName: 'Shampoing, Coupe & Brushing',
          stylistName: 'Camille Laurent',
          dateTime: DateTime(now.year, now.month, now.day + 6, 14, 30),
          durationMinutes: 60,
          priceEur: 55,
          pointsToEarn: 55,
        ),
      ],
    );
  }
}
