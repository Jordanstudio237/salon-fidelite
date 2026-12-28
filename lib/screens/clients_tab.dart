import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/qr_code_widget.dart';

class ClientsTab extends StatefulWidget {
  const ClientsTab({super.key, required this.controller});

  final AppController controller;

  @override
  State<ClientsTab> createState() => _ClientsTabState();
}

class _ClientsTabState extends State<ClientsTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showSalonQrSheet(BuildContext context) async {
    final salon = widget.controller.activeSalon;
    final qrUrl = widget.controller.buildActiveSalonQrUrl();
    final brandColor = Color(salon.brandColorValue);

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
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'QR Code d’accueil du salon',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Le client scanne ce code avec son téléphone pour recevoir automatiquement son message de bienvenue et sa carte fidélité (zéro appli à installer).',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              QrCodeWidget(data: qrUrl, size: 200, color: brandColor),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  qrUrl,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: qrUrl));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lien du QR Code copié !'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copier le lien'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Fermer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showNewClientSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final nickCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String? referrerId;

    final salon = widget.controller.activeSalon;
    final clients = salon.clients;
    final rules = salon.rules;
    final services = salon.services;
    var recordFirstVisitNow = services.isNotEmpty;
    ServiceItem? firstService = services.isNotEmpty ? services.first : null;
    final amountCtrl = TextEditingController(
      text: firstService != null ? '${firstService.priceFcfa}' : '0',
    );
    var payment = PaymentMethod.especes;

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
                    const Text(
                      'Nouveau client fidèle',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Même sans téléphone : entrez simplement son prénom (et le numéro s’il en a un).',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nom / Prénom *',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nickCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Surnom / Indice',
                              hintText: 'Ex. quartier',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Tél. (optionnel)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Préférence coupe / soin (optionnel)',
                      ),
                    ),
                    if (services.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Encaisser sa 1re visite maintenant',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        value: recordFirstVisitNow,
                        onChanged: (v) =>
                            setModalState(() => recordFirstVisitNow = v),
                      ),
                      if (recordFirstVisitNow) ...[
                        DropdownButtonFormField<ServiceItem>(
                          initialValue: firstService,
                          decoration: const InputDecoration(
                            labelText: 'Prestation',
                          ),
                          items: services
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    '${s.name} • ${formatFcfa(s.priceFcfa)}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() {
                                firstService = v;
                                amountCtrl.text = '${v.priceFcfa}';
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: amountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Montant payé (FCFA)',
                            prefixIcon: Icon(Icons.payments_outlined),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: PaymentMethod.values.map((m) {
                            return ChoiceChip(
                              label: Text(m.label),
                              selected: payment == m,
                              onSelected: (_) =>
                                  setModalState(() => payment = m),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                    if (clients.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: referrerId,
                        decoration: InputDecoration(
                          labelText:
                              'Amené par (parrainage +${rules.referralBonusReferrer} / +${rules.referralBonusNewClient} pts)',
                          prefixIcon: const Icon(Icons.group_add_outlined),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Aucun parrain'),
                          ),
                          ...clients.map(
                            (c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(
                                '${c.name} (${c.memberCode})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) => setModalState(() => referrerId = v),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (nameCtrl.text.trim().isEmpty) return;
                          final created = widget.controller.addClient(
                            name: nameCtrl.text,
                            nickname: nickCtrl.text,
                            phone: phoneCtrl.text,
                            note: noteCtrl.text,
                            referredByClientId: referrerId,
                          );
                          if (recordFirstVisitNow && firstService != null) {
                            final paid =
                                int.tryParse(amountCtrl.text.trim()) ??
                                firstService!.priceFcfa;
                            widget.controller.recordClientVisit(
                              clientId: created.id,
                              service: firstService!,
                              paymentMethod: payment,
                              customAmountFcfa: paid,
                            );
                          }
                          Navigator.of(context).pop();
                          final referralMsg = referrerId != null
                              ? ' Parrainage appliqué (+${rules.referralBonusReferrer} / +${rules.referralBonusNewClient} pts) !'
                              : '';
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Félicitations ${created.name} (${created.memberCode}) ! Bienvenue au salon.$referralMsg',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: Text(
                          recordFirstVisitNow
                              ? 'Enregistrer client & encaisser'
                              : 'Créer la fiche',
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
    nickCtrl.dispose();
    phoneCtrl.dispose();
    noteCtrl.dispose();
    amountCtrl.dispose();
  }

  Future<void> _showQuickWalkInSheet(BuildContext context) async {
    final services = widget.controller.activeSalon.services;
    if (services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez d’abord une prestation dans Tarifs.')),
      );
      return;
    }

    var selectedService = services.first;
    var payment = PaymentMethod.especes;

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
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Passage rapide (sans compte)',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Encaissez directement dans la caisse FCFA pour un client pressé.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<ServiceItem>(
                    initialValue: selectedService,
                    decoration: const InputDecoration(labelText: 'Prestation'),
                    items: services
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(
                              '${s.name} • ${formatFcfa(s.priceFcfa)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedService = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Mode de paiement',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: PaymentMethod.values.map((m) {
                      return ChoiceChip(
                        label: Text(m.label),
                        selected: payment == m,
                        onSelected: (_) => setModalState(() => payment = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        widget.controller.recordQuickWalkInSale(
                          service: selectedService,
                          paymentMethod: payment,
                        );
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Encaissé : ${formatFcfa(selectedService.priceFcfa)} (${payment.label})',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(
                        'Encaisser ${formatFcfa(selectedService.priceFcfa)}',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showRecordVisitSheet(
    BuildContext context,
    ClientProfile client, {
    String? preselectedFamilyMemberId,
  }) async {
    final salon = widget.controller.activeSalon;
    if (salon.services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajoutez d’abord une prestation dans Tarifs.'),
        ),
      );
      return;
    }

    final lastSale = widget.controller.lastSaleForClient(client.id);
    var selectedService = salon.services.first;
    if (lastSale != null) {
      for (final s in salon.services) {
        if (lastSale.serviceName.startsWith(s.name)) {
          selectedService = s;
          break;
        }
      }
    }
    final usualAmount = lastSale?.amountFcfa ?? selectedService.priceFcfa;
    final amountCtrl = TextEditingController(text: '$usualAmount');
    var discountPercent = 0;
    var payment = PaymentMethod.especes;
    String? selectedFamilyId = preselectedFamilyMemberId;
    var useFreeReward = false;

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
            final targetMember = selectedFamilyId == null
                ? null
                : client.familyMembers.firstWhere(
                    (m) => m.id == selectedFamilyId,
                  );
            final availableRewards =
                targetMember != null && !salon.rules.familySharedPoints
                ? targetMember.freeRewardsReady
                : client.freeRewardsReady;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Valider une visite • ${client.name}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.controller.loyaltyStatusLabel(client),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (client.familyMembers.isNotEmpty) ...[
                      const Text(
                        'Pour qui ?',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('${client.name.split(' ').first} (lui/elle)'),
                            selected: selectedFamilyId == null,
                            onSelected: (_) {
                              setModalState(() {
                                selectedFamilyId = null;
                                useFreeReward = false;
                              });
                            },
                          ),
                          ...client.familyMembers.map(
                            (m) => ChoiceChip(
                              label: Text('${m.name} (${m.relation})'),
                              selected: selectedFamilyId == m.id,
                              onSelected: (_) {
                                setModalState(() {
                                  selectedFamilyId = m.id;
                                  useFreeReward = false;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    DropdownButtonFormField<ServiceItem>(
                      initialValue: selectedService,
                      decoration: const InputDecoration(labelText: 'Prestation'),
                      items: salon.services
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                '${s.name} • ${formatFcfa(s.priceFcfa)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() {
                            selectedService = v;
                            amountCtrl.text = '${v.priceFcfa}';
                          });
                        }
                      },
                    ),
                    if (!useFreeReward) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: amountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: lastSale != null
                              ? 'Montant payé (habitude : ${formatFcfa(lastSale.amountFcfa)})'
                              : 'Montant payé (FCFA)',
                          prefixIcon: const Icon(Icons.payments_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Remise fidélité (optionnel)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [0, 25, 50].map((pct) {
                          return ChoiceChip(
                            label: Text(pct == 0 ? 'Normal' : '-$pct%'),
                            selected: discountPercent == pct,
                            onSelected: (_) =>
                                setModalState(() => discountPercent = pct),
                          );
                        }).toList(),
                      ),
                    ],
                    if (availableRewards > 0) ...[
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Utiliser 1 prestation offerte ($availableRewards dispo)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                        subtitle: const Text('Montant facturé : 0 FCFA'),
                        value: useFreeReward,
                        onChanged: (v) =>
                            setModalState(() => useFreeReward = v),
                      ),
                    ],
                    if (!useFreeReward) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Mode de paiement',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: PaymentMethod.values.map((m) {
                          return ChoiceChip(
                            label: Text(m.label),
                            selected: payment == m,
                            onSelected: (_) =>
                                setModalState(() => payment = m),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final basePaid =
                              int.tryParse(amountCtrl.text.trim()) ??
                              selectedService.priceFcfa;
                          final res = widget.controller.recordClientVisit(
                            clientId: client.id,
                            service: selectedService,
                            paymentMethod: payment,
                            familyMemberId: selectedFamilyId,
                            useFreeReward: useFreeReward,
                            customAmountFcfa: basePaid,
                            discountPercent: useFreeReward ? 0 : discountPercent,
                          );
                          Navigator.of(context).pop();
                          final who = res.familyMemberName ?? res.clientName;
                          final msg = useFreeReward
                              ? 'Prestation offerte validée pour $who !'
                              : res.unlockedFreeService
                              ? 'Félicitations $who ! +${res.pointsEarned} pts • 1 prestation GRATUITE débloquée !'
                              : res.isFirstVisit
                              ? 'Félicitations pour votre 1re visite $who ! +${res.pointsEarned} pts.'
                              : 'Visite enregistrée pour $who (+${res.pointsEarned} pts).';
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(msg)));
                        },
                        icon: const Icon(Icons.verified_rounded),
                        label: Text(
                          useFreeReward
                              ? 'Valider (OFFERT)'
                              : 'Valider (+1 visite • ${formatFcfa(((int.tryParse(amountCtrl.text.trim()) ?? selectedService.priceFcfa) * (100 - discountPercent) / 100).round())})',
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
    amountCtrl.dispose();
  }

  Future<void> _showClientDetails(
    BuildContext context,
    ClientProfile initialClient,
  ) async {
    final brandColor = Color(widget.controller.activeSalon.brandColorValue);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final salon = widget.controller.activeSalon;
            final rules = salon.rules;
            final client = salon.clients.firstWhere(
              (c) => c.id == initialClient.id,
              orElse: () => initialClient,
            );
            final canConvertPoints =
                rules.mode != LoyaltyMode.visitsOnly &&
                client.pointsBalance >= rules.pointsRewardThreshold;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: brandColor.withValues(alpha: 0.14),
                          foregroundColor: brandColor,
                          child: Text(
                            client.name.isEmpty
                                ? '?'
                                : client.name[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.name,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Code ${client.memberCode}'
                                '${client.phoneLast4.isNotEmpty ? ' • •••• ${client.phoneLast4}' : ''}',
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
                    if (client.note.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWarm,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Mémo : ${client.note}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoBox(
                            'Points',
                            '${client.pointsBalance} pts',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _InfoBox(
                            'Visites',
                            '${client.cycleVisits}/${rules.visitsForFreeService}',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _InfoBox(
                            'Offerts',
                            '${client.freeRewardsReady}',
                          ),
                        ),
                      ],
                    ),
                    if (canConvertPoints) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            widget.controller.redeemPointsForReward(client.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Points convertis en 1 prestation offerte !',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.card_giftcard_rounded),
                          label: Text(
                            'Convertir ${rules.pointsRewardThreshold} pts → 1 prestation offerte',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Famille / Enfants rattachés',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              _showAddFamilyDialog(context, client.id),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Ajouter'),
                        ),
                      ],
                    ),
                    if (client.familyMembers.isEmpty)
                      const Text(
                        'Aucun enfant ou proche rattaché.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      )
                    else
                      ...client.familyMembers.map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Card(
                            child: ListTile(
                              dense: true,
                              leading: const Icon(Icons.child_care_rounded),
                              title: Text(
                                '${m.name} (${m.relation})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                salon.rules.familySharedPoints
                                    ? '${m.visitsCount} visite(s) • points communs'
                                    : '${m.visitsCount} visite(s) • ${m.pointsBalance} pts',
                              ),
                              trailing: TextButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  _showRecordVisitSheet(
                                    context,
                                    client,
                                    preselectedFamilyMemberId: m.id,
                                  );
                                },
                                child: const Text('+1'),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'QR Code membre (optionnel)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: QrCodeWidget(
                        data: '${salon.id}:${client.memberCode}',
                        size: 136,
                        color: brandColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final msg =
                                  'Félicitations ${client.name} ! Chez ${salon.name}, vous avez ${client.pointsBalance} pts et ${client.freeRewardsReady} prestation(s) offerte(s). Code membre : ${client.memberCode}.';
                              await Clipboard.setData(ClipboardData(text: msg));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Message WhatsApp copié — collez-le dans la conversation du client !',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.chat_outlined, size: 18),
                            label: const Text('Msg WhatsApp'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              _showRecordVisitSheet(context, client);
                            },
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('+1 Visite'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAddFamilyDialog(
    BuildContext context,
    String parentClientId,
  ) async {
    final nameCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Enfant');

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un enfant / proche'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Prénom'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: relCtrl,
              decoration: const InputDecoration(
                labelText: 'Lien (Fils, Fille, Conjoint...)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              widget.controller.addFamilyMember(
                parentClientId: parentClientId,
                name: nameCtrl.text,
                relation: relCtrl.text,
              );
              Navigator.of(context).pop();
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    relCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final salon = widget.controller.activeSalon;
    final rules = salon.rules;
    final clients = widget.controller.searchClients(_query);
    final brandColor = Color(salon.brandColorValue);

    return Scaffold(
      appBar: AppBar(
        title: Text(salon.name),
        actions: [
          IconButton(
            onPressed: () => _showSalonQrSheet(context),
            icon: const Icon(Icons.qr_code_2_rounded),
            tooltip: 'QR Code client du salon',
          ),
          if (widget.controller.db.salons.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: () => _showQuickWalkInSheet(context),
                icon: const Icon(Icons.flash_on_rounded, size: 18),
                label: const Text('Passage'),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNewClientSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouveau client'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Tapez la 1re lettre du prénom ou numéro...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: clients.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Aucun client trouvé. Créez une fiche en 2 secondes ou utilisez « Passage ».',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    itemCount: clients.length,
                    itemBuilder: (context, index) {
                      final client = clients[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _showClientDetails(context, client),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 23,
                                    backgroundColor:
                                        brandColor.withValues(alpha: 0.12),
                                    foregroundColor: brandColor,
                                    child: Text(
                                      client.name.isEmpty
                                          ? '?'
                                          : client.name[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                client.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            if (client.freeRewardsReady >
                                                0) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.successSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  '${client.freeRewardsReady} offert',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          [
                                            client.memberCode,
                                            if (client.nickname.isNotEmpty)
                                              client.nickname,
                                            if (client.phoneLast4.isNotEmpty)
                                              '••${client.phoneLast4}',
                                            if (client.familyMembers.isNotEmpty)
                                              '${client.familyMembers.length} enfant(s)',
                                          ].join(' • '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          widget.controller
                                              .loyaltyStatusLabel(client),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: client.freeRewardsReady > 0
                                                ? AppColors.success
                                                : brandColor,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            if (rules.mode !=
                                                LoyaltyMode.visitsOnly)
                                              Text(
                                                '${client.pointsBalance} pts',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: brandColor,
                                                ),
                                              ),
                                            if (rules.mode !=
                                                LoyaltyMode.pointsOnly)
                                              Text(
                                                '${client.cycleVisits}/${rules.visitsForFreeService} visites',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            if (widget.controller
                                                    .usualAmountForClient(
                                                      client.id,
                                                    ) !=
                                                null)
                                              Text(
                                                'Hab. ${formatFcfa(widget.controller.usualAmountForClient(client.id)!)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: () =>
                                        _showRecordVisitSheet(context, client),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text('+1'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
