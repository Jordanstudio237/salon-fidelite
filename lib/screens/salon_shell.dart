import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import 'budget_tab.dart';
import 'clients_tab.dart';
import 'services_tab.dart';
import 'settings_tab.dart';

class SalonShell extends StatefulWidget {
  const SalonShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<SalonShell> createState() => _SalonShellState();
}

class _SalonShellState extends State<SalonShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ClientsTab(controller: widget.controller),
      BudgetTab(controller: widget.controller),
      ServicesTab(controller: widget.controller),
      SettingsTab(controller: widget.controller),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.people_outline_rounded),
              selectedIcon: Icon(Icons.people_rounded),
              label: 'Clients',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Caisse',
            ),
            NavigationDestination(
              icon: Icon(Icons.sell_outlined),
              selectedIcon: Icon(Icons.sell_rounded),
              label: 'Tarifs',
            ),
            NavigationDestination(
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
