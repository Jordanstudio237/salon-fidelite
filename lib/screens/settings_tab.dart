import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/salon_logo_badge.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late LoyaltyMode _mode;
  late TextEditingController _pointsPerVisitCtrl;
  late TextEditingController _pointsThresholdCtrl;
  late TextEditingController _visitsFreeCtrl;
  late TextEditingController _refReferrerCtrl;
  late TextEditingController _refNewCtrl;
  late bool _familyShared;
  String? _loadedSalonId;

  void _syncFromSalon(SalonTenant salon) {
    if (_loadedSalonId == salon.id) return;
    _loadedSalonId = salon.id;
    _mode = salon.rules.mode;
    _pointsPerVisitCtrl = TextEditingController(
      text: '${salon.rules.pointsPerVisit}',
    );
    _pointsThresholdCtrl = TextEditingController(
      text: '${salon.rules.pointsRewardThreshold}',
    );
    _visitsFreeCtrl = TextEditingController(
      text: '${salon.rules.visitsForFreeService}',
    );
    _refReferrerCtrl = TextEditingController(
      text: '${salon.rules.referralBonusReferrer}',
    );
    _refNewCtrl = TextEditingController(
      text: '${salon.rules.referralBonusNewClient}',
    );
    _familyShared = salon.rules.familySharedPoints;
  }

  @override
  void initState() {
    super.initState();
    _syncFromSalon(widget.controller.activeSalon);
  }

  @override
  void dispose() {
    _pointsPerVisitCtrl.dispose();
    _pointsThresholdCtrl.dispose();
    _visitsFreeCtrl.dispose();
    _refReferrerCtrl.dispose();
    _refNewCtrl.dispose();
    super.dispose();
  }

  void _saveRules() {
    final updated = LoyaltyRules(
      mode: _mode,
      pointsPerVisit: int.tryParse(_pointsPerVisitCtrl.text.trim()) ?? 10,
      pointsRewardThreshold:
          int.tryParse(_pointsThresholdCtrl.text.trim()) ?? 50,
      visitsForFreeService: int.tryParse(_visitsFreeCtrl.text.trim()) ?? 3,
      referralBonusReferrer: int.tryParse(_refReferrerCtrl.text.trim()) ?? 10,
      referralBonusNewClient: int.tryParse(_refNewCtrl.text.trim()) ?? 10,
      familySharedPoints: _familyShared,
    );
    widget.controller.updateLoyaltyRules(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Règles de fidélité enregistrées !')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final salon = widget.controller.activeSalon;
    final brandColor = Color(salon.brandColorValue);

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages du salon')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            color: AppColors.surfaceWarm,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  SalonLogoBadge(
                    logoKey: salon.logoKey,
                    color: brandColor,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          salon.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Logo, nom et couleurs : verrouillés (gérés par le Super Admin).',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Programme de fidélité',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<LoyaltyMode>(
                    initialValue: _mode,
                    decoration: const InputDecoration(
                      labelText: 'Mode de récompense',
                    ),
                    items: LoyaltyMode.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _mode = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _pointsPerVisitCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Pts / visite',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _pointsThresholdCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Seuil récompense',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _visitsFreeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de visites pour 1 offerte (ex. 3)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _refReferrerCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Bonus parrain (pts)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _refNewCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Bonus filleul (pts)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Points famille communs'),
                    subtitle: const Text(
                      'Les coupes des enfants créditent le compte du parent.',
                    ),
                    value: _familyShared,
                    onChanged: (v) => setState(() => _familyShared = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveRules,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Enregistrer les règles'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.offline_bolt_outlined),
                  title: Text('Fonctionnement hors-ligne'),
                  subtitle: Text(
                    'Toutes les données sont enregistrées sur ce téléphone en FCFA.',
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Se déconnecter / Changer de rôle'),
                  onTap: widget.controller.logout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
