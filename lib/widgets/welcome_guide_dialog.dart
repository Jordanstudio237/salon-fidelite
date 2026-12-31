import 'package:material_ui/material_ui.dart';

import '../widgets/salon_logo_badge.dart';
import '../widgets/typewriter_text.dart';

Future<void> showSalonWelcomeGuide(
  BuildContext context, {
  required String salonName,
  required String logoKey,
  String? logoBase64,
  required Color brandColor,
}) async {
  var step = 0;

  final steps = <_GuideStep>[
    const _GuideStep(
      icon: Icons.people_alt_rounded,
      title: '1. Fidélisez vos clients',
      description:
          'Ajoutez un client en 2 secondes (même sans numéro), rattachez ses enfants/famille et validez chaque visite avec « +1 ». Le parrainage crédite automatiquement les deux clients.',
    ),
    const _GuideStep(
      icon: Icons.account_balance_wallet_rounded,
      title: '2. Caisse & Stock en FCFA',
      description:
          'Suivez vos recettes (Espèces, Mobile Money, Carte), vos dépenses et votre bénéfice net. Gérez aussi vos produits avec alertes automatiques de stock bas.',
    ),
    const _GuideStep(
      icon: Icons.tune_rounded,
      title: '3. Personnalisez à votre façon',
      description:
          'Dans Réglages, fixez vos prix en FCFA, choisissez vos règles (ex. 3 coupes = 1 offerte ou 50 pts), et modifiez votre logo et votre couleur à tout moment.',
    ),
  ];

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          final current = steps[step];
          final isLast = step == steps.length - 1;

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SalonLogoBadge(
                  logoKey: logoKey,
                  logoBase64: logoBase64,
                  color: brandColor,
                  size: 62,
                  borderRadius: 18,
                ),
                const SizedBox(height: 14),
                TypewriterText(
                  'Bienvenue dans votre nouveau salon « $salonName » !',
                  textAlign: TextAlign.center,
                  msPerWord: 230,
                  initialDelayMs: 280,
                  cursorColor: brandColor,
                  style: const TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Votre mois d’essai gratuit est activé.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D7A53),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: brandColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(current.icon, size: 34, color: brandColor),
                      const SizedBox(height: 10),
                      Text(
                        current.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        current.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: Color(0xFF4F463F),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(steps.length, (i) {
                    final active = i == step;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active ? brandColor : const Color(0xFFD8D0C5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
              ],
            ),
            actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            actions: [
              if (step > 0)
                TextButton(
                  onPressed: () => setDialogState(() => step -= 1),
                  child: const Text('Précédent'),
                )
              else
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Passer'),
                ),
              ElevatedButton(
                onPressed: () {
                  if (isLast) {
                    Navigator.of(context).pop();
                  } else {
                    setDialogState(() => step += 1);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: brandColor),
                child: Text(isLast ? 'Commencer maintenant' : 'Suivant'),
              ),
            ],
          );
        },
      );
    },
  );
}

class _GuideStep {
  const _GuideStep({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}
