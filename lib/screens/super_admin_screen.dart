import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/app_update_service.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/password_strength_indicator.dart';
import '../widgets/salon_logo_badge.dart';

class SuperAdminScreen extends StatefulWidget {
  const SuperAdminScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SuperAdminScreen> createState() => _SuperAdminScreenState();
}

enum _SalonFilter {
  all('Tous'),
  active('Actifs'),
  trial('Essai'),
  expiring('Expirent'),
  locked('Bloqués'),
  trash('Corbeille');

  const _SalonFilter(this.label);
  final String label;
}

class _SuperAdminScreenState extends State<SuperAdminScreen> {
  int _tab = 0; // 0 = Vue globale, 1 = Salons, 2 = Pubs & Support
  _SalonFilter _filter = _SalonFilter.all;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showResetManagerPasswordDialog(
    BuildContext context,
    SalonTenant salon,
  ) async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Nouveau MDP • ${salon.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Utile si le gérant a oublié son mot de passe. Vous pourrez lui communiquer le nouveau sur WhatsApp.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nouveau mot de passe (min. 6 car.)',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                PasswordStrengthIndicator(password: passCtrl.text),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Confirmer le mot de passe',
                    prefixIcon: Icon(Icons.lock_person_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                final p = passCtrl.text.trim();
                if (p.length < 6) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Minimum 6 caractères requis.'),
                    ),
                  );
                  return;
                }
                if (p != confirmCtrl.text.trim()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Les deux mots de passe ne correspondent pas.',
                      ),
                    ),
                  );
                  return;
                }
                widget.controller.resetManagerPassword(
                  salonId: salon.id,
                  newPassword: p,
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Mot de passe de ${salon.name} mis à jour !',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    passCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _showPricingEditor(BuildContext context) async {
    final db = widget.controller.db;
    final stdCtrl = TextEditingController(
      text: '${db.standardMonthlyPriceFcfa}',
    );
    final proCtrl = TextEditingController(text: '${db.proMonthlyPriceFcfa}');
    final trialCtrl = TextEditingController(text: '${db.trialDurationDays}');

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
                const Row(
                  children: [
                    Icon(Icons.sell_rounded),
                    SizedBox(width: 8),
                    Text(
                      'Définir les prix d’abonnement',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ces tarifs s’appliquent immédiatement à l’écran de renouvellement et au calcul de vos revenus mensuels (MRR).',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: stdCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Abonnement Standard (FCFA / mois)',
                    prefixIcon: Icon(Icons.star_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: proCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Abonnement Pro (FCFA / mois)',
                    prefixIcon: Icon(Icons.workspace_premium_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: trialCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Durée de l’essai gratuit (jours)',
                    prefixIcon: Icon(Icons.timer_outlined),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final std =
                          int.tryParse(stdCtrl.text.trim()) ??
                          db.standardMonthlyPriceFcfa;
                      final pro =
                          int.tryParse(proCtrl.text.trim()) ??
                          db.proMonthlyPriceFcfa;
                      final trial =
                          int.tryParse(trialCtrl.text.trim()) ??
                          db.trialDurationDays;
                      widget.controller.updateSubscriptionPricing(
                        standardMonthlyPriceFcfa: std,
                        proMonthlyPriceFcfa: pro,
                        trialDurationDays: trial,
                      );
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Tarifs SaaS mis à jour !'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Enregistrer les tarifs'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    stdCtrl.dispose();
    proCtrl.dispose();
    trialCtrl.dispose();
  }

  Future<void> _showPlanSheet(
    BuildContext context,
    SalonTenant salon,
  ) async {
    var selectedPlan = salon.plan;
    var isActive = salon.isActive;
    final noteCtrl = TextEditingController(text: salon.adminNote);
    var extraDays = 0;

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
                          logoKey: salon.logoKey,
                          logoBase64: salon.logoBase64,
                          color: Color(salon.brandColorValue),
                          size: 42,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                salon.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Expire le ${formatShortDate(salon.subscriptionExpiresAt)} (${salon.daysUntilExpiry} j)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Formule d’abonnement',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: SubscriptionPlan.values.map((p) {
                        final price = widget.controller.db.priceForPlan(p);
                        return ChoiceChip(
                          label: Text(
                            '${p.label}${price > 0 ? ' (${formatFcfa(price)})' : ''}',
                          ),
                          selected: selectedPlan == p,
                          onSelected: (_) =>
                              setModalState(() => selectedPlan = p),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Prolonger la durée',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [0, 30, 90, 365].map((days) {
                        final label = days == 0
                            ? 'Inchangée'
                            : (days == 365 ? '+1 an' : '+$days j');
                        return ChoiceChip(
                          label: Text(label),
                          selected: extraDays == days,
                          onSelected: (_) =>
                              setModalState(() => extraDays = days),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Accès salon actif'),
                      subtitle: const Text(
                        'Désactivez pour suspendre le salon immédiatement.',
                      ),
                      value: isActive,
                      onChanged: (v) => setModalState(() => isActive = v),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Note interne / paiement',
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final now = DateTime.now();
                          final base = salon.subscriptionExpiresAt.isAfter(now)
                              ? salon.subscriptionExpiresAt
                              : now;
                          final nextExpiry = extraDays == 0
                              ? salon.subscriptionExpiresAt
                              : base.add(Duration(days: extraDays));
                          widget.controller.updateSalonSubscription(
                            salonId: salon.id,
                            plan: selectedPlan,
                            expiresAt: nextExpiry,
                            isActive: isActive,
                            adminNote: noteCtrl.text,
                          );
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Abonnement de ${salon.name} mis à jour.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Enregistrer l’abonnement'),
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

    noteCtrl.dispose();
  }

  Future<void> _showBannerEditor(
    BuildContext context, {
    PromoBanner? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final msgCtrl = TextEditingController(text: existing?.message ?? '');
    final ctaCtrl = TextEditingController(
      text: existing?.ctaLabel ?? 'Profiter via WhatsApp',
    );
    BusinessSector? targetSector = existing?.targetSector;
    var colorValue = existing?.accentColorValue ?? 0xFF1E5F4E;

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
                    Text(
                      existing == null
                          ? 'Nouvelle pub / annonce'
                          : 'Modifier la bannière',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Live banner preview
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Color(colorValue),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.campaign_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titleCtrl.text.trim().isEmpty
                                      ? 'Aperçu du titre'
                                      : titleCtrl.text.trim(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  msgCtrl.text.trim().isEmpty
                                      ? 'Votre message s’affichera ici chez les gérants.'
                                      : msgCtrl.text.trim(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Titre *',
                        hintText: 'Ex. Promo renouvellement annuel',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: msgCtrl,
                      maxLines: 2,
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Message affiché chez les gérants *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ctaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Texte du bouton',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<BusinessSector?>(
                      initialValue: targetSector,
                      decoration: const InputDecoration(
                        labelText: 'Cible (secteur)',
                      ),
                      items: [
                        const DropdownMenuItem<BusinessSector?>(
                          value: null,
                          child: Text('Tous les salons'),
                        ),
                        ...BusinessSector.values.map(
                          (s) => DropdownMenuItem<BusinessSector?>(
                            value: s,
                            child: Text(s.label),
                          ),
                        ),
                      ],
                      onChanged: (v) => setModalState(() => targetSector = v),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Couleur de la bannière',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: AppColors.presets.map((p) {
                        final selected = p.colorValue == colorValue;
                        return InkWell(
                          onTap: () =>
                              setModalState(() => colorValue = p.colorValue),
                          borderRadius: BorderRadius.circular(999),
                          child: CircleAvatar(
                            radius: selected ? 17 : 14,
                            backgroundColor: Color(p.colorValue),
                            child: selected
                                ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 15,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (titleCtrl.text.trim().isEmpty ||
                              msgCtrl.text.trim().isEmpty) {
                            return;
                          }
                          widget.controller.upsertPromoBanner(
                            existingId: existing?.id,
                            title: titleCtrl.text,
                            message: msgCtrl.text,
                            ctaLabel: ctaCtrl.text,
                            targetSector: targetSector,
                            accentColorValue: colorValue,
                          );
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.campaign_rounded),
                        label: const Text('Publier'),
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

    titleCtrl.dispose();
    msgCtrl.dispose();
    ctaCtrl.dispose();
  }

  Future<void> _showSupportPhoneDialog(BuildContext context) async {
    final phoneCtrl = TextEditingController(
      text: widget.controller.db.supportWhatsApp,
    );
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Numéro WhatsApp support'),
        content: TextField(
          controller: phoneCtrl,
          decoration: const InputDecoration(
            labelText: 'Ex. +237 699 00 00 00',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.controller.updateSupportWhatsApp(phoneCtrl.text);
              Navigator.of(context).pop();
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    phoneCtrl.dispose();
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final passCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer mot de passe'),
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
                widget.controller.changeSuperAdminPassword(passCtrl.text);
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

  List<SalonTenant> _filteredSalons(List<SalonTenant> salons) {
    final q = _searchQuery.trim().toLowerCase();
    return salons.where((s) {
      final matchesFilter = switch (_filter) {
        _SalonFilter.trash => s.isDeleted,
        _SalonFilter.all => !s.isDeleted,
        _SalonFilter.active =>
          !s.isDeleted && !s.isLocked && s.plan != SubscriptionPlan.trial,
        _SalonFilter.trial => !s.isDeleted && s.plan == SubscriptionPlan.trial,
        _SalonFilter.expiring =>
          !s.isDeleted &&
              s.subscriptionStatus == SubscriptionStatus.expiringSoon,
        _SalonFilter.locked => !s.isDeleted && s.isLocked,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return s.name.toLowerCase().contains(q) ||
          s.city.toLowerCase().contains(q) ||
          s.sector.label.toLowerCase().contains(q) ||
          s.managerPhone.contains(q);
    }).toList();
  }

  Future<bool> _confirmWithAdminCode(
    BuildContext context, {
    required String title,
    required String description,
    required String confirmLabel,
  }) async {
    final ctrl = TextEditingController();
    var errorText = '';
    final result = await showDialog<bool>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setModalState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(description, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                obscureText: true,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Code / mot de passe admin',
                  errorText: errorText.isEmpty ? null : errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
              ),
              onPressed: () {
                final hasHash =
                    widget.controller.db.superAdminPasswordHash.isNotEmpty;
                if (hasHash &&
                    !widget.controller.verifySuperAdminPassword(ctrl.text)) {
                  setModalState(() {
                    errorText = 'Code admin incorrect.';
                  });
                  return;
                }
                Navigator.of(dCtx).pop(true);
              },
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
    if (result == true && mounted) {
      _lastVerifiedAdminCode = ctrl.text.trim();
    }
    ctrl.dispose();
    return result == true;
  }

  String _lastVerifiedAdminCode = '';

  Future<void> _showPublishReleaseSheet(BuildContext context) async {
    final versionNameCtrl = TextEditingController(
      text: AppReleaseInfo.currentVersionName,
    );
    final versionCodeCtrl = TextEditingController(
      text: '${AppReleaseInfo.currentVersionCode + 1}',
    );
    final urlCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var isMandatory = false;
    var saving = false;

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
                      'Publier une mise à jour APK',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Permet de notifier tous les salons qu’une nouvelle version est disponible.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: versionNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Version (ex. 1.0.1)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: versionCodeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Build code (ex. 2)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: urlCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Lien HTTPS GitHub Release (.apk)',
                        hintText: 'https://github.com/.../releases/download/...',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Nouveautés (affiché aux salons)',
                      ),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Mise à jour obligatoire'),
                      value: isMandatory,
                      onChanged: (v) => setModalState(() => isMandatory = v),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              final code = int.tryParse(
                                    versionCodeCtrl.text.trim(),
                                  ) ??
                                  0;
                              final info = AppReleaseInfo(
                                latestVersionName: versionNameCtrl.text.trim(),
                                latestVersionCode: code,
                                downloadUrl: urlCtrl.text.trim(),
                                notes: notesCtrl.text.trim(),
                                isMandatory: isMandatory,
                              );
                              if (info.latestVersionName.isEmpty ||
                                  code <= 0 ||
                                  !info.hasSafeDownloadUrl) {
                                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Renseignez une version, un build code positif et un lien HTTPS valide.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              setModalState(() => saving = true);
                              final ok = await AppUpdateService.publishRelease(
                                info,
                              );
                              if (!sheetCtx.mounted) return;
                              setModalState(() => saving = false);
                              if (ok) {
                                Navigator.of(sheetCtx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Mise à jour v${info.latestVersionName} publiée !',
                                    ),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Publication impossible pour le moment. Vérifiez votre connexion administrateur.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        saving ? 'Publication...' : 'Publier la mise à jour',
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

    versionNameCtrl.dispose();
    versionCodeCtrl.dispose();
    urlCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final salons = controller.db.salons;

    final activeSalons = salons.where((s) => !s.isLocked).length;
    final trialSalons = salons
        .where((s) => s.plan == SubscriptionPlan.trial && !s.isLocked)
        .length;
    final expiringSalons = salons
        .where((s) => s.subscriptionStatus == SubscriptionStatus.expiringSoon)
        .toList();
    final lockedSalons = salons.where((s) => s.isLocked).toList();
    final totalClients = salons.fold<int>(
      0,
      (sum, s) => sum + s.clients.length,
    );
    final totalSalesCount = salons.fold<int>(
      0,
      (sum, s) => sum + s.sales.length,
    );
    final totalRevenue = salons.fold<int>(
      0,
      (sum, s) => sum + controller.totalRevenueForSalon(s),
    );
    final mrrFcfa = salons
        .where((s) => !s.isLocked)
        .fold<int>(0, (sum, s) => sum + controller.db.priceForPlan(s.plan));

    final sectorCounts = <BusinessSector, int>{};
    for (final s in salons) {
      sectorCounts[s.sector] = (sectorCounts[s.sector] ?? 0) + 1;
    }

    final filteredSalons = _filteredSalons(salons);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Super Admin • Jordan'),
            Text(
              'Pilotage SaaS multi-salons',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showChangePasswordDialog(context),
            icon: const Icon(Icons.key_rounded),
            tooltip: 'Mot de passe',
          ),
          IconButton(
            onPressed: controller.logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      floatingActionButton: _tab == 2
          ? FloatingActionButton.extended(
              onPressed: () => _showBannerEditor(context),
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Nouvelle pub'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.dashboard_outlined, size: 17),
                label: Text('Global'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.storefront_outlined, size: 17),
                label: Text('Salons'),
              ),
              ButtonSegment(
                value: 2,
                icon: Icon(Icons.campaign_outlined, size: 17),
                label: Text('Pubs'),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (set) => setState(() => _tab = set.first),
          ),
          const SizedBox(height: 14),
          if (_tab == 0) ...[
            // Executive Hero Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1F1A17), Color(0xFF3E3028)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'MRR estimé (abonnements actifs)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.trending_up_rounded,
                        color: Color(0xFFEAD7B7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${formatFcfa(mrrFcfa)} / mois',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          'Salons actifs',
                          '$activeSalons / ${salons.length}',
                        ),
                      ),
                      Expanded(
                        child: _HeroStat('En essai', '$trialSalons'),
                      ),
                      Expanded(
                        child: _HeroStat('Bloqués', '${lockedSalons.length}'),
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
                  child: _MetricTile(
                    label: 'Clients fidèles',
                    value: '$totalClients',
                    icon: Icons.people_outline_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'Passages suivis',
                    value: '$totalSalesCount',
                    icon: Icons.receipt_long_outlined,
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
            const SizedBox(height: 12),
            // Dynamic SaaS Subscription Pricing Card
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
                            'Tarifs de vos abonnements',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _showPricingEditor(context),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Modifier'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _SmallTag(
                            'Standard : ${formatFcfa(controller.db.standardMonthlyPriceFcfa)}/mois',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SmallTag(
                            'Pro : ${formatFcfa(controller.db.proMonthlyPriceFcfa)}/mois',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Essai gratuit offert à l’inscription : ${controller.db.trialDurationDays} jours',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // APK release publisher (updates Firestore app_config/release)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFF3ECE4),
                  child: Icon(
                    Icons.system_update_rounded,
                    color: AppColors.textPrimary,
                  ),
                ),
                title: const Text(
                  'Publier une mise à jour APK',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
                subtitle: const Text(
                  'Version locale : v${AppReleaseInfo.currentVersionName} (build ${AppReleaseInfo.currentVersionCode})',
                  style: TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showPublishReleaseSheet(context),
              ),
            ),
            const SizedBox(height: 12),
            // Status breakdown bar
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Santé des abonnements',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 12,
                        child: Row(
                          children: [
                            if (salons.isEmpty)
                              const Expanded(
                                child: ColoredBox(color: AppColors.border),
                              )
                            else ...[
                              if (activeSalons - expiringSalons.length > 0)
                                Expanded(
                                  flex: activeSalons - expiringSalons.length,
                                  child: const ColoredBox(
                                    color: AppColors.success,
                                  ),
                                ),
                              if (expiringSalons.isNotEmpty)
                                Expanded(
                                  flex: expiringSalons.length,
                                  child: const ColoredBox(
                                    color: AppColors.warning,
                                  ),
                                ),
                              if (lockedSalons.isNotEmpty)
                                Expanded(
                                  flex: lockedSalons.length,
                                  child: const ColoredBox(
                                    color: AppColors.danger,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _LegendDot(
                          AppColors.success,
                          'Actifs (${activeSalons - expiringSalons.length})',
                        ),
                        _LegendDot(
                          AppColors.warning,
                          'Expirent bientôt (${expiringSalons.length})',
                        ),
                        _LegendDot(
                          AppColors.danger,
                          'Expirés / Suspendus (${lockedSalons.length})',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Sector breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Salons par secteur',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...sectorCounts.entries.map((entry) {
                      final ratio = salons.isEmpty
                          ? 0.0
                          : entry.value / salons.length;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  entry.key.label,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${entry.value}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 7,
                                backgroundColor: AppColors.surfaceWarm,
                                valueColor: const AlwaysStoppedAnimation(
                                  Color(0xFF2B211B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            if (expiringSalons.isNotEmpty || lockedSalons.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Actions prioritaires',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...[...lockedSalons, ...expiringSalons].map(
                (salon) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    color: salon.isLocked
                        ? AppColors.dangerSoft
                        : AppColors.warningSoft,
                    child: ListTile(
                      leading: Icon(
                        salon.isLocked
                            ? Icons.lock_clock_rounded
                            : Icons.warning_amber_rounded,
                        color: salon.isLocked
                            ? AppColors.danger
                            : AppColors.warning,
                      ),
                      title: Text(
                        salon.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: Text(
                        salon.isLocked
                            ? '${salon.subscriptionStatus.label} • Aucun accès gérant'
                            : 'Expire dans ${salon.daysUntilExpiry} jour(s)',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      trailing: FilledButton(
                        onPressed: () =>
                            controller.extendSalonSubscription(salon.id, 30),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                        ),
                        child: const Text('+30j'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ] else if (_tab == 1) ...[
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Rechercher salon, ville, secteur, téléphone...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _SalonFilter.values.map((f) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            if (filteredSalons.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Aucun salon ne correspond à ce filtre.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              ...filteredSalons.map((salon) {
                final status = salon.subscriptionStatus;
                final badgeBg = switch (status) {
                  SubscriptionStatus.active => AppColors.successSoft,
                  SubscriptionStatus.expiringSoon => AppColors.warningSoft,
                  SubscriptionStatus.expired ||
                  SubscriptionStatus.suspended => AppColors.dangerSoft,
                };
                final badgeFg = switch (status) {
                  SubscriptionStatus.active => AppColors.success,
                  SubscriptionStatus.expiringSoon => AppColors.warning,
                  SubscriptionStatus.expired ||
                  SubscriptionStatus.suspended => AppColors.danger,
                };
                final rev = controller.totalRevenueForSalon(salon);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SalonLogoBadge(
                                logoKey: salon.logoKey,
                                logoBase64: salon.logoBase64,
                                color: Color(salon.brandColorValue),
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
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${salon.sector.label} • ${salon.city}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '${salon.plan.label} • Exp. ${formatShortDate(salon.subscriptionExpiresAt)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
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
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  status.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: badgeFg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _SmallTag('${salon.clients.length} clients'),
                              _SmallTag(formatFcfa(rev)),
                              if (salon.lowStockCount > 0)
                                _SmallTag(
                                  '${salon.lowStockCount} stock bas',
                                  warn: true,
                                ),
                              if (salon.managerPhone.isNotEmpty)
                                _SmallTag(salon.managerPhone),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: salon.isDeleted
                                ? [
                                    FilledButton.tonalIcon(
                                      onPressed: () => controller
                                          .restoreSalonFromTrash(salon.id),
                                      icon: const Icon(
                                        Icons.restore_from_trash_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Restaurer'),
                                    ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.danger,
                                      ),
                                      onPressed: () async {
                                        final ok = await _confirmWithAdminCode(
                                          context,
                                          title: 'Supprimer définitivement ?',
                                          description:
                                              'Le salon « ${salon.name} » et toutes ses données seront effacés définitivement. Entrez le code admin pour confirmer.',
                                          confirmLabel: 'Supprimer',
                                        );
                                        if (!ok || !context.mounted) return;
                                        final deleted = controller
                                            .deleteSalonPermanently(
                                          salon.id,
                                          adminPassword: _lastVerifiedAdminCode,
                                        );
                                        _lastVerifiedAdminCode = '';
                                        if (deleted && context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Salon « ${salon.name} » supprimé définitivement.',
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.delete_forever_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Supprimer'),
                                    ),
                                  ]
                                : [
                                    FilledButton.tonal(
                                      onPressed: () => controller
                                          .extendSalonSubscription(
                                            salon.id,
                                            30,
                                          ),
                                      child: const Text('+30j'),
                                    ),
                                    OutlinedButton(
                                      onPressed: () =>
                                          _showPlanSheet(context, salon),
                                      child: const Text('Abonnement'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _showResetManagerPasswordDialog(
                                            context,
                                            salon,
                                          ),
                                      icon: const Icon(
                                        Icons.key_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('MDP'),
                                    ),
                                    OutlinedButton(
                                      onPressed: () =>
                                          controller.expireSalonNow(salon.id),
                                      child: const Text('Expirer'),
                                    ),
                                    OutlinedButton(
                                      onPressed: () => controller
                                          .toggleSalonActive(salon.id),
                                      child: Text(
                                        salon.isActive
                                            ? 'Suspendre'
                                            : 'Réactiver',
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.danger,
                                      ),
                                      onPressed: () async {
                                        final ok = await _confirmWithAdminCode(
                                          context,
                                          title: 'Envoyer dans la corbeille ?',
                                          description:
                                              'Le salon « ${salon.name} » sera suspendu et déplacé dans la corbeille. Vous pourrez le restaurer plus tard.',
                                          confirmLabel: 'Mettre en corbeille',
                                        );
                                        if (!ok || !context.mounted) return;
                                        _lastVerifiedAdminCode = '';
                                        controller.moveSalonToTrash(salon.id);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '« ${salon.name} » déplacé dans la corbeille.',
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Corbeille'),
                                    ),
                                    TextButton(
                                      onPressed: () => controller
                                          .openSalonAsSuperAdmin(salon.id),
                                      child: const Text('Ouvrir'),
                                    ),
                                  ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ] else ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: const Text(
                  'Numéro WhatsApp support',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(controller.db.supportWhatsApp),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: controller.db.supportWhatsApp),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Numéro copié !')),
                          );
                        }
                      },
                    ),
                    const Icon(Icons.edit_outlined),
                  ],
                ),
                onTap: () => _showSupportPhoneDialog(context),
              ),
            ),
            if (controller.db.isClockTampered) ...[
              const SizedBox(height: 10),
              Card(
                color: AppColors.dangerSoft,
                child: ListTile(
                  leading: const Icon(
                    Icons.history_toggle_off_rounded,
                    color: AppColors.danger,
                  ),
                  title: const Text(
                    'Alerte horloge détectée',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'La date de cet appareil a été reculée.',
                  ),
                  trailing: TextButton(
                    onPressed: controller.resetClockCheck,
                    child: const Text('Réinitialiser'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              'Bannières publicitaires / annonces',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (controller.db.banners.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Aucune bannière active. Appuyez sur « Nouvelle pub » pour diffuser un message aux salons.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              ...controller.db.banners.map((banner) {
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
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: Color(banner.accentColorValue),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  banner.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Switch(
                                value: banner.isActive,
                                onChanged: (_) =>
                                    controller.togglePromoBanner(banner.id),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            banner.message,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Cible : ${banner.targetSector?.label ?? 'Tous les salons'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: () => _showBannerEditor(
                                      context,
                                      existing: banner,
                                    ),
                                    child: const Text('Modifier'),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 19,
                                    ),
                                    onPressed: () =>
                                        controller.deletePromoBanner(banner.id),
                                  ),
                                ],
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
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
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

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color, this.label);
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 5, backgroundColor: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SmallTag extends StatelessWidget {
  const _SmallTag(this.text, {this.warn = false});
  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: warn ? AppColors.warningSoft : AppColors.surfaceWarm,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: warn ? AppColors.warning : AppColors.textPrimary,
        ),
      ),
    );
  }
}
