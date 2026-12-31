import 'dart:convert';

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
    this.logoBase64,
    this.size = 48,
    this.borderRadius = 14,
  });

  final String logoKey;
  final String? logoBase64;
  final Color color;
  final double size;
  final double borderRadius;

  static const List<SalonLogoOption> options = [
    SalonLogoOption('scissors', 'Coiffure', Icons.content_cut_rounded),
    SalonLogoOption('crown', 'Barbier / VIP', Icons.workspace_premium_rounded),
    SalonLogoOption('spa', 'Soin / Spa', Icons.spa_rounded),
    SalonLogoOption('sparkle', 'Beauté', Icons.auto_awesome_rounded),
    SalonLogoOption('face', 'Esthétique', Icons.face_retouching_natural_rounded),
    SalonLogoOption('nails', 'Onglerie', Icons.back_hand_outlined),
    SalonLogoOption('makeup', 'Maquillage', Icons.brush_rounded),
    SalonLogoOption('braids', 'Tresses', Icons.waves_rounded),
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
    if (logoBase64 != null && logoBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(logoBase64!);
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Container(
            width: size,
            height: size,
            color: color,
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              width: size,
              height: size,
            ),
          ),
        );
      } catch (_) {
        // Fallback cleanly to icon badge if image bytes are invalid.
      }
    }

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
