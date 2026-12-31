import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/dynamic_theme.dart';

/// Real ISO/IEC 18004 scannable QR code powered by `qr_flutter`.
/// Any smartphone camera can scan this directly to open the exact salon URL.
class QrCodeWidget extends StatelessWidget {
  const QrCodeWidget({
    super.key,
    required this.data,
    this.size = 180,
    this.color = const Color(0xFF1F1A17),
  });

  final String data;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final safeData = data.trim().isEmpty ? 'https://salon-a1ff9.web.app' : data.trim();
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Center(
        child: QrImageView(
          data: safeData,
          version: QrVersions.auto,
          errorCorrectionLevel: QrErrorCorrectLevel.M,
          backgroundColor: Colors.white,
          padding: const EdgeInsets.all(4),
          eyeStyle: QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: color,
          ),
          dataModuleStyle: QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: color,
          ),
        ),
      ),
    );
  }
}
