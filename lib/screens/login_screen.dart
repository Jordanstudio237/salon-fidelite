import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/salon_logo_badge.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  int _tabIndex = 0; // 0 = Gérant, 1 = Super Admin
  final _pinController = TextEditingController();
  final _adminUserController = TextEditingController();
  final _adminPassController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _adminUserController.dispose();
    _adminPassController.dispose();
    super.dispose();
  }

  void _submitManager() {
    setState(() => _error = null);
    final salon = widget.controller.activeSalon;
    if (!salon.isActive) {
      setState(
        () => _error =
            'Ce salon est suspendu. Contactez votre administrateur.',
      );
      return;
    }
    final ok = widget.controller.loginAsManager(_pinController.text);
    if (!ok) {
      setState(() => _error = 'Code PIN incorrect. (Démo : ${salon.managerPin})');
    } else {
      _pinController.clear();
    }
  }

  void _submitSuperAdmin() {
    setState(() => _error = null);
    final ok = widget.controller.loginAsSuperAdmin(
      username: _adminUserController.text,
      password: _adminPassController.text,
    );
    if (!ok) {
      setState(() => _error = 'Identifiants Super Admin incorrects.');
    } else {
      _adminPassController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final salon = controller.activeSalon;
    final brandColor = Color(salon.brandColorValue);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SalonLogoBadge(
                        logoKey: salon.logoKey,
                        color: brandColor,
                        size: 56,
                        borderRadius: 16,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              salon.name,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${salon.sector.label} • ${salon.city}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (controller.db.salons.length > 1) ...[
                    DropdownButtonFormField<String>(
                      initialValue: salon.id,
                      decoration: const InputDecoration(
                        labelText: 'Salon actif',
                        prefixIcon: Icon(Icons.storefront_outlined),
                      ),
                      items: controller.db.salons
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                s.isActive ? s.name : '${s.name} (Suspendu)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _error = null);
                          controller.selectSalon(value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.store_rounded, size: 18),
                        label: Text('Gérant'),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.admin_panel_settings_rounded, size: 18),
                        label: Text('Super Admin'),
                      ),
                    ],
                    selected: {_tabIndex},
                    onSelectionChanged: (set) {
                      setState(() {
                        _tabIndex = set.first;
                        _error = null;
                      });
                    },
                  ),
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _tabIndex == 0
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Espace Gestionnaire du salon',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Gérez vos clients, vos prix en FCFA, la fidélité et la caisse du jour — 100 % hors-ligne.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _pinController,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  maxLength: 6,
                                  decoration: const InputDecoration(
                                    labelText: 'Code PIN Gérant',
                                    prefixIcon: Icon(Icons.lock_outline_rounded),
                                    counterText: '',
                                  ),
                                  onSubmitted: (_) => _submitManager(),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'PIN démo de ce salon : ${salon.managerPin}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: AppColors.danger,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: _submitManager,
                                  icon: const Icon(Icons.login_rounded),
                                  label: const Text('Ouvrir mon salon'),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Console Super Admin',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Réservé au concepteur : gestion multi-salons, logos, couleurs, licences et suivi global.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _adminUserController,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: "Nom d'utilisateur",
                                    prefixIcon: Icon(Icons.person_outline_rounded),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _adminPassController,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Mot de passe',
                                    prefixIcon: Icon(Icons.key_outlined),
                                  ),
                                  onSubmitted: (_) => _submitSuperAdmin(),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    _error!,
                                    style: const TextStyle(
                                      color: AppColors.danger,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: _submitSuperAdmin,
                                  icon: const Icon(
                                    Icons.admin_panel_settings_rounded,
                                  ),
                                  label: const Text('Accéder au Super Admin'),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.offline_pin_outlined,
                        size: 16,
                        color: AppColors.success,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Mode hors-ligne actif • Devise : FCFA',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
