import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/brand_helpers.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/salon_logo_badge.dart';
import 'services_tab.dart';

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

  Future<void> _showBrandingEditor(BuildContext context) async {
    final salon = widget.controller.activeSalon;
    final nameCtrl = TextEditingController(text: salon.name);
    final cityCtrl = TextEditingController(text: salon.city);
    final pinCtrl = TextEditingController(text: salon.managerPin);
    var sector = salon.sector;
    var colorValue = salon.brandColorValue;
    var logoKey = salon.logoKey;
    String? logoBase64 = salon.logoBase64;
    var clearedLogo = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SalonLogoBadge(
                          logoKey: logoKey,
                          logoBase64: logoBase64,
                          color: Color(colorValue),
                          size: 46,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Personnaliser mon salon',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nom du salon / institut',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Ville / Quartier',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: pinCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Mot de passe',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<BusinessSector>(
                      initialValue: sector,
                      decoration: const InputDecoration(labelText: 'Activité'),
                      items: BusinessSector.values
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => sector = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Couleur de votre application',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...AppColors.presets.map((p) {
                          final selected = p.colorValue == colorValue;
                          return InkWell(
                            onTap: () =>
                                setModalState(() => colorValue = p.colorValue),
                            borderRadius: BorderRadius.circular(999),
                            child: CircleAvatar(
                              radius: selected ? 18 : 15,
                              backgroundColor: Color(p.colorValue),
                              child: selected
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    )
                                  : null,
                            ),
                          );
                        }),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showVisualColorPicker(
                              context,
                              initialColorValue: colorValue,
                            );
                            if (picked != null) {
                              setModalState(() => colorValue = picked);
                            }
                          },
                          icon: const Icon(
                            Icons.format_color_fill_rounded,
                            size: 18,
                          ),
                          label: const Text('Autre couleur'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Votre logo / icône',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (logoBase64 != null)
                              TextButton(
                                onPressed: () => setModalState(() {
                                  logoBase64 = null;
                                  clearedLogo = true;
                                }),
                                child: const Text('Retirer'),
                              ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final imported =
                                    await pickLogoAsBase64(context);
                                if (imported != null) {
                                  setModalState(() {
                                    logoBase64 = imported;
                                    clearedLogo = false;
                                  });
                                }
                              },
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                size: 17,
                              ),
                              label: const Text('Importer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Formats acceptés : PNG, JPG, WebP (image carrée conseillée, max 2 Mo).',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SalonLogoBadge.options.map((opt) {
                        return ChoiceChip(
                          avatar: Icon(opt.icon, size: 17),
                          label: Text(opt.label),
                          selected: logoBase64 == null && logoKey == opt.key,
                          onSelected: (_) => setModalState(() {
                            logoBase64 = null;
                            clearedLogo = true;
                            logoKey = opt.key;
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          widget.controller.updateActiveSalonBranding(
                            name: nameCtrl.text,
                            city: cityCtrl.text,
                            sector: sector,
                            brandColorValue: colorValue,
                            logoKey: logoKey,
                            logoBase64: logoBase64,
                            clearLogoBase64: clearedLogo,
                            managerPin: pinCtrl.text,
                          );
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Apparence de votre salon mise à jour !'),
                            ),
                          );
                        },
                        child: const Text('Enregistrer'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    cityCtrl.dispose();
    pinCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final salon = widget.controller.activeSalon;
    final brandColor = Color(salon.brandColorValue);

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: SalonLogoBadge(
                logoKey: salon.logoKey,
                logoBase64: salon.logoBase64,
                color: brandColor,
                size: 48,
              ),
              title: Text(
                salon.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                '${salon.sector.label} • Appuyez pour modifier logo, nom et couleurs',
                style: const TextStyle(fontSize: 12.5),
              ),
              trailing: const Icon(Icons.palette_outlined),
              onTap: () => _showBrandingEditor(context),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.surfaceWarm,
            child: ListTile(
              leading: const Icon(Icons.workspace_premium_outlined),
              title: Text(
                'Abonnement : ${salon.plan.label}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Valable jusqu’au ${formatShortDate(salon.subscriptionExpiresAt)} (${salon.daysUntilExpiry} j restants)',
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.sell_outlined),
              title: const Text(
                'Gérer mes tarifs & prestations (FCFA)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${salon.services.length} prestation(s) configurée(s)'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ServicesTab(controller: widget.controller),
                  ),
                );
              },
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
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Se déconnecter / Changer de rôle'),
              onTap: widget.controller.logout,
            ),
          ),
        ],
      ),
    );
  }
}
