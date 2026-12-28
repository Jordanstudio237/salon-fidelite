import 'package:material_ui/material_ui.dart';

/// Opens a visual color picker dialog (no HEX codes needed) with quick
/// swatches and smooth hue/saturation/lightness sliders.
Future<int?> showVisualColorPicker(
  BuildContext context, {
  required int initialColorValue,
}) async {
  var hsl = HSLColor.fromColor(Color(initialColorValue));

  const swatches = <int>[
    0xFF2B211B, // Espresso
    0xFF1A1A1A, // Noir
    0xFF4A2C5A, // Prune
    0xFF6E2634, // Bordeaux
    0xFFB43C37, // Rouge
    0xFFD81B60, // Rose vif
    0xFF9C4A2F, // Terre cuite
    0xFFB7791F, // Or / Ambre
    0xFF1E5F4E, // Émeraude
    0xFF0F766E, // Turquoise foncé
    0xFF1E3A5F, // Bleu nuit
    0xFF2563EB, // Bleu royal
  ];

  return showDialog<int>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          final currentColor = hsl.toColor();

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.format_color_fill_rounded),
                SizedBox(width: 8),
                Text('Choisir une couleur'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Live color preview bar
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      color: currentColor,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: currentColor.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'Aperçu de votre couleur',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Palette rapide',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: swatches.map((val) {
                      final selected =
                          (val & 0x00FFFFFF) ==
                          (currentColor.toARGB32() & 0x00FFFFFF);
                      return InkWell(
                        onTap: () => setDialogState(() {
                          hsl = HSLColor.fromColor(Color(val));
                        }),
                        borderRadius: BorderRadius.circular(999),
                        child: CircleAvatar(
                          radius: selected ? 18 : 15,
                          backgroundColor: Color(val),
                          child: selected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Teinte',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 8,
                      activeTrackColor: currentColor,
                      thumbColor: currentColor,
                    ),
                    child: Slider(
                      value: hsl.hue,
                      min: 0,
                      max: 360,
                      onChanged: (v) =>
                          setDialogState(() => hsl = hsl.withHue(v)),
                    ),
                  ),
                  const Text(
                    'Intensité',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: hsl.saturation,
                    min: 0.05,
                    max: 1.0,
                    onChanged: (v) =>
                        setDialogState(() => hsl = hsl.withSaturation(v)),
                  ),
                  const Text(
                    'Luminosité',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: hsl.lightness,
                    min: 0.12,
                    max: 0.65,
                    onChanged: (v) =>
                        setDialogState(() => hsl = hsl.withLightness(v)),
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
                onPressed: () =>
                    Navigator.of(context).pop(currentColor.toARGB32()),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Appliquer'),
              ),
            ],
          );
        },
      );
    },
  );
}
