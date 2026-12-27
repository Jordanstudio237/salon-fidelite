import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/mock_catalog.dart';
import '../models/loyalty_models.dart';
import '../state/loyalty_controller.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final LoyaltyController controller;

  Future<void> _openSalonMode(BuildContext context) async {
    final pinController = TextEditingController();
    final unlocked = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mode Salon (Coiffeur)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Entrez le code PIN du salon pour valider une visite et ajouter un tampon. (Démo : 1234)',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: InputDecoration(
                labelText: 'Code PIN',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              final ok = pinController.text.trim() == MockCatalog.salonPin;
              Navigator.of(context).pop(ok);
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    pinController.dispose();

    if (unlocked != true) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Code PIN annulé ou incorrect.')),
        );
      }
      return;
    }

    if (!context.mounted) return;
    await _showRegisterVisitSheet(context);
  }

  Future<void> _showRegisterVisitSheet(BuildContext context) async {
    var selectedService = MockCatalog.services.first;
    var selectedStylist = MockCatalog.stylists.first;
    final noteController = TextEditingController();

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
                6,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Valider une visite client',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<HairService>(
                    initialValue: selectedService,
                    decoration: InputDecoration(
                      labelText: 'Prestation réalisée',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: MockCatalog.services
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text('${s.name} (+${s.pointsEarned} pts)'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedService = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Stylist>(
                    initialValue: selectedStylist,
                    decoration: InputDecoration(
                      labelText: 'Coiffeur',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: MockCatalog.stylists
                        .map(
                          (st) => DropdownMenuItem(
                            value: st,
                            child: Text(st.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedStylist = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      labelText: 'Note technique (optionnel)',
                      hintText: 'Ex. patine dorée 12 min',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final unlockedGift = await controller.registerVisit(
                          service: selectedService,
                          stylist: selectedStylist,
                          note: noteController.text,
                        );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                unlockedGift
                                    ? 'Visite ajoutée ! Carte complète : 1 soin offert débloqué.'
                                    : 'Visite ajoutée : +1 tampon et +${selectedService.pointsEarned} pts base.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.verified_rounded),
                      label: const Text('Ajouter 1 tampon & points'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    noteController.dispose();
  }

  Future<void> _editProfile(BuildContext context, SalonState state) async {
    final nameCtrl = TextEditingController(text: state.clientName);
    final prefCtrl = TextEditingController(text: state.hairPreference);

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier mon profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom complet'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: prefCtrl,
              decoration: const InputDecoration(
                labelText: 'Préférences capillaires',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              await controller.updateProfile(
                clientName: nameCtrl.text,
                hairPreference: prefCtrl.text,
              );
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    prefCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final nextTier = state.tier.nextTier;
    final progress = nextTier == null
        ? 1.0
        : (state.lifetimePoints / nextTier.minPoints).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            onPressed: () => _editProfile(context, state),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Modifier le profil',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.espresso,
                    foregroundColor: AppColors.goldSoft,
                    child: Text(
                      state.clientName
                          .split(' ')
                          .where((e) => e.isNotEmpty)
                          .take(2)
                          .map((e) => e[0].toUpperCase())
                          .join(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.clientName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Statut ${state.tier.label} • ${state.lifetimePoints} pts cumulés',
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
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Progression VIP',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceWarm,
                      valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    nextTier == null
                        ? 'Félicitations, vous êtes au niveau maximal (Or).'
                        : 'Plus que ${nextTier.minPoints - state.lifetimePoints} pts cumulés pour atteindre le statut ${nextTier.label}.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: AppColors.surfaceWarm,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.group_add_outlined, color: AppColors.espresso),
                      SizedBox(width: 8),
                      Text(
                        'Parrainez un proche',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '10 € offerts pour vous et votre ami dès sa première visite au salon.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            state.referralCode,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3,
                              color: AppColors.espresso,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: state.referralCode),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Code de parrainage copié !'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copier'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.spa_outlined),
                  title: const Text('Préférences capillaires'),
                  subtitle: Text(state.hairPreference),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.cake_outlined),
                  title: const Text('Mois d’anniversaire'),
                  subtitle: Text(
                    '${state.birthdayMonth} — surprise offerte au salon',
                  ),
                ),
                const Divider(indent: 16, endIndent: 16),
                const ListTile(
                  leading: Icon(Icons.location_on_outlined),
                  title: Text(MockCatalog.salonName),
                  subtitle: Text(MockCatalog.salonAddress),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.point_of_sale_rounded,
                    color: AppColors.espresso,
                  ),
                  title: const Text(
                    'Mode Salon (Valider une visite)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Accès coiffeur • Ajouter un tampon (PIN démo : 1234)',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openSalonMode(context),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.refresh_rounded),
                  title: const Text('Réinitialiser la démo'),
                  onTap: () async {
                    await controller.resetDemoData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Données de démonstration restaurées.'),
                        ),
                      );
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
