import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';

class ServicesTab extends StatelessWidget {
  const ServicesTab({super.key, required this.controller});

  final AppController controller;

  Future<void> _showServiceEditor(
    BuildContext context, {
    ServiceItem? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? '${existing.priceFcfa}' : '2000',
    );
    final durationCtrl = TextEditingController(
      text: existing != null ? '${existing.durationMinutes}' : '30',
    );
    final pointsCtrl = TextEditingController(
      text: existing?.pointsOverride?.toString() ?? '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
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
                Text(
                  existing == null
                      ? 'Nouvelle prestation'
                      : 'Modifier la prestation',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la prestation',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prix (FCFA)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: durationCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Durée (min)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pointsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        'Points (vide = règle par défaut : ${controller.activeSalon.rules.pointsPerVisit} pts)',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                      final duration =
                          int.tryParse(durationCtrl.text.trim()) ?? 30;
                      final ptsText = pointsCtrl.text.trim();
                      final pts = ptsText.isEmpty ? null : int.tryParse(ptsText);
                      if (nameCtrl.text.trim().isEmpty || price < 0) return;

                      controller.upsertService(
                        existingId: existing?.id,
                        name: nameCtrl.text,
                        priceFcfa: price,
                        durationMinutes: duration,
                        pointsOverride: pts,
                      );
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      existing == null ? 'Ajouter le tarif' : 'Enregistrer',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    nameCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
    pointsCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final salon = controller.activeSalon;
    final isStaffMode = controller.isStaffMode;

    return Scaffold(
      appBar: AppBar(title: const Text('Tarifs & Prestations')),
      floatingActionButton: isStaffMode
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showServiceEditor(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajouter un tarif'),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          Text(
            isStaffMode
                ? 'Mode employé actif — consultation uniquement (modification réservée au gérant).'
                : 'Le gestionnaire peut fixer librement ses prix en FCFA et le nombre de points par prestation.',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ...salon.services.map(
            (service) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  title: Text(
                    service.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    '${service.durationMinutes} min • +${service.pointsOverride ?? salon.rules.pointsPerVisit} pts',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatFcfa(service.priceFcfa),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      if (!isStaffMode)
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _showServiceEditor(context, existing: service);
                            } else if (value == 'delete') {
                              controller.deleteService(service.id);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Modifier le prix'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Supprimer'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
