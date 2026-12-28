import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/brand_helpers.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/salon_logo_badge.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitLogin() {
    setState(() => _error = null);
    final id = _identifierController.text.trim();
    final pass = _passwordController.text.trim();

    if (id.isEmpty || pass.isEmpty) {
      setState(
        () => _error = 'Veuillez saisir votre identifiant et votre mot de passe.',
      );
      return;
    }

    if (widget.controller.isLoginRateLimited) {
      setState(
        () => _error =
            'Trop de tentatives. Réessayez dans ${widget.controller.loginLockRemainingSeconds}s.',
      );
      return;
    }

    final role = widget.controller.loginUnified(
      identifier: id,
      password: pass,
    );

    if (role == UserRole.none) {
      setState(
        () => _error = widget.controller.isLoginRateLimited
            ? 'Trop de tentatives. Compte temporairement bloqué (${widget.controller.loginLockRemainingSeconds}s).'
            : 'Identifiant ou mot de passe incorrect.',
      );
      return;
    }

    _passwordController.clear();
  }

  Future<void> _showForgotPasswordSheet(BuildContext context) async {
    final support = widget.controller.db.supportWhatsApp;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ForgotPasswordSheet(
        supportPhone: support,
        initialAccount: _identifierController.text.trim(),
      ),
    );
  }

  Future<void> _showSelfSignupSheet(BuildContext context) async {
    final result = await showModalBottomSheet<_SignupPayload>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _SelfSignupSheet(controller: widget.controller),
    );

    if (result == null || !mounted) return;
    widget.controller.registerSalonSelfService(
      name: result.name,
      city: result.city,
      sector: result.sector,
      brandColorValue: result.brandColorValue,
      logoKey: result.logoKey,
      logoBase64: result.logoBase64,
      managerPin: result.password,
      managerPhone: result.phone,
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryAccent = Color(0xFF2B211B);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1F1A17), Color(0xFF47372E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: primaryAccent.withValues(alpha: 0.18),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFEAD7B7),
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'SalonFidèle',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Fidélité, caisse et stock pour salons & instituts',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Connexion',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Accédez à votre espace professionnel',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _identifierController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Identifiant ou téléphone',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              labelText: 'Mot de passe',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => _submitLogin(),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  _showForgotPasswordSheet(context),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                              ),
                              child: const Text(
                                'Mot de passe oublié ?',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.dangerSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 17,
                                    color: AppColors.danger,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: AppColors.danger,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _submitLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryAccent,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            child: const Text(
                              'Se connecter',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Nouveau salon ?',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _showSelfSignupSheet(context),
                        child: const Text(
                          'Créer un compte (1 mois gratuit)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordSheet extends StatefulWidget {
  const _ForgotPasswordSheet({
    required this.supportPhone,
    required this.initialAccount,
  });

  final String supportPhone;
  final String initialAccount;

  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController(text: widget.initialAccount);
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final support = widget.supportPhone;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        8,
        24,
        MediaQuery.of(context).viewInsets.bottom + 30,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.surfaceWarm,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_reset_rounded,
              size: 30,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Mot de passe oublié ?',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Envoyez directement un message sur WhatsApp au $support pour réinitialiser votre mot de passe rapidement.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phoneCtrl,
            decoration: const InputDecoration(
              labelText: 'Votre téléphone ou nom du salon',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final account = _phoneCtrl.text.trim().isEmpty
                    ? 'non précisé'
                    : _phoneCtrl.text.trim();
                final message =
                    'Bonjour, j’ai oublié mon mot de passe sur SalonFidèle. Compte : $account. Pouvez-vous m’aider à le réinitialiser ?';
                final opened = await openSupportWhatsApp(
                  message: message,
                  phoneRaw: support,
                );
                if (!context.mounted) return;
                Navigator.of(context).pop();
                if (!opened) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Message copié ! Écrivez sur WhatsApp au $support.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.chat_rounded),
              label: Text('Envoyer sur WhatsApp ($support)'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignupPayload {
  const _SignupPayload({
    required this.name,
    required this.city,
    required this.sector,
    required this.brandColorValue,
    required this.logoKey,
    this.logoBase64,
    required this.password,
    required this.phone,
  });

  final String name;
  final String city;
  final BusinessSector sector;
  final int brandColorValue;
  final String logoKey;
  final String? logoBase64;
  final String password;
  final String phone;
}

/// Dedicated StatefulWidget so all controllers and focus nodes are disposed
/// safely by Flutter AFTER the modal bottom sheet finishes closing.
class _SelfSignupSheet extends StatefulWidget {
  const _SelfSignupSheet({required this.controller});

  final AppController controller;

  @override
  State<_SelfSignupSheet> createState() => _SelfSignupSheetState();
}

class _SelfSignupSheetState extends State<_SelfSignupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Douala');
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  final _nameFocus = FocusNode();
  final _cityFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _passFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _obscure = true;
  bool _submitted = false;
  BusinessSector _sector = BusinessSector.coiffure;
  int _colorValue = AppColors.presets.first.colorValue;
  String _logoKey = SalonLogoBadge.options.first.key;
  String? _logoBase64;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _nameFocus.dispose();
    _cityFocus.dispose();
    _phoneFocus.dispose();
    _passFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _scrollToFocus(FocusNode node) {
    node.requestFocus();
    final ctx = node.context;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 250),
        alignment: 0.25,
      );
    }
  }

  void _focusFirstInvalid() {
    if (_nameCtrl.text.trim().isEmpty) {
      _scrollToFocus(_nameFocus);
    } else if (_cityCtrl.text.trim().isEmpty) {
      _scrollToFocus(_cityFocus);
    } else if (_phoneCtrl.text.trim().length < 6 ||
        widget.controller.hasPhoneUsedTrial(_phoneCtrl.text)) {
      _scrollToFocus(_phoneFocus);
    } else if (_passCtrl.text.trim().length < 4) {
      _scrollToFocus(_passFocus);
    } else if (_confirmPassCtrl.text.trim() != _passCtrl.text.trim()) {
      _scrollToFocus(_confirmFocus);
    }
  }

  void _submit() {
    setState(() => _submitted = true);
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) {
      _focusFirstInvalid();
      return;
    }

    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      _SignupPayload(
        name: _nameCtrl.text,
        city: _cityCtrl.text,
        sector: _sector,
        brandColorValue: _colorValue,
        logoKey: _logoKey,
        logoBase64: _logoBase64,
        password: _passCtrl.text,
        phone: _phoneCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SalonLogoBadge(
                    logoKey: _logoKey,
                    logoBase64: _logoBase64,
                    color: Color(_colorValue),
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Créer mon compte salon',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '1 mois d’essai gratuit inclus',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                focusNode: _nameFocus,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nom du salon / institut *',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Vous devez remplir le nom du salon.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cityCtrl,
                focusNode: _cityFocus,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Ville / Quartier *',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Vous devez indiquer votre ville.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                focusNode: _phoneFocus,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Téléphone WhatsApp * (votre identifiant)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  final raw = v?.trim() ?? '';
                  if (raw.length < 6) {
                    return 'Vous devez entrer un numéro WhatsApp valide.';
                  }
                  if (widget.controller.hasPhoneUsedTrial(raw)) {
                    return 'Ce numéro a déjà utilisé le mois gratuit.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _passCtrl,
                focusNode: _passFocus,
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Mot de passe *',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v == null || v.trim().length < 4)
                    ? 'Minimum 4 caractères requis.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _confirmPassCtrl,
                focusNode: _confirmFocus,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Confirmer le mot de passe *',
                  prefixIcon: Icon(Icons.lock_person_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Vous devez confirmer le mot de passe.';
                  }
                  if (v.trim() != _passCtrl.text.trim()) {
                    return 'Les deux mots de passe ne correspondent pas.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<BusinessSector>(
                initialValue: _sector,
                decoration: const InputDecoration(
                  labelText: 'Secteur d’activité',
                ),
                items: BusinessSector.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _sector = v);
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Couleur de votre espace',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ...AppColors.presets.map((p) {
                    final selected = p.colorValue == _colorValue;
                    return InkWell(
                      onTap: () => setState(() => _colorValue = p.colorValue),
                      borderRadius: BorderRadius.circular(999),
                      child: CircleAvatar(
                        radius: selected ? 17 : 15,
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
                        initialColorValue: _colorValue,
                      );
                      if (picked != null && mounted) {
                        setState(() => _colorValue = picked);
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
                    'Logo du salon',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_logoBase64 != null)
                        TextButton(
                          onPressed: () => setState(() => _logoBase64 = null),
                          child: const Text('Retirer'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final imported = await pickLogoAsBase64(context);
                          if (imported != null && mounted) {
                            setState(() => _logoBase64 = imported);
                          }
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 17),
                        label: const Text('Importer'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Formats acceptés : PNG, JPG, WebP (image carrée conseillée, max 2 Mo).',
                style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SalonLogoBadge.options.map((opt) {
                  return ChoiceChip(
                    avatar: Icon(opt.icon, size: 16),
                    label: Text(opt.label),
                    selected: _logoBase64 == null && _logoKey == opt.key,
                    onSelected: (_) => setState(() {
                      _logoBase64 = null;
                      _logoKey = opt.key;
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.rocket_launch_rounded),
                  label: const Text('Démarrer mon mois gratuit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
