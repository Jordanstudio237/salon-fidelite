import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/app_update_service.dart';
import '../services/brand_helpers.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/location_picker_dialog.dart';
import '../widgets/password_strength_indicator.dart';
import '../widgets/salon_logo_badge.dart';
import 'legal_screen.dart';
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
    double? latitude = salon.latitude;
    double? longitude = salon.longitude;
    var clearedCoordinates = false;
    var sector = salon.sector;
    var colorValue = salon.brandColorValue;
    var logoKey = salon.logoKey;
    String? logoBase64 = salon.logoBase64;
    final specialtyKeys = <String>{
      if (salon.specialtyKeys.isNotEmpty)
        ...salon.specialtyKeys
      else
        salon.logoKey,
    };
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
                    TextField(
                      controller: cityCtrl,
                      decoration: InputDecoration(
                        labelText: 'Ville / Quartier',
                        helperText: latitude != null && longitude != null
                            ? 'Position GPS : ${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)}'
                            : 'Écrivez ou touchez l’icône carte pour localiser',
                        prefixIcon: IconButton(
                          tooltip: 'Choisir sur la carte (GPS ou recherche)',
                          icon: Icon(
                            latitude != null && longitude != null
                                ? Icons.location_on_rounded
                                : Icons.location_on_outlined,
                            color: latitude != null && longitude != null
                                ? Color(colorValue)
                                : null,
                          ),
                          onPressed: () async {
                            final picked = await showLocationPickerDialog(
                              context,
                              initialQuery: cityCtrl.text,
                              initialLatitude: latitude,
                              initialLongitude: longitude,
                              accentColor: Color(colorValue),
                            );
                            if (picked == null) return;
                            setModalState(() {
                              cityCtrl.text = picked.label;
                              latitude = picked.latitude;
                              longitude = picked.longitude;
                              clearedCoordinates = false;
                            });
                          },
                        ),
                        suffixIcon: latitude != null && longitude != null
                            ? IconButton(
                                tooltip: 'Effacer la position GPS',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setModalState(() {
                                  latitude = null;
                                  longitude = null;
                                  clearedCoordinates = true;
                                }),
                              )
                            : IconButton(
                                tooltip: 'Ouvrir la carte',
                                icon: Icon(
                                  Icons.map_outlined,
                                  color: Color(colorValue),
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final picked = await showLocationPickerDialog(
                                    context,
                                    initialQuery: cityCtrl.text,
                                    initialLatitude: latitude,
                                    initialLongitude: longitude,
                                    accentColor: Color(colorValue),
                                  );
                                  if (picked == null) return;
                                  setModalState(() {
                                    cityCtrl.text = picked.label;
                                    latitude = picked.latitude;
                                    longitude = picked.longitude;
                                    clearedCoordinates = false;
                                  });
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: pinCtrl,
                      obscureText: true,
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Mot de passe (min. 8 car.)',
                      ),
                    ),
                    PasswordStrengthIndicator(password: pinCtrl.text),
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
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const Text(
                          'Votre logo / icône',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Wrap(
                          spacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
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
                    const Text(
                      'Sélectionnez une ou plusieurs spécialités (ex. Coiffure + Soin/Spa + Onglerie).',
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
                        final isSelected = specialtyKeys.contains(opt.key);
                        final accent = Color(colorValue);
                        return FilterChip(
                          avatar: Icon(
                            opt.icon,
                            size: 16,
                            color: isSelected
                                ? accent
                                : AppColors.textSecondary,
                          ),
                          label: Text(
                            opt.label,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          selected: isSelected,
                          showCheckmark: false,
                          selectedColor: accent.withValues(alpha: 0.14),
                          side: BorderSide(
                            color: isSelected ? accent : AppColors.border,
                          ),
                          onSelected: (checked) => setModalState(() {
                            if (checked) {
                              specialtyKeys.add(opt.key);
                              if (specialtyKeys.length == 1) {
                                logoKey = opt.key;
                              }
                            } else if (specialtyKeys.length > 1) {
                              specialtyKeys.remove(opt.key);
                              if (logoKey == opt.key) {
                                logoKey = specialtyKeys.first;
                              }
                            }
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final trimmedPin = pinCtrl.text.trim();
                          if (trimmedPin.isNotEmpty && trimmedPin.length < 8) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Le mot de passe doit contenir au moins 8 caractères.',
                                ),
                              ),
                            );
                            return;
                          }
                          widget.controller.updateActiveSalonBranding(
                            name: nameCtrl.text,
                            city: cityCtrl.text,
                            latitude: latitude,
                            longitude: longitude,
                            clearCoordinates: clearedCoordinates,
                            sector: sector,
                            brandColorValue: colorValue,
                            logoKey: logoKey,
                            logoBase64: logoBase64,
                            clearLogoBase64: clearedLogo,
                            specialtyKeys: specialtyKeys.toList(),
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
            'Moyens de paiement',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Espèces'),
                  subtitle: const Text('Activé par défaut en caisse'),
                  value: salon.paymentSettings.enableCash,
                  onChanged: (v) {
                    if (!v &&
                        !salon.paymentSettings.enableMobileMoney &&
                        !salon.paymentSettings.enableCard) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Gardez au moins un moyen de paiement activé.',
                          ),
                        ),
                      );
                      return;
                    }
                    widget.controller.updatePaymentSettings(
                      salon.paymentSettings.copyWith(enableCash: v),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile(
                  title: const Text('Mobile Money (MTN / Orange)'),
                  subtitle: const Text(
                    'Afficher ou masquer dans Caisse & Budget',
                  ),
                  value: salon.paymentSettings.enableMobileMoney,
                  onChanged: (v) {
                    if (!v &&
                        !salon.paymentSettings.enableCash &&
                        !salon.paymentSettings.enableCard) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Gardez au moins un moyen de paiement activé.',
                          ),
                        ),
                      );
                      return;
                    }
                    widget.controller.updatePaymentSettings(
                      salon.paymentSettings.copyWith(enableMobileMoney: v),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                SwitchListTile(
                  title: const Text('Carte bancaire'),
                  subtitle: const Text(
                    'Afficher ou masquer dans Caisse & Budget',
                  ),
                  value: salon.paymentSettings.enableCard,
                  onChanged: (v) {
                    if (!v &&
                        !salon.paymentSettings.enableCash &&
                        !salon.paymentSettings.enableMobileMoney) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Gardez au moins un moyen de paiement activé.',
                          ),
                        ),
                      );
                      return;
                    }
                    widget.controller.updatePaymentSettings(
                      salon.paymentSettings.copyWith(enableCard: v),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Programme de fidélité',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: brandColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: brandColor.withValues(alpha: 0.22)),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 18, color: brandColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Règle active : ${widget.controller.loyaltyRuleSummary}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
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
                  TextField(
                    controller: _refReferrerCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Bonus parrain (points gagnés)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _refNewCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Bonus filleul (points offerts)',
                    ),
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
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Équipe / Coiffeurs',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final ctrl = TextEditingController();
                          final added = await showDialog<String>(
                            context: context,
                            builder: (dialogCtx) => AlertDialog(
                              title: const Text('Ajouter un coiffeur'),
                              content: TextField(
                                controller: ctrl,
                                autofocus: true,
                                decoration: const InputDecoration(
                                  hintText: 'Ex. Marcel, Aline…',
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogCtx).pop(),
                                  child: const Text('Annuler'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(dialogCtx)
                                      .pop(ctrl.text.trim()),
                                  child: const Text('Ajouter'),
                                ),
                              ],
                            ),
                          );
                          ctrl.dispose();
                          if (added != null && added.isNotEmpty) {
                            widget.controller.updateStaffMembers([
                              ...widget.controller.activeSalon.staffMembers,
                              added,
                            ]);
                          }
                        },
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: const Text('Ajouter'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (widget.controller.activeSalon.staffMembers.isEmpty)
                    const Text(
                      'Ajoutez vos coiffeurs pour suivre le chiffre d’affaires par employé dans Caisse & Budget.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.controller.activeSalon.staffMembers
                          .map(
                            (member) => InputChip(
                              label: Text(member),
                              onDeleted: () {
                                final updated = widget
                                    .controller.activeSalon.staffMembers
                                    .where((e) => e != member)
                                    .toList();
                                widget.controller.updateStaffMembers(updated);
                              },
                            ),
                          )
                          .toList(),
                    ),
                  const Divider(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Mode employé (accès limité)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Masque le bénéfice net, bloque les prix/sauvegardes et le réglage de l’objectif.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: widget.controller.isStaffMode,
                    onChanged: (enable) async {
                      if (enable) {
                        widget.controller.setStaffMode(true);
                        return;
                      }
                      final pinCtrl = TextEditingController();
                      final entered = await showDialog<String>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Déverrouiller le mode gérant'),
                          content: TextField(
                            controller: pinCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Code PIN rapide (4 chiffres) ou mot de passe',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(dCtx).pop(),
                              child: const Text('Annuler'),
                            ),
                            ElevatedButton(
                              onPressed: () =>
                                  Navigator.of(dCtx).pop(pinCtrl.text.trim()),
                              child: const Text('Déverrouiller'),
                            ),
                          ],
                        ),
                      );
                      pinCtrl.dispose();
                      if (entered == null) return;
                      if (widget.controller.verifyManagerUnlock(entered)) {
                        widget.controller.setStaffMode(false);
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Code ou mot de passe incorrect.'),
                          ),
                        );
                      }
                    },
                  ),
                  if (!widget.controller.isStaffMode) ...[
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.pin_outlined),
                      title: const Text(
                        'Code PIN rapide gérant (4 chiffres)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        widget.controller.activeSalon.managerQuickPin.isEmpty
                            ? 'Optionnel — pour sortir vite du mode employé'
                            : 'Configuré (••••)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.edit_outlined, size: 18),
                      onTap: () async {
                        final ctrl = TextEditingController(
                          text: widget.controller.activeSalon.managerQuickPin,
                        );
                        final val = await showDialog<String>(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            title: const Text('Code PIN rapide (4 chiffres)'),
                            content: TextField(
                              controller: ctrl,
                              keyboardType: TextInputType.number,
                              maxLength: 4,
                              obscureText: true,
                              decoration: const InputDecoration(
                                hintText: 'Ex. 1234 (vide pour retirer)',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dCtx).pop(),
                                child: const Text('Annuler'),
                              ),
                              ElevatedButton(
                                onPressed: () =>
                                    Navigator.of(dCtx).pop(ctrl.text.trim()),
                                child: const Text('Enregistrer'),
                              ),
                            ],
                          ),
                        );
                        ctrl.dispose();
                        if (val == null) return;
                        final ok =
                            widget.controller.updateManagerQuickPin(val);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Code PIN rapide enregistré !'
                                  : 'Entrez exactement 4 chiffres (ou laissez vide).',
                            ),
                          ),
                        );
                      },
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history_rounded),
                      title: const Text(
                        'Historique d’activité',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${widget.controller.activeSalon.activityLogs.length} action(s) récente(s)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        final logs =
                            widget.controller.activeSalon.activityLogs;
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          showDragHandle: true,
                          backgroundColor: AppColors.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                          ),
                          builder: (_) => SizedBox(
                            height: MediaQuery.of(context).size.height * 0.6,
                            child: logs.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Aucune action enregistrée pour le moment.',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: logs.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 1),
                                    itemBuilder: (_, i) {
                                      final item = logs[i];
                                      final hh = item.createdAt.hour
                                          .toString()
                                          .padLeft(2, '0');
                                      final mm = item.createdAt.minute
                                          .toString()
                                          .padLeft(2, '0');
                                      return ListTile(
                                        dense: true,
                                        title: Text(
                                          item.action,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          '${item.actor} • $hh:$mm',
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.sync_rounded,
                    color: switch (widget.controller.syncStatus.name) {
                      'synced' => AppColors.success,
                      'error' => AppColors.danger,
                      _ => AppColors.warning,
                    },
                  ),
                  title: Text(
                    'Statut de synchronisation : ${widget.controller.syncStatus.label}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${widget.controller.syncQueue.pendingCount} modification(s) en attente hors-ligne'
                    '${widget.controller.lastSyncedAt != null ? '\nDernière synchro : ${widget.controller.lastSyncedAt!.hour.toString().padLeft(2, '0')}:${widget.controller.lastSyncedAt!.minute.toString().padLeft(2, '0')}' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final ok = await widget.controller.forceSyncNow();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Sauvegarde & synchronisation terminées !'
                                : 'Impossible de synchroniser pour le moment.',
                          ),
                        ),
                      );
                    },
                    child: const Text('Sync'),
                  ),
                ),
                if (!widget.controller.isStaffMode) ...[
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Sauvegarder ou restaurer mes données'),
                  subtitle: const Text(
                    'Gardez une copie de vos clients, ventes et stock en cas de changement de téléphone.',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      backgroundColor: AppColors.surface,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      builder: (sheetCtx) {
                        final importCtrl = TextEditingController();
                        return Padding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            4,
                            20,
                            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Sauvegarde de mes données',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Appuyez sur « Copier ma sauvegarde » puis collez-la dans vos Notes ou sur votre WhatsApp privé pour la garder en sécurité.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.45,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final backup = widget.controller
                                        .exportActiveSalonBackupJson();
                                    await Clipboard.setData(
                                      ClipboardData(text: backup),
                                    );
                                    if (!sheetCtx.mounted) return;
                                    Navigator.of(sheetCtx).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Sauvegarde copiée ! Collez-la dans vos Notes ou votre WhatsApp privé.',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded),
                                  label: const Text('Copier ma sauvegarde'),
                                ),
                                const SizedBox(height: 20),
                                const Divider(),
                                const SizedBox(height: 12),
                                const Text(
                                  'Vous changez de téléphone ?',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Collez ci-dessous le texte de votre ancienne sauvegarde pour récupérer vos informations.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: importCtrl,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Collez ici le texte de votre sauvegarde...',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    final ok = widget.controller
                                        .importActiveSalonBackupJson(
                                      importCtrl.text,
                                    );
                                    Navigator.of(sheetCtx).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          ok
                                              ? 'Vos données ont été restaurées !'
                                              : 'Sauvegarde non reconnue — vérifiez que vous avez collé tout le texte.',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.restore_rounded),
                                  label: const Text('Restaurer mes données'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                ],
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Confidentialité & CGU'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LegalScreen(
                        initialTab: LegalDocTab.privacy,
                        supportWhatsApp: widget.controller.db.supportWhatsApp,
                      ),
                    ),
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.system_update_rounded),
                  title: const Text('Vérifier les mises à jour'),
                  subtitle: const Text(
                    'Version installée : v${AppReleaseInfo.currentVersionName} (build ${AppReleaseInfo.currentVersionCode})',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final update = await AppUpdateService.checkForUpdate();
                    if (!context.mounted) return;
                    if (update == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Votre application est déjà à jour !'),
                        ),
                      );
                      return;
                    }
                    await showDialog<void>(
                      context: context,
                      builder: (dialogCtx) => AlertDialog(
                        title: Text(
                          'Mise à jour v${update.latestVersionName} disponible',
                        ),
                        content: Text(
                          update.notes.isNotEmpty
                              ? update.notes
                              : 'Une nouvelle version de SalonFidèle est prête. Vos données seront conservées.',
                        ),
                        actions: [
                          if (!update.isMandatory)
                            TextButton(
                              onPressed: () => Navigator.of(dialogCtx).pop(),
                              child: const Text('Plus tard'),
                            ),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(dialogCtx).pop();
                              AppUpdateService.openUpdateDownload(update);
                            },
                            icon: const Icon(Icons.download_rounded),
                            label: const Text('Télécharger'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('À propos de l’application'),
                  subtitle: const Text(
                    'v${AppReleaseInfo.currentVersionName} • Développé par Jordan Noussi',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LegalScreen(
                        initialTab: LegalDocTab.about,
                        supportWhatsApp: widget.controller.db.supportWhatsApp,
                      ),
                    ),
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: const Text('Se déconnecter / Changer de rôle'),
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Se déconnecter ?'),
                        content: const Text(
                          'Vos données locales et votre file de synchronisation hors-ligne sont conservées en sécurité.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('Annuler'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('Déconnexion'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      widget.controller.logout();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
