import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/salon_models.dart';
import '../services/brand_helpers.dart';
import '../state/app_controller.dart';
import '../theme/dynamic_theme.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/location_picker_dialog.dart';
import '../widgets/password_strength_indicator.dart';
import '../widgets/salon_logo_badge.dart';
import '../widgets/typewriter_text.dart';
import 'legal_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  Timer? _lockCountdownTimer;
  bool _obscurePassword = true;
  bool _isSigningIn = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ensureLockTimerIfNeeded();
  }

  @override
  void dispose() {
    _lockCountdownTimer?.cancel();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _ensureLockTimerIfNeeded() {
    if (!widget.controller.isLoginRateLimited) {
      _lockCountdownTimer?.cancel();
      _lockCountdownTimer = null;
      return;
    }
    _lockCountdownTimer ??= Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (!widget.controller.isLoginRateLimited) {
          timer.cancel();
          _lockCountdownTimer = null;
          setState(() => _error = null);
        } else {
          setState(() {});
        }
      },
    );
  }

  Future<void> _submitLogin() async {
    if (_isSigningIn) return;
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
      _ensureLockTimerIfNeeded();
      setState(
        () => _error =
            'Accès temporairement bloqué par sécurité. Réessayez dans ${widget.controller.loginLockRemainingSeconds}s.',
      );
      return;
    }

    setState(() => _isSigningIn = true);
    final role = await widget.controller.loginUnifiedAsync(
      identifier: id,
      password: pass,
    );
    if (!mounted) return;
    setState(() => _isSigningIn = false);

    if (role == UserRole.none) {
      final authCode = widget.controller.cloudSync.lastAuthErrorCode;
      String message;
      if (widget.controller.isLoginRateLimited) {
        _ensureLockTimerIfNeeded();
        message =
            'Trop de tentatives. Accès bloqué pour sécurité (${widget.controller.loginLockRemainingSeconds}s).';
      } else {
        final remaining = widget.controller.remainingAttemptsBeforeLock;
        message = switch (authCode) {
          'firebase-not-initialized' =>
            'Service momentanément indisponible. Vérifiez votre connexion internet.',
          'network-request-failed' =>
            'Pas de connexion internet. Vérifiez votre réseau et réessayez.',
          'too-many-requests' =>
            'Trop de tentatives. Patientez quelques instants avant de réessayer.',
          _ => remaining > 0 && remaining <= 3
              ? 'Identifiant ou mot de passe incorrect. ($remaining tentative(s) restante(s))'
              : 'Identifiant ou mot de passe incorrect.',
        };
      }
      setState(() => _error = message);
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
      latitude: result.latitude,
      longitude: result.longitude,
      sector: result.sector,
      brandColorValue: result.brandColorValue,
      logoKey: result.logoKey,
      logoBase64: result.logoBase64,
      specialtyKeys: result.specialtyKeys,
      managerPin: result.password,
      managerPhone: result.phone,
    );
  }

  Widget _buildBrandShowcase({required bool compact}) {
    return Container(
      padding: EdgeInsets.all(compact ? 18 : 40),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1411), Color(0xFF2B211B), Color(0xFF423127)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: compact ? BorderRadius.circular(22) : BorderRadius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: compact
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 42 : 54,
                height: compact ? 42 : 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF6A).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFD4AF6A).withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: const Color(0xFFF0D7A5),
                  size: compact ? 24 : 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SalonFidèle',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 20 : 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Coiffure • Barbier • Beauté',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color(0xFFF0D7A5).withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 14 : 28),
          TypewriterText(
            compact
                ? 'Fidélisez vos clients facilement.'
                : 'Votre salon, mieux géré.',
            msPerWord: 230,
            initialDelayMs: 280,
            cursorColor: const Color(0xFFF0D7A5),
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 20 : 38,
              fontWeight: FontWeight.w800,
              height: 1.15,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            compact
                ? 'QR Pass VIP • Caisse FCFA • Stock simple'
                : 'Pass VIP par QR Code, caisse en FCFA et stock simple — même hors-ligne.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: compact ? 13 : 15.5,
              height: 1.4,
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 28),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: const [
                _ShowcaseChip(icon: Icons.qr_code_2_rounded, label: 'Pass VIP QR'),
                _ShowcaseChip(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Caisse FCFA',
                ),
                _ShowcaseChip(icon: Icons.cloud_done_outlined, label: 'Hors-ligne'),
                _ShowcaseChip(
                  icon: Icons.verified_user_outlined,
                  label: 'Sécurisé',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    const primaryAccent = Color(0xFF2B211B);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.border, width: 1.1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Connexion',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Accédez à votre espace professionnel sécurisé',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _identifierController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Identifiant, e-mail ou téléphone',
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
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  onSubmitted: (_) => _submitLogin(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _showForgotPasswordSheet(context),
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
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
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
                  onPressed: (_isSigningIn || widget.controller.isLoginRateLimited)
                      ? null
                      : _submitLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryAccent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSigningIn
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.controller.isLoginRateLimited
                              ? 'Bloqué (${widget.controller.loginLockRemainingSeconds}s)'
                              : 'Se connecter',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 10),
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
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LegalScreen(
                    initialTab: LegalDocTab.privacy,
                    supportWhatsApp: widget.controller.db.supportWhatsApp,
                  ),
                ),
              ),
              child: const Text(
                'Confidentialité',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LegalScreen(
                    initialTab: LegalDocTab.about,
                    supportWhatsApp: widget.controller.db.supportWhatsApp,
                  ),
                ),
              ),
              child: const Text(
                'À propos de l’application',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 860;
          if (isWide) {
            return Row(
              children: [
                Expanded(
                  flex: 6,
                  child: _buildBrandShowcase(compact: false),
                ),
                Expanded(
                  flex: 5,
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 36,
                          vertical: 28,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: _buildLoginCard(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBrandShowcase(compact: true),
                      const SizedBox(height: 16),
                      _buildLoginCard(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ShowcaseChip extends StatelessWidget {
  const _ShowcaseChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFF0D7A5), size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
    this.latitude,
    this.longitude,
    required this.sector,
    required this.brandColorValue,
    required this.logoKey,
    this.logoBase64,
    this.specialtyKeys = const [],
    required this.password,
    required this.phone,
  });

  final String name;
  final String city;
  final double? latitude;
  final double? longitude;
  final BusinessSector sector;
  final int brandColorValue;
  final String logoKey;
  final String? logoBase64;
  final List<String> specialtyKeys;
  final String password;
  final String phone;
}

class _SelfSignupSheet extends StatefulWidget {
  const _SelfSignupSheet({required this.controller});

  final AppController controller;

  @override
  State<_SelfSignupSheet> createState() => _SelfSignupSheetState();
}

class _SelfSignupSheetState extends State<_SelfSignupSheet> {
  final _step1FormKey = GlobalKey<FormState>();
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

  int _step = 0; // 0 = Identité du salon, 1 = Personnalisation & Logo
  bool _obscure = true;
  bool _step1Submitted = false;
  bool _acceptedPrivacy = false;
  bool _acceptedTerms = false;
  String? _legalError;
  BusinessSector _sector = BusinessSector.coiffure;
  int _colorValue = AppColors.presets.first.colorValue;
  String _logoKey = SalonLogoBadge.options.first.key;
  String? _logoBase64;
  final Set<String> _specialtyKeys = {SalonLogoBadge.options.first.key};
  double? _latitude;
  double? _longitude;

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
    } else if (_passCtrl.text.trim().length < 8) {
      _scrollToFocus(_passFocus);
    } else if (_confirmPassCtrl.text.trim() != _passCtrl.text.trim()) {
      _scrollToFocus(_confirmFocus);
    }
  }

  void _goToStep2() {
    setState(() => _step1Submitted = true);
    final ok = _step1FormKey.currentState?.validate() ?? false;
    if (!ok) {
      _focusFirstInvalid();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _step = 1);
  }

  void _submit() {
    if (!_acceptedPrivacy || !_acceptedTerms) {
      setState(() {
        _legalError =
            'Veuillez cocher les deux cases obligatoires pour continuer.';
      });
      return;
    }
    setState(() => _legalError = null);
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      _SignupPayload(
        name: _nameCtrl.text,
        city: _cityCtrl.text,
        latitude: _latitude,
        longitude: _longitude,
        sector: _sector,
        brandColorValue: _colorValue,
        logoKey: _logoKey,
        logoBase64: _logoBase64,
        specialtyKeys: _specialtyKeys.toList(),
        password: _passCtrl.text,
        phone: _phoneCtrl.text,
      ),
    );
  }

  Widget _buildProgressHeader(Color brandColor) {
    final progress = _step == 0 ? 0.5 : 1.0;
    final percentText = _step == 0 ? '50%' : '100%';
    final subtitle = _step == 0
        ? 'Informations du salon'
        : 'Personnalisation & Logo';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Étape ${_step + 1} sur 2',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              percentText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: brandColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.5, end: progress),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 7,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(brandColor),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildStep1(Color brandColor) {
    return Form(
      key: _step1FormKey,
      autovalidateMode: _step1Submitted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        key: const ValueKey('signup-step-1'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: 11),
          TextFormField(
            controller: _cityCtrl,
            focusNode: _cityFocus,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Ville / Quartier *',
              helperText: _latitude != null && _longitude != null
                  ? 'Position GPS enregistrée (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})'
                  : 'Écrivez ou touchez l’icône carte pour localiser',
              prefixIcon: IconButton(
                tooltip: 'Choisir sur la carte (GPS ou recherche)',
                icon: Icon(
                  _latitude != null && _longitude != null
                      ? Icons.location_on_rounded
                      : Icons.location_on_outlined,
                  color: _latitude != null && _longitude != null
                      ? brandColor
                      : null,
                ),
                onPressed: () async {
                  final picked = await showLocationPickerDialog(
                    context,
                    initialQuery: _cityCtrl.text,
                    initialLatitude: _latitude,
                    initialLongitude: _longitude,
                    accentColor: brandColor,
                  );
                  if (picked == null || !mounted) return;
                  setState(() {
                    _cityCtrl.text = picked.label;
                    _latitude = picked.latitude;
                    _longitude = picked.longitude;
                  });
                },
              ),
              suffixIcon: IconButton(
                tooltip: 'Ouvrir la carte',
                icon: Icon(Icons.map_outlined, color: brandColor, size: 20),
                onPressed: () async {
                  final picked = await showLocationPickerDialog(
                    context,
                    initialQuery: _cityCtrl.text,
                    initialLatitude: _latitude,
                    initialLongitude: _longitude,
                    accentColor: brandColor,
                  );
                  if (picked == null || !mounted) return;
                  setState(() {
                    _cityCtrl.text = picked.label;
                    _latitude = picked.latitude;
                    _longitude = picked.longitude;
                  });
                },
              ),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Vous devez indiquer votre ville.'
                : null,
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: _phoneCtrl,
            focusNode: _phoneFocus,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Téléphone WhatsApp * (votre identifiant)',
              hintText: '+237 6XX XX XX XX',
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
          const SizedBox(height: 11),
          TextFormField(
            controller: _passCtrl,
            focusNode: _passFocus,
            obscureText: _obscure,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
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
            validator: (v) {
              final raw = v?.trim() ?? '';
              if (raw.length < 8) {
                return 'Minimum 8 caractères requis pour sécuriser le compte.';
              }
              return null;
            },
          ),
          PasswordStrengthIndicator(password: _passCtrl.text),
          const SizedBox(height: 11),
          TextFormField(
            controller: _confirmPassCtrl,
            focusNode: _confirmFocus,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _goToStep2(),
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
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _goToStep2,
            style: ElevatedButton.styleFrom(
              backgroundColor: brandColor,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 19),
            label: const Text('Suivant : Personnalisation'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Étape 1 sur 2',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2(Color brandColor) {
    return Column(
      key: const ValueKey('signup-step-2'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const SizedBox(height: 14),
        const Text(
          'Couleur de votre espace',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...AppColors.presets.map((p) {
              final selected = p.colorValue == _colorValue;
              return InkWell(
                onTap: () => setState(() => _colorValue = p.colorValue),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: selected ? 36 : 32,
                  height: selected ? 36 : 32,
                  decoration: BoxDecoration(
                    color: Color(p.colorValue),
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(
                            color: Color(p.colorValue).withValues(alpha: 0.35),
                            width: 3,
                          )
                        : null,
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 17,
                        )
                      : null,
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () async {
              final picked = await showVisualColorPicker(
                context,
                initialColorValue: _colorValue,
              );
              if (picked != null && mounted) {
                setState(() => _colorValue = picked);
              }
            },
            icon: const Icon(Icons.format_color_fill_rounded, size: 18),
            label: const Text('Autre couleur'),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            const Text(
              'Logo du salon',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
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
        const SizedBox(height: 14),
        const Text(
          'Spécialités de votre établissement',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 3),
        const Text(
          'Vous pouvez sélectionner plusieurs activités (ex. Coiffure + Soin/Spa + Onglerie).',
          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: SalonLogoBadge.options.map((opt) {
            final isSelected = _specialtyKeys.contains(opt.key);
            return FilterChip(
              avatar: Icon(
                opt.icon,
                size: 16,
                color: isSelected ? brandColor : AppColors.textSecondary,
              ),
              label: Text(
                opt.label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: brandColor.withValues(alpha: 0.14),
              side: BorderSide(
                color: isSelected ? brandColor : AppColors.border,
              ),
              onSelected: (checked) => setState(() {
                if (checked) {
                  _specialtyKeys.add(opt.key);
                  if (_specialtyKeys.length == 1) {
                    _logoKey = opt.key;
                  }
                } else if (_specialtyKeys.length > 1) {
                  _specialtyKeys.remove(opt.key);
                  if (_logoKey == opt.key) {
                    _logoKey = _specialtyKeys.first;
                  }
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceWarm,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _legalError != null
                  ? AppColors.danger
                  : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              CheckboxListTile(
                value: _acceptedPrivacy,
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: brandColor,
                onChanged: (v) => setState(() {
                  _acceptedPrivacy = v ?? false;
                  if (_acceptedPrivacy && _acceptedTerms) _legalError = null;
                }),
                title: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'J’accepte la ',
                      style: TextStyle(fontSize: 12.2),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LegalScreen(
                            initialTab: LegalDocTab.privacy,
                            supportWhatsApp:
                                widget.controller.db.supportWhatsApp,
                          ),
                        ),
                      ),
                      child: Text(
                        'Politique de confidentialité',
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                          color: brandColor,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const Text(' *', style: TextStyle(fontSize: 12.2)),
                  ],
                ),
              ),
              CheckboxListTile(
                value: _acceptedTerms,
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: brandColor,
                onChanged: (v) => setState(() {
                  _acceptedTerms = v ?? false;
                  if (_acceptedPrivacy && _acceptedTerms) _legalError = null;
                }),
                title: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'J’accepte les ',
                      style: TextStyle(fontSize: 12.2),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LegalScreen(
                            initialTab: LegalDocTab.terms,
                            supportWhatsApp:
                                widget.controller.db.supportWhatsApp,
                          ),
                        ),
                      ),
                      child: Text(
                        'Conditions d’utilisation (CGU)',
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                          color: brandColor,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const Text(' *', style: TextStyle(fontSize: 12.2)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_legalError != null) ...[
          const SizedBox(height: 6),
          Text(
            _legalError!,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _PulsingGlowButton(
          color: brandColor,
          onPressed: _submit,
          icon: Icons.rocket_launch_rounded,
          label: 'Démarrer mon mois gratuit',
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton.icon(
            onPressed: () => setState(() => _step = 0),
            icon: const Icon(Icons.arrow_back_rounded, size: 17),
            label: const Text('Retour à l’étape 1'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final brandColor = Color(_colorValue);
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildProgressHeader(brandColor),
            const SizedBox(height: 14),
            Row(
              children: [
                SalonLogoBadge(
                  logoKey: _logoKey,
                  logoBase64: _logoBase64,
                  color: brandColor,
                  size: 48,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Créer mon compte salon',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _step == 0
                            ? '1 mois d’essai gratuit inclus'
                            : 'Étape finale • 1 mois d’essai gratuit',
                        style: const TextStyle(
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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _step == 0
                  ? _buildStep1(brandColor)
                  : _buildStep2(brandColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulsingGlowButton extends StatefulWidget {
  const _PulsingGlowButton({
    required this.color,
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final Color color;
  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  State<_PulsingGlowButton> createState() => _PulsingGlowButtonState();
}

class _PulsingGlowButtonState extends State<_PulsingGlowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..repeat(reverse: true);
    final curved = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
    _scale = Tween<double>(begin: 1.0, end: 1.022).animate(curved);
    _glow = Tween<double>(begin: 0.22, end: 0.62).animate(curved);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final button = ElevatedButton.icon(
      onPressed: widget.onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: widget.color,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      icon: Icon(widget.icon),
      label: Text(
        widget.label,
        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
      ),
    );

    if (disableAnimations) {
      return SizedBox(width: double.infinity, child: button);
    }

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scale.value,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: _glow.value),
                  blurRadius: 12 + (_glow.value * 18),
                  spreadRadius: _glow.value * 2.5,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: SizedBox(width: double.infinity, child: button),
    );
  }
}
