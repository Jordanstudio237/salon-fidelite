import 'package:material_ui/material_ui.dart';

class SalonLogoOption {
  const SalonLogoOption(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

class SalonLogoBadge extends StatelessWidget {
  const SalonLogoBadge({
    super.key,
    required this.logoKey,
    required this.color,
    this.size = 48,
    this.borderRadius = 14,
  });

  final String logoKey;
  final Color color;
  final double size;
  final double borderRadius;

  static const List<SalonLogoOption> options = [
    SalonLogoOption('scissors', 'Ciseaux', Icons.content_cut_rounded),
    SalonLogoOption('spa', 'Soin / Spa', Icons.spa_rounded),
    SalonLogoOption('sparkle', 'Beauté', Icons.auto_awesome_rounded),
    SalonLogoOption('face', 'Esthétique', Icons.face_retouching_natural_rounded),
    SalonLogoOption('crown', 'VIP / Barbier', Icons.workspace_premium_rounded),
    SalonLogoOption('lotus', 'Bien-être', Icons.self_improvement_rounded),
  ];

  static IconData iconForKey(String key) {
    return options
        .firstWhere(
          (o) => o.key == key,
          orElse: () => options.first,
        )
        .icon;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        iconForKey(logoKey),
        color: Colors.white,
        size: size * 0.52,
      ),
    );
  }
}
