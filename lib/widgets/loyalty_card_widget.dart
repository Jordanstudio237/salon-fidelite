import 'package:material_ui/material_ui.dart';

import '../models/loyalty_models.dart';
import '../theme/app_theme.dart';

class LoyaltyCardWidget extends StatelessWidget {
  const LoyaltyCardWidget({
    super.key,
    required this.state,
    required this.onShowQr,
  });

  final SalonState state;
  final VoidCallback onShowQr;

  @override
  Widget build(BuildContext context) {
    final remaining = (state.stampsGoal - state.stamps).clamp(0, state.stampsGoal);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.espresso, AppColors.espressoLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      size: 14,
                      color: AppColors.goldSoft,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Statut ${state.tier.label}',
                      style: const TextStyle(
                        color: AppColors.goldSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '${state.pointsBalance} pts',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            state.clientName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Carte fidélité • ${state.clientCode}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.stampsGoal,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final filled = index < state.stamps;
              final isFinalGift = index == state.stampsGoal - 1;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? AppColors.gold
                      : Colors.white.withValues(alpha: 0.1),
                  border: Border.all(
                    color: filled
                        ? AppColors.goldSoft
                        : Colors.white.withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                ),
                child: Center(
                  child: Icon(
                    isFinalGift
                        ? Icons.card_giftcard_rounded
                        : (filled ? Icons.content_cut_rounded : Icons.circle),
                    size: isFinalGift ? 18 : (filled ? 17 : 6),
                    color: filled
                        ? AppColors.espresso
                        : Colors.white.withValues(alpha: isFinalGift ? 0.8 : 0.3),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  remaining == 0
                      ? 'Bravo ! Votre récompense est prête.'
                      : 'Plus que $remaining ${remaining == 1 ? 'visite' : 'visites'} avant un soin offert.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: onShowQr,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.espresso,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                label: const Text(
                  'Mon QR',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
