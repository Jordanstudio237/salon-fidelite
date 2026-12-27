import 'package:material_ui/material_ui.dart';

import '../data/mock_catalog.dart';
import '../models/loyalty_models.dart';
import '../state/loyalty_controller.dart';
import '../theme/app_theme.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key, required this.controller});

  final LoyaltyController controller;

  IconData _iconForName(String name) {
    return switch (name) {
      'air' => Icons.air_rounded,
      'spa' => Icons.spa_rounded,
      'palette' => Icons.palette_outlined,
      'bottle' => Icons.local_mall_outlined,
      'cut' => Icons.content_cut_rounded,
      _ => Icons.card_giftcard_rounded,
    };
  }

  Future<void> _confirmRedeem(BuildContext context, RewardItem reward) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Utiliser vos points ?'),
        content: Text(
          'Échanger ${reward.pointsCost} points contre « ${reward.title} » ? Un bon unique sera généré immédiatement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Échanger'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final voucher = await controller.redeemReward(reward);
    if (context.mounted && voucher != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bon créé : ${voucher.code} — montrez-le en caisse.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final vouchers = state.vouchers;

    return Scaffold(
      appBar: AppBar(title: const Text('Offres & Récompenses')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.espresso,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Solde disponible',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.pointsBalance} points',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.tier.perk,
                        style: const TextStyle(
                          color: AppColors.goldSoft,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.goldSoft,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
          if (vouchers.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text(
              'Mes bons générés',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...vouchers.map(
              (voucher) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  color: voucher.used ? AppColors.surfaceWarm : AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: voucher.used
                                ? AppColors.border
                                : AppColors.sageSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.confirmation_number_outlined,
                            color: voucher.used
                                ? AppColors.textSecondary
                                : AppColors.sage,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                voucher.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  decoration: voucher.used
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Code : ${voucher.code}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.espresso,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (voucher.used)
                          const Text(
                            'Utilisé',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else
                          TextButton(
                            onPressed: () =>
                                controller.markVoucherUsed(voucher.code),
                            child: const Text('Valider'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          const Text(
            'Catalogue fidélité',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...MockCatalog.rewards.map((reward) {
            final unlocked = state.pointsBalance >= reward.pointsCost;
            final progress =
                (state.pointsBalance / reward.pointsCost).clamp(0.0, 1.0);
            final missing = (reward.pointsCost - state.pointsBalance).clamp(0, reward.pointsCost);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: unlocked
                                  ? AppColors.goldSoft
                                  : AppColors.surfaceWarm,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _iconForName(reward.iconName),
                              color: AppColors.espresso,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  reward.title,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  reward.subtitle,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: AppColors.surfaceWarm,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            unlocked ? AppColors.sage : AppColors.gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            unlocked
                                ? '${reward.pointsCost} pts • Disponible'
                                : '${reward.pointsCost} pts • Manque $missing pts',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: unlocked
                                  ? AppColors.sage
                                  : AppColors.textSecondary,
                            ),
                          ),
                          if (unlocked)
                            FilledButton(
                              onPressed: () => _confirmRedeem(context, reward),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.espresso,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Échanger'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
