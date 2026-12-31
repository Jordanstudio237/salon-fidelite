import 'package:material_ui/material_ui.dart';

import '../theme/dynamic_theme.dart';

/// Evaluates password strength on a 0..4 scale (Google-style guidance).
class PasswordStrength {
  const PasswordStrength({
    required this.score,
    required this.label,
    required this.color,
    required this.hasMinLength,
    required this.hasUpper,
    required this.hasLower,
    required this.hasDigit,
    required this.hasSpecial,
  });

  final int score; // 0 = empty, 1 = Faible, 2 = Moyen, 3 = Fort, 4 = Très fort
  final String label;
  final Color color;
  final bool hasMinLength;
  final bool hasUpper;
  final bool hasLower;
  final bool hasDigit;
  final bool hasSpecial;

  bool get isAcceptable => score >= 2 && hasMinLength;

  static PasswordStrength evaluate(String raw) {
    final p = raw.trim();
    final hasMinLength = p.length >= 8;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(p);
    final hasLower = RegExp(r'[a-z]').hasMatch(p);
    final hasDigit = RegExp(r'[0-9]').hasMatch(p);
    final hasSpecial = RegExp(r'[^A-Za-z0-9]').hasMatch(p);

    if (p.isEmpty) {
      return const PasswordStrength(
        score: 0,
        label: '',
        color: AppColors.border,
        hasMinLength: false,
        hasUpper: false,
        hasLower: false,
        hasDigit: false,
        hasSpecial: false,
      );
    }

    var points = 0;
    if (p.length >= 6) points += 1;
    if (hasMinLength) points += 1;
    if (hasUpper && hasLower) points += 1;
    if (hasDigit) points += 1;
    if (hasSpecial) points += 1;

    final int score;
    final String label;
    final Color color;
    if (p.length < 6 || points <= 1) {
      score = 1;
      label = 'Faible';
      color = AppColors.danger;
    } else if (points == 2 || points == 3) {
      score = 2;
      label = 'Moyen';
      color = AppColors.warning;
    } else if (points == 4) {
      score = 3;
      label = 'Fort';
      color = const Color(0xFF1F7A8C);
    } else {
      score = 4;
      label = 'Très fort';
      color = AppColors.success;
    }

    return PasswordStrength(
      score: score,
      label: label,
      color: color,
      hasMinLength: hasMinLength,
      hasUpper: hasUpper,
      hasLower: hasLower,
      hasDigit: hasDigit,
      hasSpecial: hasSpecial,
    );
  }
}

/// Google-inspired live password strength meter with actionable checklist.
class PasswordStrengthIndicator extends StatelessWidget {
  const PasswordStrengthIndicator({
    super.key,
    required this.password,
  });

  final String password;

  @override
  Widget build(BuildContext context) {
    final s = PasswordStrength.evaluate(password);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceWarm.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: List.generate(4, (i) {
                    final active = i < s.score;
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 5,
                        margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                        decoration: BoxDecoration(
                          color: active ? s.color : AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              if (s.label.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  s.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: s.color,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Conseil : utilisez un mot de passe unique combinant lettres, chiffres et symboles.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _RuleChip(ok: s.hasMinLength, label: '8+ car.'),
              _RuleChip(ok: s.hasUpper, label: 'Majuscule'),
              _RuleChip(ok: s.hasLower, label: 'Minuscule'),
              _RuleChip(ok: s.hasDigit, label: 'Chiffre'),
              _RuleChip(ok: s.hasSpecial, label: 'Symbole (!@#)'),
            ],
          ),
        ],
      ),
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({required this.ok, required this.label});

  final bool ok;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = ok ? AppColors.success : AppColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 13.5,
          color: color,
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}
