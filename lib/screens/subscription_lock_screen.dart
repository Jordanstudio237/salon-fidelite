import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/brand_helpers.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/salon_logo_badge.dart';

class SubscriptionLockScreen extends StatelessWidget {
  const SubscriptionLockScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final salon = controller.activeSalon;
    final isSuspended = salon.subscriptionStatus == SubscriptionStatus.suspended;
    final isClockTampered = controller.db.isClockTampered;
    final brandColor = Color(salon.brandColorValue);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SalonLogoBadge(
                        logoKey: salon.logoKey,
                        logoBase64: salon.logoBase64,
                        color: brandColor,
                        size: 56,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: AppColors.dangerSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_clock_rounded,
                          color: AppColors.danger,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isClockTampered
                            ? 'Heure du téléphone invalide'
                            : isSuspended
                            ? 'Accès temporairement suspendu'
                            : 'Abonnement expiré',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isClockTampered
                            ? 'L’heure de votre téléphone a été reculée. Remettez la date automatique (ou contactez l’administrateur) pour débloquer votre espace.'
                            : isSuspended
                            ? 'Le salon « ${salon.name} » a été suspendu par l’administrateur. Vos données clients et caisse sont conservées en toute sécurité.'
                            : 'Votre période ${salon.plan.label} s’est terminée le ${formatShortDate(salon.subscriptionExpiresAt)}. Renouvelez votre abonnement pour débloquer immédiatement toutes les fonctionnalités.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWarm,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Formules mensuelles',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Standard : ${formatFcfa(controller.db.standardMonthlyPriceFcfa)} / mois\n'
                              'Pro : ${formatFcfa(controller.db.proMonthlyPriceFcfa)} / mois',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final msg =
                                'Bonjour, je souhaite renouveler l’abonnement de mon salon "${salon.name}" (${salon.plan.label}).';
                            final opened = await openSupportWhatsApp(
                              message: msg,
                              phoneRaw: controller.db.supportWhatsApp,
                            );
                            if (context.mounted && !opened) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Message copié ! Écrivez sur WhatsApp au ${controller.db.supportWhatsApp}',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.chat_rounded),
                          label: const Text('Renouveler via WhatsApp'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: controller.logout,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Retour à la connexion'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
