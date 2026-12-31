import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/brand_helpers.dart';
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
  bool _onlyInactive = false;
  bool _onlyRewardsReady = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAppointmentsSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final serviceCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '14:00');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            final salon = widget.controller.activeSalon;
            final list = salon.appointments;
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
                      'Agenda & Rendez-vous',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Prénom du client',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: timeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Heure',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: serviceCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Prestation',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'WhatsApp (opt.)',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) return;
                        widget.controller.addAppointment(
                          clientName: nameCtrl.text,
                          phone: phoneCtrl.text,
                          serviceName: serviceCtrl.text,
                          timeLabel: timeCtrl.text,
                        );
                        nameCtrl.clear();
                        phoneCtrl.clear();
                        serviceCtrl.clear();
                        setModalState(() {});
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Ajouter ce rendez-vous'),
                    ),
                    const SizedBox(height: 14),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Aucun rendez-vous enregistré pour le moment.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    else
                      ...list.map(
                        (rdv) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: rdv.isDone,
                            onChanged: (_) {
                              widget.controller.toggleAppointmentDone(rdv.id);
                              setModalState(() {});
                            },
                          ),
                          title: Text(
                            '${rdv.timeLabel} • ${rdv.clientName}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: rdv.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(rdv.serviceName),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (rdv.phone.isNotEmpty)
                                IconButton(
                                  tooltip: 'Confirmer sur WhatsApp',
                                  icon: const Icon(
                                    Icons.chat_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () => openSupportWhatsApp(
                                    phoneRaw: rdv.phone,
                                    message:
                                        'Bonjour ${rdv.clientName}, votre rendez-vous chez ${salon.name} (${rdv.serviceName}) est confirmé pour ${rdv.timeLabel}. À bientôt !',
                                  ),
                                ),
                              IconButton(
                                tooltip: 'Supprimer',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                ),
                                onPressed: () {
                                  widget.controller.deleteAppointment(rdv.id);
                                  setModalState(() {});
                                },
                              ),
                            ],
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
    phoneCtrl.dispose();
    serviceCtrl.dispose();
    timeCtrl.dispose();
  }

  Future<void> _showPassCodeLookupSheet(BuildContext context) async {
    final codeCtrl = TextEditingController();
    final salon = widget.controller.activeSalon;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            final q = codeCtrl.text.trim().toLowerCase();
            final matches = q.isEmpty
                ? const <ClientProfile>[]
                : salon.clients.where((c) {
                    return c.memberCode.toLowerCase().contains(q) ||
                        c.name.toLowerCase().contains(q) ||
                        c.phoneFull.contains(q) ||
                        c.phoneLast4.contains(q);
                  }).toList();
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Recherche rapide Pass VIP',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Saisissez le code affiché sur le téléphone du client (ex. SL-101) ou son téléphone.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Code Pass VIP / Prénom / Tél.',
                      prefixIcon: Icon(Icons.qr_code_scanner_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (q.isNotEmpty && matches.isEmpty) ...[
                    const Text(
                      'Aucun client trouvé avec ce code.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        _showNewClientSheet(context);
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Créer ce nouveau client'),
                    ),
                  ] else
                    ...matches.take(5).map(
                          (client) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              child: Text(
                                client.name.isEmpty
                                    ? '?'
                                    : client.name[0].toUpperCase(),
                              ),
                            ),
                            title: Text(
                              client.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${client.memberCode} • ${client.pointsBalance} pts',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(sheetCtx).pop();
                              _searchCtrl.text = client.memberCode;
                              setState(() {
                                _query = client.memberCode;
                                _onlyInactive = false;
                                _onlyRewardsReady = false;
                              });
                            },
                          ),
                        ),
                ],
              ),
            );
          },
        );
      },
    );
    codeCtrl.dispose();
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

  Future<ServiceItem?> _showQuickAddServiceDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: '30');
    String? error;

    final created = await showDialog<ServiceItem>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Ajouter une prestation',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nom de la prestation *',
                      hintText: 'Ex. Tresse, Coupe VIP, Soin...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Prix (FCFA) *',
                            hintText: 'Ex. 3000',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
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
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      error!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final price = int.tryParse(priceCtrl.text.trim());
                    final duration =
                        int.tryParse(durationCtrl.text.trim()) ?? 30;
                    if (name.isEmpty) {
                      setDialogState(
                        () => error = 'Entrez le nom de la prestation.',
                      );
                      return;
                    }
                    if (price == null || price < 0) {
                      setDialogState(
                        () => error = 'Entrez un prix valide en FCFA.',
                      );
                      return;
                    }
                    widget.controller.upsertService(
                      name: name,
                      priceFcfa: price,
                      durationMinutes: duration,
                    );
                    final added = widget.controller.activeSalon.services.last;
                    Navigator.of(dialogContext).pop(added);
                  },
                  child: const Text('Ajouter'),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    priceCtrl.dispose();
    durationCtrl.dispose();
    return created;
  }

  Future<void> _showNewClientSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final nickCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final parrainSearchCtrl = TextEditingController();
    String? referrerId;
    String parrainQuery = '';

    final salon = widget.controller.activeSalon;
    final clients = salon.clients;
    final rules = salon.rules;
    var services = List<ServiceItem>.from(salon.services);
    var recordFirstVisitNow = services.isNotEmpty;
    ServiceItem? firstService = services.isNotEmpty ? services.first : null;
    final amountCtrl = TextEditingController(
      text: firstService != null ? '${firstService.priceFcfa}' : '0',
    );
    final activePayments = salon.paymentSettings.activeMethods;
    var payment = activePayments.first;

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
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWarm,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.group_add_outlined,
                                size: 18,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Filleul de quelqu’un ? (optionnel)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (clients.isEmpty)
                            const Text(
                              'Aucun autre client enregistré pour l’instant. Dès que vous aurez un 1er client, vous pourrez le choisir comme parrain ici.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.35,
                              ),
                            )
                          else ...[
                            TextField(
                              controller: parrainSearchCtrl,
                              onChanged: (v) =>
                                  setModalState(() => parrainQuery = v.trim().toLowerCase()),
                              decoration: InputDecoration(
                                labelText: 'Rechercher le parrain (prénom ou code)',
                                prefixIcon: const Icon(Icons.search_rounded, size: 19),
                                filled: true,
                                fillColor: AppColors.surface,
                                suffixIcon: parrainQuery.isEmpty
                                    ? null
                                    : IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 18),
                                        onPressed: () {
                                          parrainSearchCtrl.clear();
                                          setModalState(() => parrainQuery = '');
                                        },
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (_) {
                                final matches = clients
                                    .where((c) {
                                      if (parrainQuery.isEmpty) return true;
                                      return c.name
                                              .toLowerCase()
                                              .contains(parrainQuery) ||
                                          c.memberCode
                                              .toLowerCase()
                                              .contains(parrainQuery);
                                    })
                                    .take(6)
                                    .toList();
                                if (matches.isEmpty) {
                                  return const Text(
                                    'Aucun parrain trouvé.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  );
                                }
                                return Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Aucun'),
                                      selected: referrerId == null,
                                      onSelected: (_) =>
                                          setModalState(() => referrerId = null),
                                    ),
                                    ...matches.map(
                                      (c) => ChoiceChip(
                                        label: Text('${c.name} (${c.memberCode})'),
                                        selected: referrerId == c.id,
                                        onSelected: (_) => setModalState(
                                          () => referrerId = c.id,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                          if (referrerId != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.successSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.card_giftcard_rounded,
                                    size: 16,
                                    color: AppColors.success,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Bonus parrainage : +${rules.referralBonusReferrer} pts pour le parrain • +${rules.referralBonusNewClient} pts pour ce filleul.',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Encaisser sa 1ère visite maintenant',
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
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Prestation',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final added =
                                await _showQuickAddServiceDialog(context);
                            if (added != null) {
                              setModalState(() {
                                services = List<ServiceItem>.from(
                                  widget.controller.activeSalon.services,
                                );
                                firstService = added;
                                amountCtrl.text = '${added.priceFcfa}';
                              });
                            }
                          },
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text('Ajouter une prestation'),
                        ),
                      ],
                    ),
                      if (services.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warningSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Aucune prestation enregistrée. Appuyez sur « Ajouter une prestation » ci-dessus pour fixer son prix en FCFA.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else ...[
                        DropdownButtonFormField<ServiceItem>(
                          initialValue: firstService,
                          decoration: const InputDecoration(
                            labelText: 'Prestation choisie',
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
                          children: activePayments.map((m) {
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
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (nameCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Veuillez entrer au moins le nom ou prénom du client.',
                                ),
                              ),
                            );
                            return;
                          }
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
                          recordFirstVisitNow && firstService != null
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
    parrainSearchCtrl.dispose();
    amountCtrl.dispose();
  }

  Future<void> _showQuickWalkInSheet(BuildContext context) async {
    var services = List<ServiceItem>.from(widget.controller.activeSalon.services);
    ServiceItem? selectedService = services.isNotEmpty ? services.first : null;
    final activePayments =
        widget.controller.activeSalon.paymentSettings.activeMethods;
    var payment = activePayments.first;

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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Prestation',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final added =
                              await _showQuickAddServiceDialog(context);
                          if (added != null) {
                            setModalState(() {
                              services = List<ServiceItem>.from(
                                widget.controller.activeSalon.services,
                              );
                              selectedService = added;
                            });
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Ajouter une prestation'),
                      ),
                    ],
                  ),
                  if (services.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Aucune prestation enregistrée. Appuyez sur « Ajouter une prestation » ci-dessus.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else ...[
                    DropdownButtonFormField<ServiceItem>(
                      initialValue: selectedService,
                      decoration: const InputDecoration(
                        labelText: 'Prestation choisie',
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
                      children: activePayments.map((m) {
                        return ChoiceChip(
                          label: Text(m.label),
                          selected: payment == m,
                          onSelected: (_) => setModalState(() => payment = m),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: selectedService == null
                          ? null
                          : () {
                              final service = selectedService!;
                              widget.controller.recordQuickWalkInSale(
                                service: service,
                                paymentMethod: payment,
                              );
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Encaissé : ${formatFcfa(service.priceFcfa)} (${payment.label})',
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(
                        selectedService == null
                            ? 'Encaisser'
                            : 'Encaisser ${formatFcfa(selectedService!.priceFcfa)}',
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
    var services = List<ServiceItem>.from(salon.services);
    final lastSale = widget.controller.lastSaleForClient(client.id);
    ServiceItem? selectedService = services.isNotEmpty ? services.first : null;
    if (lastSale != null && services.isNotEmpty) {
      for (final s in services) {
        if (lastSale.serviceName.startsWith(s.name)) {
          selectedService = s;
          break;
        }
      }
    }
    final usualAmount =
        lastSale?.amountFcfa ?? selectedService?.priceFcfa ?? 0;
    final amountCtrl = TextEditingController(text: '$usualAmount');
    var discountPercent = 0;
    final activePayments = salon.paymentSettings.activeMethods;
    var payment = activePayments.first;
    String? selectedFamilyId = preselectedFamilyMemberId;
    var selectedStaff =
        salon.staffMembers.isNotEmpty ? salon.staffMembers.first : '';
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
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Prestation',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final added =
                                await _showQuickAddServiceDialog(context);
                            if (added != null) {
                              setModalState(() {
                                services = List<ServiceItem>.from(
                                  widget.controller.activeSalon.services,
                                );
                                selectedService = added;
                                amountCtrl.text = '${added.priceFcfa}';
                              });
                            }
                          },
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text('Ajouter une prestation'),
                        ),
                      ],
                    ),
                    if (services.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Aucune prestation enregistrée. Appuyez sur « Ajouter une prestation » ci-dessus.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      DropdownButtonFormField<ServiceItem>(
                        initialValue: selectedService,
                        decoration: const InputDecoration(
                          labelText: 'Prestation choisie',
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
                              selectedService = v;
                              amountCtrl.text = '${v.priceFcfa}';
                            });
                          }
                        },
                      ),
                    if (!useFreeReward && selectedService != null) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: amountCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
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
                    if (!useFreeReward && selectedService != null) ...[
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
                        children: activePayments.map((m) {
                          return ChoiceChip(
                            label: Text(m.label),
                            selected: payment == m,
                            onSelected: (_) =>
                                setModalState(() => payment = m),
                          );
                        }).toList(),
                      ),
                    ],
                    if (salon.staffMembers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Coiffeur / Employé',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: salon.staffMembers.map((member) {
                          return ChoiceChip(
                            label: Text(member),
                            selected: selectedStaff == member,
                            onSelected: (_) =>
                                setModalState(() => selectedStaff = member),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: selectedService == null
                            ? null
                            : () {
                                final service = selectedService!;
                                final basePaid =
                                    int.tryParse(amountCtrl.text.trim()) ??
                                    service.priceFcfa;
                                final res = widget.controller.recordClientVisit(
                                  clientId: client.id,
                                  service: service,
                                  paymentMethod: payment,
                                  familyMemberId: selectedFamilyId,
                                  useFreeReward: useFreeReward,
                                  customAmountFcfa: basePaid,
                                  discountPercent:
                                      useFreeReward ? 0 : discountPercent,
                                  staffName: selectedStaff,
                                );
                                Navigator.of(context).pop();
                                final who =
                                    res.familyMemberName ?? res.clientName;
                                final msg = useFreeReward
                                    ? 'Prestation offerte validée pour $who !'
                                    : res.unlockedFreeService
                                    ? 'Félicitations $who ! +${res.pointsEarned} pts • 1 prestation GRATUITE débloquée !'
                                    : res.isFirstVisit
                                    ? 'Félicitations pour votre 1ère visite $who ! +${res.pointsEarned} pts.'
                                    : 'Visite enregistrée pour $who (+${res.pointsEarned} pts).';
                                final charged = useFreeReward
                                    ? 0
                                    : (basePaid *
                                              (100 - discountPercent) /
                                              100)
                                          .round();
                                final receiptMsg =
                                    'Merci $who pour votre visite chez ${salon.name} ! '
                                    'Prestation : ${service.name} '
                                    '(${useFreeReward ? 'Offert' : formatFcfa(charged)}). '
                                    'Points gagnés : +${res.pointsEarned} pts.';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    action: SnackBarAction(
                                      label: 'Reçu WA',
                                      onPressed: () => openSupportWhatsApp(
                                        message: receiptMsg,
                                        phoneRaw: client.phoneFull.isNotEmpty
                                            ? client.phoneFull
                                            : salon.managerPhone,
                                      ),
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.verified_rounded),
                        label: Text(
                          selectedService == null
                              ? 'Valider'
                              : useFreeReward
                              ? 'Valider (OFFERT)'
                              : 'Valider (+1 visite • ${formatFcfa(((int.tryParse(amountCtrl.text.trim()) ?? selectedService!.priceFcfa) * (100 - discountPercent) / 100).round())})',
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
                      '5 dernières visites',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Builder(
                      builder: (_) {
                        final recent = widget.controller
                            .recentSalesForClient(client.id, limit: 5);
                        if (recent.isEmpty) {
                          return const Text(
                            'Aucune visite encaissée pour le moment.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          );
                        }
                        final now = DateTime.now();
                        return Column(
                          children: recent.map((sale) {
                            final isToday = sale.createdAt.year == now.year &&
                                sale.createdAt.month == now.month &&
                                sale.createdAt.day == now.day;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Card(
                                child: ListTile(
                                  dense: true,
                                  title: Text(
                                    sale.serviceName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${formatDateTimeShort(sale.createdAt)} • ${formatFcfa(sale.amountFcfa)}'
                                    '${sale.familyMemberName != null ? ' • ${sale.familyMemberName}' : ''}',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  trailing: isToday
                                      ? TextButton(
                                          onPressed: () async {
                                            final ok = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: const Text(
                                                  'Annuler cette saisie ?',
                                                ),
                                                content: Text(
                                                  'La visite « ${sale.serviceName} » (${formatFcfa(sale.amountFcfa)}) sera retirée de la caisse et les points seront ajustés.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.of(ctx)
                                                            .pop(false),
                                                    child: const Text('Non'),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () =>
                                                        Navigator.of(ctx)
                                                            .pop(true),
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          AppColors.danger,
                                                    ),
                                                    child:
                                                        const Text('Annuler'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (ok == true) {
                                              widget.controller
                                                  .cancelSaleToday(sale.id);
                                            }
                                          },
                                          child: const Text(
                                            'Annuler',
                                            style: TextStyle(
                                              color: AppColors.danger,
                                              fontSize: 12,
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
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
                              final inactive = widget.controller
                                  .isClientInactive(client);
                              final msg = inactive
                                  ? 'Bonjour ${client.name}, vous nous manquez chez ${salon.name} ! Revenez profiter de vos ${client.pointsBalance} pts fidélité (code ${client.memberCode}).'
                                  : 'Félicitations ${client.name} ! Chez ${salon.name}, vous avez ${client.pointsBalance} pts et ${client.freeRewardsReady} prestation(s) offerte(s). Code membre : ${client.memberCode}.';
                              await Clipboard.setData(ClipboardData(text: msg));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      inactive
                                          ? 'Message de relance WhatsApp copié !'
                                          : 'Message WhatsApp copié — collez-le dans la conversation du client !',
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
    final inactiveCount = widget.controller.inactiveClientsCount();
    final rewardsReadyCount =
        salon.clients.where((c) => c.freeRewardsReady > 0).length;
    final rawClients = widget.controller.searchClients(_query);
    final clients = _onlyRewardsReady
        ? rawClients.where((c) => c.freeRewardsReady > 0).toList()
        : (_onlyInactive
            ? rawClients
                .where((c) => widget.controller.isClientInactive(c))
                .toList()
            : rawClients);
    final brandColor = Color(salon.brandColorValue);

    return Scaffold(
      appBar: AppBar(
        title: Text(salon.name),
        actions: [
          IconButton(
            onPressed: () => _showAppointmentsSheet(context),
            icon: const Icon(Icons.event_note_outlined),
            tooltip: 'Agenda & Rendez-vous',
          ),
          IconButton(
            onPressed: () => _showPassCodeLookupSheet(context),
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Rechercher un code Pass VIP (SL-...)',
          ),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Rechercher prénom ou tél.',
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
          if (salon.clients.isNotEmpty &&
              (rewardsReadyCount > 0 || inactiveCount > 0))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 18,
                      color: brandColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        rewardsReadyCount > 0
                            ? '$rewardsReadyCount client(s) avec un cadeau prêt'
                            : '$inactiveCount client(s) à relancer (+30 jours)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        if (rewardsReadyCount > 0) {
                          _onlyRewardsReady = true;
                          _onlyInactive = false;
                        } else {
                          _onlyInactive = true;
                          _onlyRewardsReady = false;
                        }
                      }),
                      child: const Text('Voir'),
                    ),
                  ],
                ),
              ),
            ),
          if (salon.clients.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text('Tous (${salon.clients.length})'),
                    selected: !_onlyInactive && !_onlyRewardsReady,
                    onSelected: (_) => setState(() {
                      _onlyInactive = false;
                      _onlyRewardsReady = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Cadeau prêt ($rewardsReadyCount)'),
                    selected: _onlyRewardsReady,
                    onSelected: (_) => setState(() {
                      _onlyRewardsReady = true;
                      _onlyInactive = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('À relancer +30j ($inactiveCount)'),
                    selected: _onlyInactive,
                    onSelected: (_) => setState(() {
                      _onlyInactive = true;
                      _onlyRewardsReady = false;
                    }),
                  ),
                ],
              ),
            ),
          Expanded(
            child: clients.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: brandColor.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.group_add_rounded,
                                  size: 32,
                                  color: brandColor,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _query.isEmpty
                                    ? 'Lancez votre fidélité !'
                                    : 'Aucun résultat pour « $_query »',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _query.isEmpty
                                    ? 'Ajoutez votre 1er client en 2 secondes (même sans téléphone) ou montrez le QR code du salon.'
                                    : 'Vérifiez l’orthographe ou ajoutez directement ce client.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () => _showNewClientSheet(context),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Ajouter un client'),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showSalonQrSheet(context),
                                  icon: const Icon(Icons.qr_code_2_rounded),
                                  label: const Text('Afficher le QR Code'),
                                ),
                              ),
                            ],
                          ),
                        ),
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
