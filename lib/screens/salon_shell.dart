import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import 'budget_tab.dart';
import 'clients_tab.dart';
import 'settings_tab.dart';
import 'stock_tab.dart';
import 'subscription_lock_screen.dart';
import '../widgets/welcome_guide_dialog.dart';

class SalonShell extends StatefulWidget {
  const SalonShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<SalonShell> createState() => _SalonShellState();
}

class _SalonShellState extends State<SalonShell> {
  int _index = 0;
  final Set<String> _dismissedBannerIds = {};
  bool _welcomeDialogShown = false;

  @override
  void initState() {
    super.initState();
    _maybeShowWelcomeGuide();
  }

  void _maybeShowWelcomeGuide() {
    final salonName = widget.controller.pendingWelcomeSalonName;
    if (salonName == null || _welcomeDialogShown) return;
    _welcomeDialogShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final salon = widget.controller.activeSalon;
      await showSalonWelcomeGuide(
        context,
        salonName: salonName,
        logoKey: salon.logoKey,
        logoBase64: salon.logoBase64,
        brandColor: Color(salon.brandColorValue),
      );
      widget.controller.dismissWelcomeGuide();
    });
  }

  @override
  Widget build(BuildContext context) {
    final salon = widget.controller.activeSalon;

    // Automatic SaaS lock when subscription is expired, suspended, or clock rolled back.
    if (salon.isLocked || widget.controller.db.isClockTampered) {
      return SubscriptionLockScreen(controller: widget.controller);
    }

    final banners = widget.controller.activeBannersForCurrentSalon
        .where((b) => !_dismissedBannerIds.contains(b.id))
        .toList();
    final showExpiryWarning =
        salon.subscriptionStatus == SubscriptionStatus.expiringSoon;

    final tabs = [
      ClientsTab(controller: widget.controller),
      BudgetTab(controller: widget.controller),
      StockTab(controller: widget.controller),
      SettingsTab(controller: widget.controller),
    ];

    return Scaffold(
      body: Column(
        children: [
          if (showExpiryWarning)
            SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Votre abonnement expire dans ${salon.daysUntilExpiry} jour(s). Pensez à renouveler.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final msg =
                            'Bonjour, je souhaite renouveler "${salon.name}".';
                        await Clipboard.setData(ClipboardData(text: msg));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Message copié pour WhatsApp : ${widget.controller.db.supportWhatsApp}',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Renouveler'),
                    ),
                  ],
                ),
              ),
            ),
          if (banners.isNotEmpty)
            SafeArea(
              top: !showExpiryWarning,
              bottom: false,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                decoration: BoxDecoration(
                  color: Color(banners.first.accentColorValue),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.campaign_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            banners.first.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            banners.first.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: () => setState(
                        () => _dismissedBannerIds.add(banners.first.id),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(index: _index, children: tabs),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.people_outline_rounded),
              selectedIcon: Icon(Icons.people_rounded),
              label: 'Clients',
            ),
            const NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Caisse',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: salon.lowStockCount > 0,
                label: Text('${salon.lowStockCount}'),
                child: const Icon(Icons.inventory_2_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: salon.lowStockCount > 0,
                label: Text('${salon.lowStockCount}'),
                child: const Icon(Icons.inventory_2_rounded),
              ),
              label: 'Stock',
            ),
            const NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              selectedIcon: Icon(Icons.tune_rounded),
              label: 'Réglages',
            ),
          ],
        ),
      ),
    );
  }
}
