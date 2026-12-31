import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/app_update_service.dart';
import '../services/brand_helpers.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import 'budget_tab.dart';
import 'clients_tab.dart';
import 'settings_tab.dart';
import 'stock_tab.dart';
import 'subscription_lock_screen.dart';
import '../widgets/typewriter_text.dart';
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
  bool _loginGreetingDismissed = false;
  AppReleaseInfo? _availableUpdate;
  bool _updateDismissed = false;

  @override
  void initState() {
    super.initState();
    _maybeShowWelcomeGuide();
    _checkAppUpdate();
  }

  Future<void> _checkAppUpdate() async {
    final info = await AppUpdateService.checkForUpdate();
    if (!mounted || info == null) return;
    setState(() => _availableUpdate = info);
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
    // Show promo banner ONLY on Clients (0) and Réglages (3) tabs.
    final showBannerHere = banners.isNotEmpty && (_index == 0 || _index == 3);
    final showLoginGreeting =
        !_loginGreetingDismissed &&
        !_welcomeDialogShown &&
        widget.controller.pendingWelcomeSalonName == null &&
        _index == 0;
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
          if (_availableUpdate != null && !_updateDismissed)
            SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF1D64A6).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.system_update_rounded,
                      color: Color(0xFF1D64A6),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mise à jour ${_availableUpdate!.latestVersionName} disponible (vos données sont conservées).',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF123C63),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          AppUpdateService.openUpdateDownload(_availableUpdate!),
                      child: const Text('Mettre à jour'),
                    ),
                    if (!_availableUpdate!.isMandatory)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 17),
                        onPressed: () => setState(() => _updateDismissed = true),
                      ),
                  ],
                ),
              ),
            ),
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
                            'Bonjour, je souhaite renouveler l’abonnement de "${salon.name}" sur SalonFidèle.';
                        final opened = await openSupportWhatsApp(
                          message: msg,
                          phoneRaw: widget.controller.db.supportWhatsApp,
                        );
                        if (!opened && context.mounted) {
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
          if (salon.isDemoData)
            SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.science_outlined,
                      size: 13,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Mode démo / Données test',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (showBannerHere)
            SafeArea(
              top: !showExpiryWarning && !salon.isDemoData,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.campaign_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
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
                          const SizedBox(height: 2),
                          Text(
                            banners.first.message,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 12,
                              height: 1.35,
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
          if (showLoginGreeting)
            SafeArea(
              top: !showExpiryWarning && !salon.isDemoData && !showBannerHere,
              bottom: false,
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.fromLTRB(14, 9, 8, 9),
                decoration: BoxDecoration(
                  color: Color(salon.brandColorValue).withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Color(salon.brandColorValue).withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.waving_hand_rounded,
                      size: 18,
                      color: Color(salon.brandColorValue),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: TypewriterText(
                        'Bienvenue dans votre espace « ${salon.name} » !',
                        msPerWord: 220,
                        initialDelayMs: 260,
                        cursorColor: Color(salon.brandColorValue),
                        style: TextStyle(
                          fontSize: 12.8,
                          fontWeight: FontWeight.w700,
                          color: Color(salon.brandColorValue),
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(salon.brandColorValue),
                      ),
                      onPressed: () =>
                          setState(() => _loginGreetingDismissed = true),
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
