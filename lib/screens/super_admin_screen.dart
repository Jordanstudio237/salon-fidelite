import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/salon_logo_badge.dart';

class SuperAdminScreen extends StatelessWidget {
  const SuperAdminScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _showSalonEditor(
    BuildContext context, {
    SalonTenant? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? 'Douala');
    final pinCtrl = TextEditingController(text: existing?.managerPin ?? '1234');
    final noteCtrl = TextEditingController(text: existing?.adminNote ?? '');

    var sector = existing?.sector ?? BusinessSector.coiffure;
    var colorValue =
        existing?.brandColorValue ?? AppColors.presets.first.colorValue;
    var logoKey = existing?.logoKey ?? SalonLogoBadge.options.first.key;
    var isActive = existing?.isActive ?? true;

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
                          color: Color(colorValue),
                          size: 46,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            existing == null
                                ? 'Nouveau salon client'
                                : 'Personnaliser la marque',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nom du salon / institut',
                      ),
                    ),
                    const SizedBox(height: 12),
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
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: pinCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'PIN Gérant',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<BusinessSector>(
                      initialValue: sector,
                      decoration: const InputDecoration(
                        labelText: "Secteur d'activité",
                      ),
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
                    const SizedBox(height: 16),
                    const Text(
                      'Couleur de marque (réservé Super Admin)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: AppColors.presets.map((preset) {
                        final selected = preset.colorValue == colorValue;
                        return InkWell(
                          onTap: () {
                            setModalState(
                              () => colorValue = preset.colorValue,
                            );
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? Color(preset.colorValue).withValues(alpha: 0.14)
                                  : AppColors.surfaceWarm,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected
                                    ? Color(preset.colorValue)
                                    : AppColors.border,
                                width: selected ? 1.8 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 8,
                                  backgroundColor: Color(preset.colorValue),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  preset.label,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Logo / Icône du salon',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SalonLogoBadge.options.map((opt) {
                        final selected = opt.key == logoKey;
                        return ChoiceChip(
                          avatar: Icon(opt.icon, size: 17),
                          label: Text(opt.label),
                          selected: selected,
                          onSelected: (_) =>
                              setModalState(() => logoKey = opt.key),
                        );
                      }).toList(),
                    ),
                    if (existing != null) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Note interne / abonnement',
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Licence salon active'),
                        subtitle: const Text(
                          'Si désactivée, le gérant ne peut plus se connecter.',
                        ),
                        value: isActive,
                        onChanged: (v) => setModalState(() => isActive = v),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          if (nameCtrl.text.trim().isEmpty) return;
                          if (existing == null) {
                            controller.createSalon(
                              name: nameCtrl.text,
                              city: cityCtrl.text,
                              sector: sector,
                              brandColorValue: colorValue,
                              logoKey: logoKey,
                              managerPin: pinCtrl.text,
                            );
                          } else {
                            controller.updateSalonBranding(
                              salonId: existing.id,
                              name: nameCtrl.text,
                              city: cityCtrl.text,
                              sector: sector,
                              brandColorValue: colorValue,
                              logoKey: logoKey,
                              managerPin: pinCtrl.text,
                              adminNote: noteCtrl.text,
                              isActive: isActive,
                            );
                          }
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          existing == null
                              ? 'Créer ce salon'
                              : 'Enregistrer la marque',
                        ),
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
    noteCtrl.dispose();
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final passCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer le mot de passe'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Nouveau mot de passe (min. 6 caractères)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              if (passCtrl.text.trim().length >= 6) {
                controller.changeSuperAdminPassword(passCtrl.text);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mot de passe Super Admin mis à jour.'),
                  ),
                );
              }
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    passCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final salons = controller.db.salons;
    final activeCount = salons.where((s) => s.isActive).length;
    final totalClients = salons.fold<int>(0, (sum, s) => sum + s.clients.length);
    final totalRevenue = salons.fold<int>(
      0,
      (sum, s) => sum + controller.totalRevenueForSalon(s),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Super Admin • Jordan'),
        actions: [
          IconButton(
            onPressed: () => _showChangePasswordDialog(context),
            icon: const Icon(Icons.key_rounded),
            tooltip: 'Changer mot de passe',
          ),
          IconButton(
            onPressed: controller.logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSalonEditor(context),
        icon: const Icon(Icons.add_business_rounded),
        label: const Text('Nouveau salon'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.cloud_queue_rounded, color: AppColors.success),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Stockage local actif (prêt pour synchronisation gratuite Firebase Spark).',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Salons actifs',
                  value: '$activeCount / ${salons.length}',
                  icon: Icons.storefront_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Clients totaux',
                  value: '$totalClients',
                  icon: Icons.people_outline_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _MetricTile(
            label: 'Chiffre d’affaires cumulé (tous salons)',
            value: formatFcfa(totalRevenue),
            icon: Icons.payments_outlined,
          ),
          const SizedBox(height: 20),
          const Text(
            'Mes salons clients',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...salons.map((salon) {
            final salonColor = Color(salon.brandColorValue);
            final rev = controller.totalRevenueForSalon(salon);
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
                          SalonLogoBadge(
                            logoKey: salon.logoKey,
                            color: salonColor,
                            size: 46,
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
                                Text(
                                  '${salon.sector.label} • ${salon.city}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: salon.isActive
                                  ? AppColors.successSoft
                                  : AppColors.dangerSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              salon.isActive ? 'Actif' : 'Suspendu',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: salon.isActive
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _SmallChip('${salon.clients.length} clients'),
                          _SmallChip('${salon.services.length} tarifs'),
                          _SmallChip('PIN : ${salon.managerPin}'),
                          _SmallChip(formatFcfa(rev)),
                        ],
                      ),
                      if (salon.adminNote.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          salon.adminNote,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _showSalonEditor(context, existing: salon),
                              icon: const Icon(Icons.palette_outlined, size: 18),
                              label: const Text('Marque & PIN'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () =>
                                  controller.openSalonAsSuperAdmin(salon.id),
                              icon: const Icon(Icons.open_in_new_rounded, size: 18),
                              label: const Text('Ouvrir'),
                            ),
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

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.surfaceWarm,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  const _SmallChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
