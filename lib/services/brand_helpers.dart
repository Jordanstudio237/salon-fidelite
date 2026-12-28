import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens WhatsApp directly with a pre-filled message to [phoneRaw].
/// Defaults to Jordan's support number (+237 677 22 58 89).
Future<bool> openSupportWhatsApp({
  required String message,
  String phoneRaw = '237677225889',
}) async {
  var digits = phoneRaw.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 9 && digits.startsWith('6')) {
    digits = '237$digits';
  }
  if (digits.isEmpty) {
    digits = '237677225889';
  }

  final uri = Uri.parse(
    'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
  );

  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      await Clipboard.setData(ClipboardData(text: message));
    }
    return launched;
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: message));
    return false;
  }
}

/// Supported logo image extensions for reliable offline Base64 rendering.
const List<String> allowedLogoExtensions = ['png', 'jpg', 'jpeg', 'webp'];

/// Maximum allowed logo file size (2 MB) before compression.
const int maxLogoSizeBytes = 2 * 1024 * 1024;

/// Lets the manager import their own logo image (PNG, JPG, WebP, max 2 Mo).
/// Encoded as Base64 so it works 100% offline.
Future<String?> pickLogoAsBase64(BuildContext context) async {
  try {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 320,
      maxHeight: 320,
      imageQuality: 78,
    );
    if (file == null) return null;

    final lowerName = file.name.toLowerCase();
    final hasValidExt =
        lowerName.isEmpty ||
        !lowerName.contains('.') ||
        allowedLogoExtensions.any((ext) => lowerName.endsWith('.$ext'));
    if (!hasValidExt) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Format non supporté. Utilisez une image PNG, JPG ou WebP.',
            ),
          ),
        );
      }
      return null;
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > maxLogoSizeBytes) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Image trop lourde (max 2 Mo). Choisissez un logo plus léger.',
            ),
          ),
        );
      }
      return null;
    }

    return base64Encode(bytes);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Impossible d'importer cette image. Essayez un fichier PNG ou JPG léger.",
          ),
        ),
      );
    }
    return null;
  }
}

/// Parses a `#RRGGBB` or `RRGGBB` hex string into an ARGB int color value.
int? parseHexColor(String raw) {
  final cleaned = raw.trim().replaceAll('#', '').toUpperCase();
  if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(cleaned)) return null;
  return int.tryParse('FF$cleaned', radix: 16);
}

/// Formats an ARGB color int as `#RRGGBB`.
String colorToHex(int argb) {
  return '#${argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
}
