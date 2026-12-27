import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';

class BudgetTab extends StatefulWidget {
  const BudgetTab({super.key, required this.controller});

  final AppController controller;

  @override
  State<BudgetTab> createState() => _BudgetTabState();
}

class _BudgetTabState extends State<BudgetTab> {
  BudgetPeriod _period = BudgetPeriod.today;

  Future<void> _showAddExpenseSheet(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var category = 'Produits';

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ajouter une dépense',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Libellé (ex. lames, gel, courant)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Montant (FCFA)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['Produits', 'Loyer', 'Charges', 'Matériel', 'Autre']
                        .map(
                          (cat) => ChoiceChip(
                            label: Text(cat),
                            selected: category == cat,
                            onSelected: (_) =>
                                setModalState(() => category = cat),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
                        if (titleCtrl.text.trim().isEmpty || amount <= 0) {
                          return;
                        }
                        widget.controller.addExpense(
                          title: titleCtrl.text,
                          category: category,
                          amountFcfa: amount,
                        );
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      label: const Text('Enregistrer la dépense'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    titleCtrl.dispose();
    amountCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.controller.summaryForPeriod(_period);
    final sales = widget.controller.salesForPeriod(_period);
    final expenses = widget.controller.expensesForPeriod(_period);
    final brandColor = Color(widget.controller.activeSalon.brandColorValue);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caisse & Budget'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _showAddExpenseSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Dépense'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Wrap(
            spacing: 8,
            children: BudgetPeriod.values.map((p) {
              return ChoiceChip(
                label: Text(p.label),
                selected: _period == p,
                onSelected: (_) => setState(() => _period = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: brandColor,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bénéfice net (${_period.label})',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatFcfa(summary.netProfitFcfa),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _HeroStat(
                        'Recettes',
                        formatFcfa(summary.revenueFcfa),
                      ),
                    ),
                    Expanded(
                      child: _HeroStat(
                        'Dépenses',
                        formatFcfa(summary.expensesFcfa),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MiniCard(
                  'Passages',
                  '${summary.salesCount}',
                  Icons.people_outline_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniCard(
                  'Panier moyen',
                  formatFcfa(summary.averageTicketFcfa),
                  Icons.analytics_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _PaySplit('Espèces', summary.cashFcfa),
                  _PaySplit('Mobile Money', summary.mobileMoneyFcfa),
                  _PaySplit('Carte', summary.cardFcfa),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Encaissements',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (sales.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Aucun encaissement sur cette période.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...sales.map(
              (sale) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: sale.isRewardUsed
                          ? AppColors.successSoft
                          : AppColors.surfaceWarm,
                      foregroundColor: sale.isRewardUsed
                          ? AppColors.success
                          : AppColors.textPrimary,
                      child: Icon(
                        sale.isRewardUsed
                            ? Icons.card_giftcard_rounded
                            : Icons.payments_outlined,
                        size: 19,
                      ),
                    ),
                    title: Text(
                      sale.serviceName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${sale.clientLabel}'
                      '${sale.familyMemberName != null ? ' (${sale.familyMemberName})' : ''}'
                      ' • ${sale.paymentMethod.label} • ${formatDateTimeShort(sale.createdAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Text(
                      formatFcfa(sale.amountFcfa),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.success,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Dépenses',
            style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (expenses.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Aucune dépense enregistrée sur cette période.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...expenses.map(
              (exp) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.dangerSoft,
                      foregroundColor: AppColors.danger,
                      child: Icon(Icons.trending_down_rounded, size: 19),
                    ),
                    title: Text(
                      exp.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${exp.category} • ${formatDateTimeShort(exp.createdAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '-${formatFcfa(exp.amountFcfa)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () =>
                              widget.controller.deleteExpense(exp.id),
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

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard(this.label, this.value, this.icon);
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
            Icon(icon, color: AppColors.textSecondary, size: 20),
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
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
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

class _PaySplit extends StatelessWidget {
  const _PaySplit(this.label, this.amount);
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          formatFcfa(amount),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
