import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';

class StockTab extends StatelessWidget {
  const StockTab({super.key, required this.controller});

  final AppController controller;

  Future<void> _showStockEditor(
    BuildContext context, {
    StockItem? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(
      text: existing?.category ?? 'Produits',
    );
    final qtyCtrl = TextEditingController(
      text: existing != null ? '${existing.quantity}' : '1',
    );
    final alertCtrl = TextEditingController(
      text: existing != null ? '${existing.minAlertQty}' : '2',
    );
    final buyCtrl = TextEditingController(
      text: existing != null ? '${existing.buyPriceFcfa}' : '0',
    );
    final sellCtrl = TextEditingController(
      text: existing != null ? '${existing.sellPriceFcfa}' : '0',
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
                  existing == null ? 'Nouveau produit' : 'Modifier le produit',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom du produit *',
                    hintText: 'Ex. Gel fort, lames, crème...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie (Produits, Revente, Consommables...)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantité',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: alertCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Alerte si ≤',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: buyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prix achat (FCFA)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: sellCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Prix vente (FCFA)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) return;
                      controller.upsertStockItem(
                        existingId: existing?.id,
                        name: nameCtrl.text,
                        category: catCtrl.text,
                        quantity: int.tryParse(qtyCtrl.text.trim()) ?? 0,
                        minAlertQty: int.tryParse(alertCtrl.text.trim()) ?? 2,
                        buyPriceFcfa: int.tryParse(buyCtrl.text.trim()) ?? 0,
                        sellPriceFcfa: int.tryParse(sellCtrl.text.trim()) ?? 0,
                      );
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      existing == null ? 'Ajouter au stock' : 'Enregistrer',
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
    catCtrl.dispose();
    qtyCtrl.dispose();
    alertCtrl.dispose();
    buyCtrl.dispose();
    sellCtrl.dispose();
  }

  Future<void> _showAdjustDialog(
    BuildContext context,
    StockItem item, {
    required bool isEntry,
  }) async {
    final qtyCtrl = TextEditingController(text: '1');
    var syncCashbox = isEntry ? item.buyPriceFcfa > 0 : item.sellPriceFcfa > 0;
    final activePayments =
        controller.activeSalon.paymentSettings.activeMethods;
    var payment = activePayments.first;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              isEntry ? 'Entrée stock : ${item.name}' : 'Sortie / Vente : ${item.name}',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantité',
                  ),
                ),
                const SizedBox(height: 10),
                if (isEntry && item.buyPriceFcfa > 0)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Ajouter en dépense caisse',
                      style: TextStyle(fontSize: 13.5),
                    ),
                    subtitle: Text(
                      '${formatFcfa(item.buyPriceFcfa)} / unité',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: syncCashbox,
                    onChanged: (v) => setDialogState(() => syncCashbox = v),
                  ),
                if (!isEntry && item.sellPriceFcfa > 0) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Encaisser en caisse',
                      style: TextStyle(fontSize: 13.5),
                    ),
                    subtitle: Text(
                      '${formatFcfa(item.sellPriceFcfa)} / unité',
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: syncCashbox,
                    onChanged: (v) => setDialogState(() => syncCashbox = v),
                  ),
                  if (syncCashbox)
                    Wrap(
                      spacing: 6,
                      children: activePayments.map((m) {
                        return ChoiceChip(
                          label: Text(
                            m.label,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: payment == m,
                          onSelected: (_) => setDialogState(() => payment = m),
                        );
                      }).toList(),
                    ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () {
                  final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                  if (qty <= 0) return;
                  controller.adjustStock(
                    itemId: item.id,
                    delta: isEntry ? qty : -qty,
                    recordInCashbox: syncCashbox,
                    paymentMethod: payment,
                  );
                  Navigator.of(context).pop();
                },
                child: const Text('Valider'),
              ),
            ],
          );
        },
      ),
    );

    qtyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final salon = controller.activeSalon;
    final items = salon.stock;
    final lowCount = salon.lowStockCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock simple'),
        actions: [
          IconButton(
            tooltip: 'Copier export CSV du stock (Excel)',
            onPressed: () async {
              final csv = controller.buildStockCsv();
              await Clipboard.setData(ClipboardData(text: csv));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Export CSV du stock copié ! Collez-le dans Excel.',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showStockEditor(context),
        icon: const Icon(Icons.add_box_outlined),
        label: const Text('Produit'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Valeur du stock',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          formatFcfa(salon.totalStockValueFcfa),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  color: lowCount > 0
                      ? AppColors.warningSoft
                      : AppColors.successSoft,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Alertes rupture',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          lowCount == 0
                              ? 'Tout est OK'
                              : '$lowCount produit(s)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: lowCount > 0
                                ? AppColors.warning
                                : AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Ajoutez vos shampoings, lames, crèmes ou produits à revendre pour suivre vos quantités facilement.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (item.isLowStock) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.dangerSoft,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: const Text(
                                            'Stock bas',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.danger,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.category} • Achat ${formatFcfa(item.buyPriceFcfa)}'
                                    '${item.sellPriceFcfa > 0 ? ' • Vente ${formatFcfa(item.sellPriceFcfa)}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceWarm,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'edit') {
                                  _showStockEditor(context, existing: item);
                                } else if (v == 'delete') {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Supprimer le produit ?'),
                                      content: Text(
                                        'Voulez-vous vraiment retirer « ${item.name} » du stock ?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: const Text('Annuler'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.danger,
                                          ),
                                          child: const Text('Supprimer'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true) {
                                    controller.deleteStockItem(item.id);
                                  }
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Modifier'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Supprimer'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _showAdjustDialog(
                                  context,
                                  item,
                                  isEntry: false,
                                ),
                                icon: const Icon(Icons.remove_rounded, size: 17),
                                label: Text(
                                  item.sellPriceFcfa > 0 ? 'Vendre' : 'Sortie',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _showAdjustDialog(
                                  context,
                                  item,
                                  isEntry: true,
                                ),
                                icon: const Icon(Icons.add_rounded, size: 17),
                                label: const Text('Entrée'),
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
